import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/language/russian_tokenizer.dart';
import 'root_models.dart';

/// Loads and indexes `assets/data/russian_roots.json` for fast root matching.
class RootExplorerService {
  RootExplorerService._(this.roots);

  static const String assetPath = 'assets/data/russian_roots.json';

  final List<RussianRootEntry> roots;

  static RootExplorerService? _cached;

  static Future<RootExplorerService> load() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString(assetPath);
    final service = fromJsonString(raw);
    _cached = service;
    return service;
  }

  static RootExplorerService fromJsonString(String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final list = (decoded['roots'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RussianRootEntry.fromJson)
        .toList(growable: false);
    return RootExplorerService._(list);
  }

  /// Finds the root family matching [word] using normalized substring/prefix patterns.
  RussianRootEntry? matchWord(String word) {
    final norm = RussianTokenizer.normalizeWord(word);
    if (norm.length < 3) return null;

    for (final root in roots) {
      for (final pattern in root.matchPatterns) {
        final patNorm = RussianTokenizer.normalizeWord(pattern);
        if (patNorm.length >= 3 && norm.contains(patNorm)) {
          return root;
        }
      }
    }
    return null;
  }

  /// Finds the first root family discovered across a list of Russian verse texts.
  RussianRootEntry? findFirstInTexts(Iterable<String> texts) {
    for (final text in texts) {
      for (final token in RussianTokenizer.tokenizeWords(text)) {
        final found = matchWord(token.normalized);
        if (found != null) return found;
      }
    }
    return roots.isNotEmpty ? roots.first : null;
  }
}
