import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bible_api/providers/bible_providers.dart';

/// Fast, O(1) in-memory Russian stress-mark engine backed by
/// `assets/data/ru_stress_dict.json` plus curated entries from
/// `biblical_terms_bridge.json` and `russian_roots.json`.
class RussianStressService {
  RussianStressService({Map<String, String>? initialMap})
      : _dict = initialMap ?? <String, String>{};

  static const String dictAssetPath = 'assets/data/ru_stress_dict.json';
  static const String acute = '\u0301';

  static final RegExp _tokenPattern = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true);
  static final RegExp _cyrillicVowels = RegExp(r'[аеиоуыэюяАЕИОУЫЭЮЯ]');
  static final RegExp _cyrillicLetter = RegExp(r'[а-яА-ЯёЁ]');

  final Map<String, String> _dict;

  int get entryCount => _dict.length;

  /// Loads `ru_stress_dict.json` and merges curated stressed forms from
  /// `biblical_terms_bridge.json` and `russian_roots.json` asynchronously.
  static Future<RussianStressService> loadFromAssets() async {
    final map = <String, String>{};

    try {
      final raw = await rootBundle.loadString(dictAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          final v = entry.value.toString();
          if (v.contains(acute)) {
            map[entry.key.toLowerCase()] = v.toLowerCase();
          }
        }
      }
    } catch (_) {
      // Gracefully continue if asset isn't present in an isolated test.
    }

    // Priority curated layer from biblical_terms_bridge.json
    try {
      final rawBridge =
          await rootBundle.loadString('assets/data/biblical_terms_bridge.json');
      final decoded = jsonDecode(rawBridge) as Map<String, dynamic>;
      final entries = decoded['entries'] as List<dynamic>? ?? const [];
      for (final item in entries) {
        if (item is! Map<String, dynamic>) continue;
        final stressed = (item['russianStressed'] ?? '').toString().trim();
        _mergeCuratedPhrase(map, stressed);
      }
    } catch (_) {}

    // Priority curated layer from russian_roots.json
    try {
      final rawRoots =
          await rootBundle.loadString('assets/data/russian_roots.json');
      final decoded = jsonDecode(rawRoots) as Map<String, dynamic>;
      final roots = decoded['roots'] as List<dynamic>? ?? const [];
      for (final r in roots) {
        if (r is! Map<String, dynamic>) continue;
        final members = r['familyMembers'] as List<dynamic>? ?? const [];
        for (final m in members) {
          if (m is! Map<String, dynamic>) continue;
          final stressed = (m['stressed'] ?? '').toString().trim();
          _mergeCuratedPhrase(map, stressed);
        }
      }
    } catch (_) {}

    return RussianStressService(initialMap: map);
  }

  static void _mergeCuratedPhrase(Map<String, String> map, String phrase) {
    if (!phrase.contains(acute)) return;
    for (final match in _tokenPattern.allMatches(phrase)) {
      final tok = match.group(0)!;
      if (!tok.contains(acute)) continue;
      final plain = stripStress(tok).toLowerCase();
      if (_isEligibleForStress(plain)) {
        map[plain] = tok.toLowerCase();
      }
    }
  }

  /// Removes all combining acute stress marks (`\u0301`) cleanly.
  static String stripStress(String text) => text.replaceAll(acute, '');

  /// Adds `\u0301` to a single word while strictly preserving `lowercase`,
  /// `Title Case`, `ALL CAPS`, and hyphenated segments (`кто-нибудь`, `из-за`).
  String addStressToWord(String word, {String? prevWord, String? nextWord}) {
    if (word.isEmpty || word.contains(acute)) return word;
    if (word.contains('-')) {
      return word.split('-').map((part) => addStressToWord(part)).join('-');
    }
    if (!_isEligibleForStress(word)) return word;

    final lower = word.toLowerCase();

    // 1. Context-aware homograph disambiguation.
    final contextual = _resolveHomograph(
      lower,
      prevWord: prevWord?.toLowerCase(),
      nextWord: nextWord?.toLowerCase(),
    );
    if (contextual != null) {
      return _applyOriginalCasing(word, contextual);
    }

    // 2. Exact dictionary lookup.
    final stressedLower = _dict[lower];
    if (stressedLower != null) {
      return _applyOriginalCasing(word, stressedLower);
    }

    // 3. Smart morphological + suffix + fallback stress placement.
    final inferred = _inferStress(lower);
    if (inferred != null) {
      return _applyOriginalCasing(word, inferred);
    }
    return word;
  }

  /// Adds `\u0301` across all Russian words in [text], faithfully preserving
  /// punctuation, quotation marks, and whitespace, while using neighboring
  /// words for context-aware homograph disambiguation.
  String addStressToText(String text) {
    if (text.isEmpty) return text;
    final matches = _tokenPattern.allMatches(text).toList(growable: false);
    if (matches.isEmpty) return text;

    final sb = StringBuffer();
    var cursor = 0;

    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      if (match.start > cursor) {
        sb.write(text.substring(cursor, match.start));
      }
      final prev = i > 0 ? stripStress(matches[i - 1].group(0)!) : null;
      final next =
          i + 1 < matches.length ? stripStress(matches[i + 1].group(0)!) : null;
      sb.write(addStressToWord(match.group(0)!, prevWord: prev, nextWord: next));
      cursor = match.end;
    }

    if (cursor < text.length) {
      sb.write(text.substring(cursor));
    }
    return sb.toString();
  }

  static String? _resolveHomograph(
    String lower, {
    String? prevWord,
    String? nextWord,
  }) {
    const genitivePreps = {
      'от',
      'из',
      'без',
      'для',
      'до',
      'у',
      'около',
      'возле',
      'после',
      'ради',
      'кроме',
      'среди',
    };
    const pluralDeterminers = {
      'все',
      'эти',
      'те',
      'мои',
      'твои',
      'наши',
      'ваши',
      'свои',
      'многие',
      'некоторые',
      'какие',
      'добрые',
      'святые',
      'великие',
      'новые',
      'живые',
    };

    switch (lower) {
      case 'слова':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'нет', 'бога', 'божьего', 'святого', 'живого', 'два', 'три', 'четыре'}
                    .contains(prevWord))) {
          return 'сло\u0301ва';
        }
        if (prevWord != null && pluralDeterminers.contains(prevWord)) {
          return 'слова\u0301';
        }
        return null;
      case 'руки':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'правой', 'левой', 'сильной', 'крепкой', 'божьей', 'моей', 'твоей'}
                    .contains(prevWord))) {
          return 'руки\u0301';
        }
        if (prevWord != null &&
            (pluralDeterminers.contains(prevWord) ||
                const {'в', 'на', 'под', 'обе', 'две', 'поднять', 'воздеть', 'умыть'}
                    .contains(prevWord))) {
          return 'ру\u0301ки';
        }
        return 'ру\u0301ки';
      case 'земли':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'с', 'всей', 'этой', 'новой', 'святой', 'лица', 'края', 'соль'}
                    .contains(prevWord))) {
          return 'земли\u0301';
        }
        if (prevWord != null && pluralDeterminers.contains(prevWord)) {
          return 'зе\u0301мли';
        }
        return 'земли\u0301';
      case 'воды':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'живой', 'чистой', 'много', 'источник', 'поток'}
                    .contains(prevWord))) {
          return 'воды\u0301';
        }
        if (prevWord != null &&
            (pluralDeterminers.contains(prevWord) ||
                const {'над', 'сквозь', 'глубокие', 'бурные'}.contains(prevWord))) {
          return 'во\u0301ды';
        }
        return null;
      case 'души':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'всей', 'моей', 'твоей', 'своей', 'живой', 'всякой'}
                    .contains(prevWord))) {
          return 'души\u0301';
        }
        if (prevWord != null && pluralDeterminers.contains(prevWord)) {
          return 'ду\u0301ши';
        }
        return null;
      case 'дома':
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'сидеть', 'быть', 'остаться', 'жить', 'внутри'}
                    .contains(prevWord))) {
          return 'до\u0301ма';
        }
        if (prevWord != null && pluralDeterminers.contains(prevWord)) {
          return 'дома\u0301';
        }
        return 'до\u0301ма';
      case 'дела':
        if (prevWord != null && pluralDeterminers.contains(prevWord)) {
          return 'дела\u0301';
        }
        if (prevWord != null &&
            (genitivePreps.contains(prevWord) ||
                const {'этого', 'всякого', 'доброго'}.contains(prevWord))) {
          return 'де\u0301ла';
        }
        return null;
      case 'стоит':
        if (prevWord != null &&
            const {'сколько', 'чего', 'того', 'дорого', 'не'}.contains(prevWord)) {
          return 'сто\u0301ит';
        }
        if (prevWord != null &&
            const {'он', 'она', 'кто', 'там', 'здесь', 'тут', 'рядом', 'перед'}
                .contains(prevWord)) {
          return 'стои\u0301т';
        }
        return null;
      case 'уже':
        if (prevWord != null &&
            const {'гораздо', 'намного', 'стало', 'было'}.contains(prevWord)) {
          return 'у\u0301же';
        }
        if (nextWord == 'чем') return 'у\u0301же';
        return 'уже\u0301';
      default:
        return null;
    }
  }

  String? _inferStress(String lower) {
    final vowelIndices = <int>[];
    for (var i = 0; i < lower.length; i++) {
      if (_cyrillicVowels.hasMatch(lower[i])) {
        vowelIndices.add(i);
      }
    }
    if (vowelIndices.length < 2) return null;

    // 1. Perfective prefix вы- is almost always stressed.
    if (lower.startsWith('вы') && vowelIndices.length >= 2) {
      return _insertAcuteAt(lower, vowelIndices[0]);
    }

    // 2. Prefix-stripped dictionary lookup (e.g. неправда -> не + пра́вда).
    const prefixes = ['не', 'пре', 'при', 'пере', 'без', 'бес', 'под', 'над'];
    for (final prefix in prefixes) {
      if (lower.startsWith(prefix) && lower.length > prefix.length + 2) {
        final stem = lower.substring(prefix.length);
        final stemStressed = _dict[stem];
        if (stemStressed != null) {
          return '$prefix$stemStressed';
        }
      }
    }

    // 3. High-confidence Russian suffix & ending stress rules.
    if (lower.endsWith('ой') && vowelIndices.length >= 2) {
      return _insertAcuteAt(lower, vowelIndices.last);
    }
    for (final suffix in const ['ал', 'ял', 'ил', 'ел']) {
      if (lower.length >= 4 && lower.endsWith(suffix)) {
        return _insertAcuteAt(lower, vowelIndices.last);
      }
    }
    for (final suffix in const ['ание', 'ение', 'яние']) {
      if (lower.endsWith(suffix) && vowelIndices.length >= 3) {
        return _insertAcuteAt(lower, vowelIndices[vowelIndices.length - 3]);
      }
    }
    for (final suffix in const [
      'ать',
      'ять',
      'ить',
      'еть',
      'ти',
      'овать',
      'евать',
      'енный',
      'анный',
      'янный',
      'овный',
      'евный',
    ]) {
      if (lower.endsWith(suffix) && vowelIndices.length >= 2) {
        final targetIdx = suffix.endsWith('ти')
            ? vowelIndices.last
            : vowelIndices[vowelIndices.length - 2];
        return _insertAcuteAt(lower, targetIdx);
      }
    }

    // 4. Statistical fallback: penultimate for 2-3 syllables, antepenultimate for 4+.
    final fallbackVowelPos = vowelIndices.length >= 4
        ? vowelIndices[vowelIndices.length - 3]
        : vowelIndices[vowelIndices.length - 2];
    return _insertAcuteAt(lower, fallbackVowelPos);
  }

  static String _insertAcuteAt(String word, int vowelIndex) {
    return '${word.substring(0, vowelIndex + 1)}$acute${word.substring(vowelIndex + 1)}';
  }

  static bool _isEligibleForStress(String word) {
    if (word.contains('ё') || word.contains('Ё')) return false;
    if (!_cyrillicLetter.hasMatch(word)) return false;
    return _cyrillicVowels.allMatches(word).length >= 2;
  }

  /// Re-applies original casing (`ALL CAPS`, `Title Case`, or `lowercase`)
  /// onto [stressedLower] (which contains `\u0301`).
  static String _applyOriginalCasing(String original, String stressedLower) {
    final lettersOnly = stripStress(original);
    final isAllCaps = lettersOnly.isNotEmpty &&
        lettersOnly == lettersOnly.toUpperCase() &&
        lettersOnly != lettersOnly.toLowerCase();
    if (isAllCaps) {
      return stressedLower.toUpperCase();
    }

    final first = original[0];
    final isTitleCase =
        first == first.toUpperCase() && first != first.toLowerCase();
    if (isTitleCase && stressedLower.isNotEmpty) {
      return stressedLower[0].toUpperCase() + stressedLower.substring(1);
    }

    return stressedLower;
  }
}

/// Async loader for [RussianStressService] initialized once at startup.
final russianStressServiceFutureProvider =
    FutureProvider<RussianStressService>((ref) {
  return RussianStressService.loadFromAssets();
});

/// Synchronous access to the loaded [RussianStressService] (falls back to empty
/// service during the first frame before asset load completes).
final russianStressServiceProvider = Provider<RussianStressService>((ref) {
  return ref.watch(russianStressServiceFutureProvider).asData?.value ??
      RussianStressService();
});

/// Global toggle persisted via `SharedPreferences` (`appSettingsProvider`).
class ShowStressMarksNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(appSettingsProvider).showStressMarks;

  Future<void> toggle() => setEnabled(!state);

  Future<void> setEnabled(bool enabled) async {
    await ref.read(appSettingsProvider.notifier).setShowStressMarks(enabled);
  }
}

final showStressMarksProvider =
    NotifierProvider<ShowStressMarksNotifier, bool>(
  ShowStressMarksNotifier.new,
);
