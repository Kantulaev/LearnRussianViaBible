import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/features/lesson/domain/flexible_answer_validator.dart';

void main() {
  group('FlexibleAnswerValidator', () {
    test('accepts exact match ignoring stress, case, ё/е, and punctuation', () {
      final res = FlexibleAnswerValidator.validateWordBank(
        userWords: ['В', 'нача́ле', 'сотворил', 'Бог', 'небо', 'и', 'землю'],
        expectedWords: ['в', 'начале', 'сотворил', 'бог', 'небо', 'и', 'землю'],
        canonicalAnswer: 'В начале сотворил Бог небо и землю.',
      );
      expect(res.isCorrect, isTrue);
      expect(res.matchType, AnswerMatchType.exact);
    });

    test('accepts valid Russian word-order swap as validAlternative', () {
      final res = FlexibleAnswerValidator.validateWordBank(
        userWords: ['В', 'начале', 'Бог', 'сотворил', 'небо', 'и', 'землю'],
        expectedWords: ['В', 'начале', 'сотворил', 'Бог', 'небо', 'и', 'землю'],
        canonicalAnswer: 'В начале сотворил Бог небо и землю.',
      );
      expect(res.isCorrect, isTrue);
      expect(res.matchType, AnswerMatchType.validAlternative);
      expect(res.feedbackNote, contains('Original verse:'));
    });

    test('rejects dangling preposition at end of sentence', () {
      final res = FlexibleAnswerValidator.validateWordBank(
        userWords: ['начале', 'сотворил', 'Бог', 'небо', 'и', 'землю', 'В'],
        expectedWords: ['В', 'начале', 'сотворил', 'Бог', 'небо', 'и', 'землю'],
        canonicalAnswer: 'В начале сотворил Бог небо и землю.',
      );
      expect(res.isCorrect, isFalse);
      expect(res.matchType, AnswerMatchType.incorrect);
    });

    test('rejects extra distractor word', () {
      final res = FlexibleAnswerValidator.validateWordBank(
        userWords: [
          'В',
          'начале',
          'сотворил',
          'Бог',
          'небо',
          'и',
          'землю',
          'вода',
        ],
        expectedWords: ['В', 'начале', 'сотворил', 'Бог', 'небо', 'и', 'землю'],
        canonicalAnswer: 'В начале сотворил Бог небо и землю.',
      );
      expect(res.isCorrect, isFalse);
      expect(res.matchType, AnswerMatchType.incorrect);
    });

    test('handles ё/е, stress stripping, and minor typo tolerance in typed mode',
        () {
      final exactWithYo = FlexibleAnswerValidator.validateTyped(
        userInput: 'Пётр сказа́л сло́во!',
        expectedText: 'Петр сказал слово',
      );
      expect(exactWithYo.isCorrect, isTrue);
      expect(exactWithYo.matchType, AnswerMatchType.exact);

      // 1-char typo in 8-letter word 'сотворил' -> 'сатворил'
      final typo = FlexibleAnswerValidator.validateTyped(
        userInput: 'В начале сатворил Бог небо',
        expectedText: 'В начале сотворил Бог небо',
      );
      expect(typo.isCorrect, isTrue);
      expect(typo.matchType, AnswerMatchType.almostCorrectWithTypo);
      expect(typo.feedbackNote, contains('Tiny typo'));
    });
  });
}
