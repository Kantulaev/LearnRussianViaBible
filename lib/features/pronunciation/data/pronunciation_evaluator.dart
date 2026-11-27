import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/language/russian_tokenizer.dart';

enum WordMatchQuality {
  pending,
  exact,
  close,
  missed,
}

@immutable
class EvaluatedWord {
  const EvaluatedWord({
    required this.word,
    required this.cleanWord,
    required this.quality,
    required this.similarity,
  });

  final String word;
  final String cleanWord;
  final WordMatchQuality quality;
  final double similarity;
}

@immutable
class PronunciationEvaluationResult {
  const PronunciationEvaluationResult({
    required this.words,
    required this.accuracyPercent,
  });

  final List<EvaluatedWord> words;
  final int accuracyPercent;
}

/// Evaluates spoken STT output against an expected Russian verse using
/// `ё -> е` normalization, Longest Common Subsequence (LCS) token alignment,
/// and normalized Levenshtein distance:
/// - `>= 0.80` -> [WordMatchQuality.exact]
/// - `0.55..0.79` -> [WordMatchQuality.close]
/// - `< 0.55` -> [WordMatchQuality.missed]
abstract final class PronunciationEvaluator {
  static PronunciationEvaluationResult evaluate({
    required String expectedText,
    required String recognizedText,
    bool isFinal = true,
  }) {
    final targetTokens = RussianTokenizer.tokenizeWords(expectedText);
    final spokenTokens = RussianTokenizer.tokenizeWords(recognizedText);

    if (targetTokens.isEmpty) {
      return const PronunciationEvaluationResult(words: [], accuracyPercent: 0);
    }

    if (spokenTokens.isEmpty) {
      return PronunciationEvaluationResult(
        words: targetTokens
            .map(
              (t) => EvaluatedWord(
                word: t.raw,
                cleanWord: t.cleanWord,
                quality:
                    isFinal ? WordMatchQuality.missed : WordMatchQuality.pending,
                similarity: 0.0,
              ),
            )
            .toList(growable: false),
        accuracyPercent: 0,
      );
    }

    // Align targetTokens[i] with best matching spokenTokens[j] in monotonic LCS order.
    final m = targetTokens.length;
    final n = spokenTokens.length;
    final dp = List.generate(m + 1, (_) => List<double>.filled(n + 1, 0.0));

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        final sim = _similarity(
          targetTokens[i - 1].normalized,
          spokenTokens[j - 1].normalized,
        );
        final matchScore = sim >= 0.55 ? sim : 0.0;
        dp[i][j] = math.max(
          dp[i - 1][j - 1] + matchScore,
          math.max(dp[i - 1][j], dp[i][j - 1]),
        );
      }
    }

    // Backtrack best similarity per target word index.
    final bestSim = List<double>.filled(m, 0.0);
    var i = m;
    var j = n;
    while (i > 0 && j > 0) {
      final sim = _similarity(
        targetTokens[i - 1].normalized,
        spokenTokens[j - 1].normalized,
      );
      final matchScore = sim >= 0.55 ? sim : 0.0;
      if (matchScore > 0 &&
          (dp[i][j] - (dp[i - 1][j - 1] + matchScore)).abs() < 1e-6) {
        bestSim[i - 1] = sim;
        i--;
        j--;
      } else if (dp[i - 1][j] >= dp[i][j - 1]) {
        i--;
      } else {
        j--;
      }
    }

    var sumScore = 0.0;
    final evaluated = <EvaluatedWord>[];
    for (var k = 0; k < m; k++) {
      final s = bestSim[k];
      final WordMatchQuality quality;
      if (s >= 0.80) {
        quality = WordMatchQuality.exact;
        sumScore += 1.0;
      } else if (s >= 0.55) {
        quality = WordMatchQuality.close;
        sumScore += 0.65;
      } else {
        quality = isFinal ? WordMatchQuality.missed : WordMatchQuality.pending;
      }
      evaluated.add(
        EvaluatedWord(
          word: targetTokens[k].raw,
          cleanWord: targetTokens[k].cleanWord,
          quality: quality,
          similarity: s,
        ),
      );
    }

    final accuracy = ((sumScore / m) * 100).round().clamp(0, 100);
    return PronunciationEvaluationResult(
      words: evaluated,
      accuracyPercent: accuracy,
    );
  }

  static double _similarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final maxLen = math.max(a.length, b.length);
    final dist = _levenshtein(a, b);
    return (1.0 - (dist / maxLen)).clamp(0.0, 1.0);
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = math.min(
          curr[j - 1] + 1,
          math.min(prev[j] + 1, prev[j - 1] + cost),
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
