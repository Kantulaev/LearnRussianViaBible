import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/language/russian_stress_service.dart';
import '../../../core/language/russian_tokenizer.dart';

enum WordMatchQuality {
  pending,
  exact,
  close,
  missed,
}

enum LetterMatchQuality {
  pending,
  exact,
  substituted,
  missed,
}

enum StressMatchQuality {
  pending,
  exact,
  shifted,
  missed,
  singleSyllable,
}

@immutable
class EvaluatedLetter {
  const EvaluatedLetter({
    required this.expectedChar,
    this.spokenChar,
    required this.quality,
    this.isStressed = false,
  });

  final String expectedChar;
  final String? spokenChar;
  final LetterMatchQuality quality;
  final bool isStressed;
}

@immutable
class EvaluatedWord {
  const EvaluatedWord({
    required this.word,
    required this.cleanWord,
    required this.quality,
    required this.similarity,
    this.heardWord,
    this.letters = const [],
    this.stressQuality = StressMatchQuality.pending,
    this.stressedCharIndex,
  });

  final String word;
  final String cleanWord;
  final WordMatchQuality quality;
  final double similarity;
  final String? heardWord;
  final List<EvaluatedLetter> letters;
  final StressMatchQuality stressQuality;
  final int? stressedCharIndex;
}

@immutable
class PronunciationEvaluationResult {
  const PronunciationEvaluationResult({
    required this.words,
    required this.accuracyPercent,
    this.wordAccuracyPercent = 0,
    this.letterAccuracyPercent = 0,
    this.stressAccuracyPercent = 0,
    this.recognizedRaw = '',
  });

  final List<EvaluatedWord> words;
  final int accuracyPercent;
  final int wordAccuracyPercent;
  final int letterAccuracyPercent;
  final int stressAccuracyPercent;
  final String recognizedRaw;
}

/// Evaluates spoken Russian STT output against an expected verse at three
/// granular levels:
/// 1. **Words**: Monotonic LCS token alignment + normalized Levenshtein distance
/// 2. **Letters**: Character-level edit trace showing exact, substituted, and
///    missed Cyrillic letters (detecting `о/а` аканье, `е/и`, voicing shifts)
/// 3. **Stress (Ударение)**: Checks whether the stressed vowel (from `\u0301` or
///    `ё`) survived unreduced and matched without shift in the spoken form.
abstract final class PronunciationEvaluator {
  static final RegExp _vowels = RegExp(r'[аеиоуыэюяё]');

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
        recognizedRaw: recognizedText,
      );
    }

    final m = targetTokens.length;
    final n = spokenTokens.length;
    final dp = List.generate(m + 1, (_) => List<double>.filled(n + 1, 0.0));

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        final sim = _similarity(
          targetTokens[i - 1].normalized,
          spokenTokens[j - 1].normalized,
        );
        final matchScore = sim >= 0.45 ? sim : 0.0;
        dp[i][j] = math.max(
          dp[i - 1][j - 1] + matchScore,
          math.max(dp[i - 1][j], dp[i][j - 1]),
        );
      }
    }

    final alignedSpokenIdx = List<int?>.filled(m, null);
    final bestSim = List<double>.filled(m, 0.0);
    var i = m;
    var j = n;
    while (i > 0 && j > 0) {
      final sim = _similarity(
        targetTokens[i - 1].normalized,
        spokenTokens[j - 1].normalized,
      );
      final matchScore = sim >= 0.45 ? sim : 0.0;
      if (matchScore > 0 &&
          (dp[i][j] - (dp[i - 1][j - 1] + matchScore)).abs() < 1e-6) {
        bestSim[i - 1] = sim;
        alignedSpokenIdx[i - 1] = j - 1;
        i--;
        j--;
      } else if (dp[i - 1][j] >= dp[i][j - 1]) {
        i--;
      } else {
        j--;
      }
    }

    var sumWordScore = 0.0;
    var matchedLetters = 0;
    var totalLetters = 0;
    var polysyllabicCount = 0;
    var stressGoodCount = 0;

    final evaluated = <EvaluatedWord>[];
    for (var k = 0; k < m; k++) {
      final targetTok = targetTokens[k];
      final s = bestSim[k];
      final spokenIdx = alignedSpokenIdx[k];
      final heard = spokenIdx != null ? spokenTokens[spokenIdx].cleanWord : null;

      final WordMatchQuality quality;
      if (s >= 0.80) {
        quality = WordMatchQuality.exact;
        sumWordScore += 1.0;
      } else if (s >= 0.50) {
        quality = WordMatchQuality.close;
        sumWordScore += 0.65;
      } else {
        quality = isFinal ? WordMatchQuality.missed : WordMatchQuality.pending;
      }

      final stressedCharIdx = _findStressedLetterIndex(targetTok.raw);
      final letterTrace = _alignLetters(
        expectedWord: RussianStressService.stripStress(targetTok.cleanWord),
        spokenWord: heard,
        stressedCharIdx: stressedCharIdx,
        isFinal: isFinal,
      );

      for (final l in letterTrace) {
        totalLetters++;
        if (l.quality == LetterMatchQuality.exact) matchedLetters++;
      }

      final plainLower =
          RussianStressService.stripStress(targetTok.cleanWord).toLowerCase();
      final vowelCount = _vowels.allMatches(plainLower).length;

      final StressMatchQuality stressQuality;
      if (vowelCount < 2) {
        stressQuality = StressMatchQuality.singleSyllable;
      } else {
        polysyllabicCount++;
        if (heard == null || quality == WordMatchQuality.missed) {
          stressQuality =
              isFinal ? StressMatchQuality.missed : StressMatchQuality.pending;
        } else if (stressedCharIdx != null &&
            stressedCharIdx < letterTrace.length) {
          final stressedLetter = letterTrace[stressedCharIdx];
          if (stressedLetter.quality == LetterMatchQuality.exact) {
            stressQuality = StressMatchQuality.exact;
            stressGoodCount++;
          } else {
            stressQuality = StressMatchQuality.shifted;
          }
        } else {
          stressQuality = quality == WordMatchQuality.exact
              ? StressMatchQuality.exact
              : StressMatchQuality.shifted;
          if (stressQuality == StressMatchQuality.exact) stressGoodCount++;
        }
      }

      evaluated.add(
        EvaluatedWord(
          word: targetTok.raw,
          cleanWord: targetTok.cleanWord,
          quality: quality,
          similarity: s,
          heardWord: heard,
          letters: letterTrace,
          stressQuality: stressQuality,
          stressedCharIndex: stressedCharIdx,
        ),
      );
    }

    final wordAcc = ((sumWordScore / m) * 100).round().clamp(0, 100);
    final letterAcc = totalLetters == 0
        ? wordAcc
        : ((matchedLetters / totalLetters) * 100).round().clamp(0, 100);
    final stressAcc = polysyllabicCount == 0
        ? wordAcc
        : ((stressGoodCount / polysyllabicCount) * 100).round().clamp(0, 100);

    return PronunciationEvaluationResult(
      words: evaluated,
      accuracyPercent: wordAcc,
      wordAccuracyPercent: wordAcc,
      letterAccuracyPercent: letterAcc,
      stressAccuracyPercent: stressAcc,
      recognizedRaw: recognizedText,
    );
  }

  /// Finds the character index (in stress-stripped clean word) carrying `\u0301` or `ё`.
  static int? _findStressedLetterIndex(String rawWithAcute) {
    var cleanIdx = 0;
    final runes = rawWithAcute.runes.toList();
    int? yoIdx;
    for (var i = 0; i < runes.length; i++) {
      final ch = String.fromCharCode(runes[i]);
      if (ch == RussianStressService.acute) {
        return cleanIdx > 0 ? cleanIdx - 1 : 0;
      }
      if (RegExp(r'[\p{L}]', unicode: true).hasMatch(ch)) {
        if (ch.toLowerCase() == 'ё') yoIdx = cleanIdx;
        cleanIdx++;
      }
    }
    return yoIdx;
  }

  static List<EvaluatedLetter> _alignLetters({
    required String expectedWord,
    required String? spokenWord,
    required int? stressedCharIdx,
    required bool isFinal,
  }) {
    final cleanExpected =
        expectedWord.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
    if (cleanExpected.isEmpty) return const [];
    final chars = cleanExpected.split('');

    if (spokenWord == null || spokenWord.isEmpty) {
      return [
        for (var i = 0; i < chars.length; i++)
          EvaluatedLetter(
            expectedChar: chars[i],
            quality:
                isFinal ? LetterMatchQuality.missed : LetterMatchQuality.pending,
            isStressed: i == stressedCharIdx,
          ),
      ];
    }

    final spokenClean =
        spokenWord.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
    final sChars = spokenClean.split('');
    final m = chars.length;
    final n = sChars.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    for (var i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    String fold(String ch) => ch.toLowerCase().replaceAll('ё', 'е');

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        final cost = fold(chars[i - 1]) == fold(sChars[j - 1]) ? 0 : 1;
        dp[i][j] = math.min(
          dp[i - 1][j - 1] + cost,
          math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1),
        );
      }
    }

    final result = List<EvaluatedLetter?>.filled(m, null);
    var i = m;
    var j = n;
    while (i > 0) {
      if (j > 0) {
        final same = fold(chars[i - 1]) == fold(sChars[j - 1]);
        final cost = same ? 0 : 1;
        if (dp[i][j] == dp[i - 1][j - 1] + cost) {
          result[i - 1] = EvaluatedLetter(
            expectedChar: chars[i - 1],
            spokenChar: sChars[j - 1],
            quality:
                same ? LetterMatchQuality.exact : LetterMatchQuality.substituted,
            isStressed: (i - 1) == stressedCharIdx,
          );
          i--;
          j--;
          continue;
        }
      }
      if (dp[i][j] == dp[i - 1][j] + 1) {
        result[i - 1] = EvaluatedLetter(
          expectedChar: chars[i - 1],
          quality: LetterMatchQuality.missed,
          isStressed: (i - 1) == stressedCharIdx,
        );
        i--;
      } else if (j > 0) {
        j--;
      } else {
        i--;
      }
    }

    return result.whereType<EvaluatedLetter>().toList(growable: false);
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
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
