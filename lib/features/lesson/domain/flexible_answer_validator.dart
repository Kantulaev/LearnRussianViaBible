import 'dart:math' as math;

import 'package:flutter/foundation.dart';

enum AnswerMatchType {
  exact,
  validAlternative,
  almostCorrectWithTypo,
  incorrect,
}

@immutable
class AnswerCheckResult {
  const AnswerCheckResult({
    required this.isCorrect,
    required this.matchType,
    required this.canonicalAnswer,
    this.feedbackNote,
  });

  final bool isCorrect;
  final AnswerMatchType matchType;
  final String canonicalAnswer;
  final String? feedbackNote;
}

/// Flexible, forgiving Russian answer validator handling:
/// - Unicode stress stripping (`\u0301`), `ё -> е` folding, punctuation stripping
/// - Valid Russian word-order permutations (with syntax guard against dangling
///   or doubled prepositions, plus optional connective particle `и/же/а`)
/// - Minor spelling typos in typed/voice recall via Levenshtein distance
abstract final class FlexibleAnswerValidator {
  static final RegExp _punctuationPattern = RegExp(
    r'''[.,;:!?—\-«»"'’()\[\]]+''',
    unicode: true,
  );
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  static const Set<String> _prepositions = {
    'в', 'во', 'на', 'с', 'со', 'к', 'ко', 'от', 'из', 'по', 'о', 'об', 'у',
    'до', 'для', 'без', 'над', 'под', 'за', 'при', 'перед', 'через',
  };

  static const Set<String> _optionalParticles = {'и', 'же', 'а'};

  /// Normalizes text: strips `\u0301`, lowercases, folds `ё -> е`, removes
  /// punctuation, and collapses whitespace.
  static String normalize(String text) {
    return text
        .replaceAll('\u0301', '')
        .toLowerCase()
        .replaceAll('ё', 'е')
        .replaceAll(_punctuationPattern, ' ')
        .replaceAll(_whitespacePattern, ' ')
        .trim();
  }

  static List<String> _tokenize(String text) {
    final norm = normalize(text);
    if (norm.isEmpty) return const [];
    return norm.split(' ').where((t) => t.isNotEmpty).toList(growable: false);
  }

  /// Validates a Word Bank / Sentence Assembly answer.
  static AnswerCheckResult validateWordBank({
    required List<String> userWords,
    required List<String> expectedWords,
    required String canonicalAnswer,
  }) {
    final userTokens = userWords.map(normalize).where((w) => w.isNotEmpty).toList();
    final targetTokens =
        expectedWords.map(normalize).where((w) => w.isNotEmpty).toList();

    if (userTokens.isEmpty || targetTokens.isEmpty) {
      return AnswerCheckResult(
        isCorrect: false,
        matchType: AnswerMatchType.incorrect,
        canonicalAnswer: canonicalAnswer,
      );
    }

    // 1. Exact sequence match
    if (_listEquals(userTokens, targetTokens)) {
      return AnswerCheckResult(
        isCorrect: true,
        matchType: AnswerMatchType.exact,
        canonicalAnswer: canonicalAnswer,
      );
    }

    // 2. Valid alternative Russian word order (with multiset + syntax guard)
    if (_isValidRussianPermutation(userTokens, targetTokens)) {
      return AnswerCheckResult(
        isCorrect: true,
        matchType: AnswerMatchType.validAlternative,
        canonicalAnswer: canonicalAnswer,
        feedbackNote: 'That also works! Original verse: $canonicalAnswer',
      );
    }

    return AnswerCheckResult(
      isCorrect: false,
      matchType: AnswerMatchType.incorrect,
      canonicalAnswer: canonicalAnswer,
    );
  }

  /// Validates a Typed Input / Memorizer / Voice Recall answer.
  static AnswerCheckResult validateTyped({
    required String userInput,
    required String expectedText,
  }) {
    final userTokens = _tokenize(userInput);
    final targetTokens = _tokenize(expectedText);

    if (userTokens.isEmpty || targetTokens.isEmpty) {
      return AnswerCheckResult(
        isCorrect: false,
        matchType: AnswerMatchType.incorrect,
        canonicalAnswer: expectedText,
      );
    }

    // 1. Exact normalized match
    if (_listEquals(userTokens, targetTokens)) {
      return AnswerCheckResult(
        isCorrect: true,
        matchType: AnswerMatchType.exact,
        canonicalAnswer: expectedText,
      );
    }

    // 2. Exact word-order permutation
    if (_isValidRussianPermutation(userTokens, targetTokens)) {
      return AnswerCheckResult(
        isCorrect: true,
        matchType: AnswerMatchType.validAlternative,
        canonicalAnswer: expectedText,
        feedbackNote: 'That also works! Original verse: $expectedText',
      );
    }

    // 3. Minor spelling typo tolerance (per-word Levenshtein)
    if (userTokens.length == targetTokens.length) {
      var allWithinTypoBudget = true;
      var hadTypo = false;
      for (var i = 0; i < targetTokens.length; i++) {
        final u = userTokens[i];
        final t = targetTokens[i];
        if (u == t) continue;
        if (!_isAcceptableTypo(u, t)) {
          allWithinTypoBudget = false;
          break;
        }
        hadTypo = true;
      }
      if (allWithinTypoBudget && hadTypo) {
        return AnswerCheckResult(
          isCorrect: true,
          matchType: AnswerMatchType.almostCorrectWithTypo,
          canonicalAnswer: expectedText,
          feedbackNote: 'Tiny typo, still counts! Original: $expectedText',
        );
      }
    }

    return AnswerCheckResult(
      isCorrect: false,
      matchType: AnswerMatchType.incorrect,
      canonicalAnswer: expectedText,
    );
  }

  static bool _isValidRussianPermutation(
    List<String> userTokens,
    List<String> targetTokens,
  ) {
    // Check multiset match (or single optional particle `и/же/а` omitted/swapped)
    final multisetMatches = _sameMultiset(userTokens, targetTokens) ||
        _matchesWithOptionalParticle(userTokens, targetTokens);
    if (!multisetMatches) return false;

    // Basic Russian syntax guard:
    // 1) No standalone preposition dangling as the very last word
    if (_prepositions.contains(userTokens.last)) {
      return false;
    }

    // 2) No two prepositions placed back-to-back unless originally adjacent
    final targetHadAdjacentPreps = _hasAdjacentPrepositions(targetTokens);
    if (!targetHadAdjacentPreps && _hasAdjacentPrepositions(userTokens)) {
      return false;
    }

    return true;
  }

  static bool _hasAdjacentPrepositions(List<String> tokens) {
    for (var i = 0; i < tokens.length - 1; i++) {
      if (_prepositions.contains(tokens[i]) &&
          _prepositions.contains(tokens[i + 1])) {
        return true;
      }
    }
    return false;
  }

  static bool _sameMultiset(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final counts = <String, int>{};
    for (final w in a) {
      counts[w] = (counts[w] ?? 0) + 1;
    }
    for (final w in b) {
      final c = counts[w];
      if (c == null || c == 0) return false;
      counts[w] = c - 1;
    }
    return true;
  }

  static bool _matchesWithOptionalParticle(
    List<String> user,
    List<String> target,
  ) {
    if ((target.length - user.length).abs() != 1) return false;
    final longer = target.length > user.length ? target : user;
    final shorter = target.length > user.length ? user : target;

    final countsLong = <String, int>{};
    for (final w in longer) {
      countsLong[w] = (countsLong[w] ?? 0) + 1;
    }
    for (final w in shorter) {
      final c = countsLong[w];
      if (c == null || c == 0) return false;
      countsLong[w] = c - 1;
    }

    for (final entry in countsLong.entries) {
      if (entry.value > 0 && !_optionalParticles.contains(entry.key)) {
        return false;
      }
    }
    return true;
  }

  static bool _isAcceptableTypo(String user, String target) {
    final len = target.length;
    if (len < 5) return false;
    final maxEdits = len >= 9 ? 2 : 1;
    final dist = _levenshtein(user, target);
    if (dist > maxEdits) return false;
    final maxLen = math.max(user.length, target.length);
    final similarity = 1.0 - (dist / maxLen);
    return similarity >= 0.80;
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

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
