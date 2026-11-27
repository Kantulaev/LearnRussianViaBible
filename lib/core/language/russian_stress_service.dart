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
  String addStressToWord(String word) {
    if (word.isEmpty || word.contains(acute)) return word;
    if (word.contains('-')) {
      return word.split('-').map(addStressToWord).join('-');
    }
    if (!_isEligibleForStress(word)) return word;

    final lower = word.toLowerCase();
    final stressedLower = _dict[lower];
    if (stressedLower == null) return word;

    return _applyOriginalCasing(word, stressedLower);
  }

  /// Adds `\u0301` across all Russian words in [text], faithfully preserving
  /// punctuation, quotation marks, and whitespace.
  String addStressToText(String text) {
    if (text.isEmpty) return text;
    final sb = StringBuffer();
    var cursor = 0;

    for (final match in _tokenPattern.allMatches(text)) {
      if (match.start > cursor) {
        sb.write(text.substring(cursor, match.start));
      }
      sb.write(addStressToWord(match.group(0)!));
      cursor = match.end;
    }

    if (cursor < text.length) {
      sb.write(text.substring(cursor));
    }
    return sb.toString();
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
