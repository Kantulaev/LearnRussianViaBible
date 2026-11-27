import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/language/russian_stemmer.dart';
import '../../../core/language/russian_tokenizer.dart';
import 'biblical_term_models.dart';

/// Fast in-memory stem-lookup matcher loaded once from
/// `assets/data/biblical_terms_bridge.json`.
class BiblicalTermsMatcher {
  BiblicalTermsMatcher._(this.entries, this._stemLookup);

  static const String assetPath = 'assets/data/biblical_terms_bridge.json';

  final List<BiblicalTermEntry> entries;
  final Map<String, BiblicalTermEntry> _stemLookup;

  static BiblicalTermsMatcher? _cached;

  /// Loads and caches the matcher in memory. Safe to call repeatedly.
  static Future<BiblicalTermsMatcher> load() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString(assetPath);
    final matcher = fromJsonString(raw);
    _cached = matcher;
    return matcher;
  }

  /// Constructs a matcher directly from raw JSON (useful for unit tests).
  static BiblicalTermsMatcher fromJsonString(String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final list = (decoded['entries'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BiblicalTermEntry.fromJson)
        .toList(growable: false);

    final lookup = <String, BiblicalTermEntry>{};
    for (final entry in list) {
      final lemmaNorm = RussianTokenizer.normalizeWord(entry.russianLemma);
      if (lemmaNorm.isNotEmpty) {
        lookup.putIfAbsent(lemmaNorm, () => entry);
      }
      for (final stem in entry.russianStems) {
        final normStem = RussianTokenizer.normalizeWord(stem);
        if (normStem.isNotEmpty) {
          lookup.putIfAbsent(normStem, () => entry);
        }
      }
    }
    return BiblicalTermsMatcher._(list, lookup);
  }

  /// Finds a matching [BiblicalTermEntry] for [word] via exact lemma,
  /// stem prefix, or [RussianStemmer.stem].
  BiblicalTermEntry? matchWord(String word) {
    final norm = RussianTokenizer.normalizeWord(word);
    if (norm.length < 3) return null;

    final exact = _stemLookup[norm];
    if (exact != null) return exact;

    final stemmed = RussianStemmer.stem(norm);
    final byStem = _stemLookup[stemmed];
    if (byStem != null) return byStem;

    for (final kv in _stemLookup.entries) {
      if (kv.key.length >= 4 && norm.startsWith(kv.key)) {
        return kv.value;
      }
    }
    return null;
  }
}
