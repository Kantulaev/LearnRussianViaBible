import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/language/russian_tokenizer.dart';

/// A single slot inside a progressively masked verse.
@immutable
class VanishingSlot {
  const VanishingSlot({
    required this.token,
    required this.isHidden,
    required this.firstLetterHint,
  });

  final VerseToken token;
  final bool isHidden;
  final String firstLetterHint;
}

/// Deterministic progressive word masking engine for stages `0..4`:
/// - Stage 0: 0% hidden (Read & Listen)
/// - Stage 1: 20% content words hidden (skips 1–2 letter prepositions first)
/// - Stage 2: 50% hidden
/// - Stage 3: 80% hidden
/// - Stage 4: 100% hidden (Full recall)
abstract final class VanishingTextEngine {
  static double hiddenFractionForStage(int stage) {
    return switch (stage.clamp(0, 4)) {
      0 => 0.0,
      1 => 0.20,
      2 => 0.50,
      3 => 0.80,
      _ => 1.0,
    };
  }

  /// Generates deterministic [VanishingSlot]s for [text] using seed
  /// `verseId.hashCode ^ stage`.
  static List<VanishingSlot> maskVerse({
    required String verseId,
    required String text,
    required int stage,
  }) {
    final tokens = RussianTokenizer.tokenize(text);
    final wordTokens = tokens.where((t) => t.isWord).toList(growable: false);
    if (wordTokens.isEmpty) {
      return tokens
          .map(
            (t) => VanishingSlot(
              token: t,
              isHidden: false,
              firstLetterHint: '',
            ),
          )
          .toList(growable: false);
    }

    final clampedStage = stage.clamp(0, 4);
    final fraction = hiddenFractionForStage(clampedStage);
    final hiddenWordIndices = <int>{};

    if (fraction >= 1.0) {
      for (final w in wordTokens) {
        hiddenWordIndices.add(w.wordIndex);
      }
    } else if (fraction > 0.0) {
      final rng = math.Random(verseId.hashCode ^ clampedStage);

      // Prioritize content words (length >= 3) before short 1–2 letter prepositions.
      final contentWords = wordTokens
          .where((w) => w.cleanWord.length >= 3)
          .toList()
        ..shuffle(rng);
      final shortWords = wordTokens
          .where((w) => w.cleanWord.length < 3)
          .toList()
        ..shuffle(rng);

      final ordered = [...contentWords, ...shortWords];
      final targetCount = (wordTokens.length * fraction).round().clamp(1, wordTokens.length);
      for (var i = 0; i < targetCount && i < ordered.length; i++) {
        hiddenWordIndices.add(ordered[i].wordIndex);
      }
    }

    return tokens.map((t) {
      final hidden = t.isWord && hiddenWordIndices.contains(t.wordIndex);
      final firstChar = t.cleanWord.isNotEmpty ? t.cleanWord[0] : '';
      return VanishingSlot(
        token: t,
        isHidden: hidden,
        firstLetterHint: firstChar,
      );
    }).toList(growable: false);
  }
}
