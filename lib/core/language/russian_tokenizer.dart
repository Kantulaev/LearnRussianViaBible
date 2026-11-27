import 'package:flutter/foundation.dart';

/// Structured token produced by [RussianTokenizer] preserving layout,
/// punctuation, token indices, and `ё -> е` normalized forms for fuzzy matching.
@immutable
class VerseToken {
  const VerseToken({
    required this.index,
    required this.wordIndex,
    required this.raw,
    required this.cleanWord,
    required this.lowercase,
    required this.normalized,
    required this.isWord,
  });

  /// Position in the full token stream (including punctuation/whitespace).
  final int index;

  /// Position among word tokens (`0..N-1`), or `-1` for non-word tokens.
  final int wordIndex;

  /// Exact substring from the source text.
  final String raw;

  /// Word without combining acute stress marks (`\u0301`), or `''` if non-word.
  final String cleanWord;

  /// Lowercase [cleanWord].
  final String lowercase;

  /// Lowercase [cleanWord] with `ё` normalized to `е`.
  final String normalized;

  final bool isWord;
}

/// Tokenizes Russian (and multilingual) verse strings into [VerseToken]s while
/// faithfully preserving punctuation, whitespace, and exact indices.
abstract final class RussianTokenizer {
  static final RegExp _wordPattern = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true);

  /// Normalizes a word for fuzzy matching: strips stress marks (`\u0301`),
  /// lowercases, and folds `ё` -> `е`.
  static String normalizeWord(String word) {
    return word
        .replaceAll('\u0301', '')
        .toLowerCase()
        .replaceAll('ё', 'е')
        .trim();
  }

  /// Strips combining acute stress marks (`\u0301`) while preserving case.
  static String stripStress(String text) => text.replaceAll('\u0301', '');

  /// Splits [text] into alternating word and punctuation/whitespace tokens.
  static List<VerseToken> tokenize(String text) {
    final tokens = <VerseToken>[];
    var cursor = 0;
    var tokenIndex = 0;
    var wordIndex = 0;

    for (final match in _wordPattern.allMatches(text)) {
      if (match.start > cursor) {
        final gap = text.substring(cursor, match.start);
        tokens.add(
          VerseToken(
            index: tokenIndex++,
            wordIndex: -1,
            raw: gap,
            cleanWord: '',
            lowercase: '',
            normalized: '',
            isWord: false,
          ),
        );
      }

      final rawWord = match.group(0)!;
      final clean = stripStress(rawWord);
      final lower = clean.toLowerCase();
      final norm = lower.replaceAll('ё', 'е');

      tokens.add(
        VerseToken(
          index: tokenIndex++,
          wordIndex: wordIndex++,
          raw: rawWord,
          cleanWord: clean,
          lowercase: lower,
          normalized: norm,
          isWord: true,
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      tokens.add(
        VerseToken(
          index: tokenIndex,
          wordIndex: -1,
          raw: text.substring(cursor),
          cleanWord: '',
          lowercase: '',
          normalized: '',
          isWord: false,
        ),
      );
    }

    return tokens;
  }

  /// Returns only word tokens from [text].
  static List<VerseToken> tokenizeWords(String text) =>
      tokenize(text).where((t) => t.isWord).toList(growable: false);
}
