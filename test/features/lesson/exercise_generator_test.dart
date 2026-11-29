import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/language/script_helper.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/learning_path/data/progression_models.dart';
import 'package:bible_game/features/lesson/data/exercise_generator.dart';
import 'package:bible_game/features/lesson/data/lesson_models.dart';

void main() {
  group('ScriptHelper & Russian Transliteration/Stress', () {
    test('transliterates Cyrillic cleanly preserving case', () {
      final helper = ScriptHelperRegistry.forLanguage('rus');
      expect(
        helper.transliterate('В начале сотворил Бог небо и землю.'),
        'V nachale sotvoril Bog nebo i zemlyu.',
      );
      expect(helper.transliterate('Ева'), 'Yeva');
    });

    test('applies stress marks on starter vocabulary', () {
      final helper = ScriptHelperRegistry.forLanguage('rus');
      final stressed = helper.applyStressMarks('В начале было Слово');
      expect(stressed, contains('нача\u0301ле'));
      expect(stressed, contains('Сло\u0301во'));
    });

    test('falls back cleanly to GenericScriptHelper for non-Russian languages',
        () {
      final helper = ScriptHelperRegistry.forLanguage('spa');
      expect(helper, isA<GenericScriptHelper>());
      expect(
        helper.tokenizeWords('En el principio creó Dios los cielos.'),
        ['En', 'el', 'principio', 'creó', 'Dios', 'los', 'cielos'],
      );
    });
  });

  group('ExerciseGenerator', () {
    late List<ParallelVersePair> starterPairs;

    setUp(() {
      starterPairs = const [
        ParallelVersePair(
          verseId: 'GEN_1_1',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 1,
          bridgeText: 'In the beginning God created the heavens and the earth.',
          targetText: 'В начале сотворил Бог небо и землю.',
        ),
        ParallelVersePair(
          verseId: 'GEN_1_2',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 2,
          bridgeText: 'Now the earth was formless and void.',
          targetText: 'Земля же была безвидна и пуста.',
        ),
        ParallelVersePair(
          verseId: 'GEN_1_3',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 3,
          bridgeText: 'And God said, Let there be light.',
          targetText: 'И сказал Бог: да будет свет.',
        ),
      ];
    });

    test('generates 10 non-repeating exercises covering all mechanics', () {
      final generator = ExerciseGenerator(random: Random(42));
      final exercises = generator.generateLesson(
        focusVerses: starterPairs,
        chapterPool: starterPairs,
        targetLanguageCode: 'rus',
        maxSteps: 10,
      );

      expect(exercises.length, 10);
      final types = exercises.map((e) => e.type).toSet();
      expect(types.length, 10);
      expect(types, containsAll(ExerciseType.values));

      final cloze = exercises.whereType<ClozeExercise>().first;
      expect(cloze.maskedTargetText, contains('_____'));
      expect(cloze.choices.length, inInclusiveRange(3, 4));
      expect(cloze.choices, contains(cloze.missingWord));

      final match = exercises.whereType<MatchingPairsExercise>().first;
      expect(match.pairs.length, inInclusiveRange(4, 5));
      expect(match.shuffledTargets.length, match.pairs.length);

      final wb = exercises.whereType<WordBankExercise>().first;
      expect(wb.bankChips.length, greaterThanOrEqualTo(wb.expectedTargetWords.length));
    });

    test('works dynamically for arbitrary non-Russian language pairs', () {
      final generator = ExerciseGenerator(random: Random(7));
      const spanishPairs = [
        ParallelVersePair(
          verseId: 'JHN_01_01',
          bookId: 'JHN',
          chapterNumber: 1,
          verseNumber: 1,
          bridgeText: 'In the beginning was the Word',
          targetText: 'En el principio era el Verbo',
        ),
        ParallelVersePair(
          verseId: 'JHN_01_02',
          bookId: 'JHN',
          chapterNumber: 1,
          verseNumber: 2,
          bridgeText: 'He was with God in the beginning',
          targetText: 'Este era en el principio con Dios',
        ),
        ParallelVersePair(
          verseId: 'JHN_01_03',
          bookId: 'JHN',
          chapterNumber: 1,
          verseNumber: 3,
          bridgeText: 'Through Him all things were made',
          targetText: 'Todas las cosas por él fueron hechas',
        ),
        ParallelVersePair(
          verseId: 'JHN_01_04',
          bookId: 'JHN',
          chapterNumber: 1,
          verseNumber: 4,
          bridgeText: 'In Him was life and light',
          targetText: 'En él estaba la vida y la luz',
        ),
      ];

      final exercises = generator.generateLesson(
        focusVerses: spanishPairs,
        chapterPool: spanishPairs,
        targetLanguageCode: 'spa',
      );
      expect(exercises.length, 10);
      expect(exercises.map((e) => e.type).toSet(), containsAll(ExerciseType.values));
    });

    test('generates mistake review session from SavedMistake list', () {
      final generator = ExerciseGenerator(random: Random(1));
      final review = generator.generateMistakeReview(
        mistakes: const [
          SavedMistake(
            verseId: 'GEN_01_01',
            bookId: 'GEN',
            chapterNumber: 1,
            verseNumber: 1,
            bridgeText: 'In the beginning God created the heavens and the earth.',
            targetText: 'В начале сотворил Бог небо и землю.',
            bridgeTranslationId: 'BSB',
            targetTranslationId: 'rus_syn',
            missedCount: 2,
            lastMissedAtIso: '2026-11-27T00:00:00Z',
          ),
        ],
        targetLanguageCode: 'rus',
      );

      expect(review.length, 1);
      expect(review.first, isA<WordBankExercise>());
    });
  });
}
