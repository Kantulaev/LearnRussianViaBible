import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/language/russian_tokenizer.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/core/storage/local_bible_index.dart';
import 'package:bible_game/core/theme/liquid_glass.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/learning_path/data/curriculum.dart';
import 'package:bible_game/features/learning_path/data/progression_models.dart';
import 'package:bible_game/features/learning_path/presentation/widgets/lesson_node_orb.dart';
import 'package:bible_game/features/learning_path/providers/progression_provider.dart';
import 'package:bible_game/features/lesson/data/lesson_models.dart';
import 'package:bible_game/features/lesson/domain/lesson_generator.dart';

void main() {
  group('10-Unit / 40-Node / 120-Verse Snake Curriculum & Round Engine', () {
    late LocalBibleIndex index;

    setUpAll(() {
      final raw =
          File('assets/data/course_verses_bilingual.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      index = LocalBibleIndex();
      for (final item in decoded['verses'] as List<dynamic>) {
        final m = item as Map<String, dynamic>;
        index.putVerse(
          bookUsfm: (m['usfm'] ?? '').toString(),
          bookNumber: (m['book'] as num).toInt(),
          chapter: (m['chapter'] as num).toInt(),
          verse: (m['verse'] as num).toInt(),
          russianText: (m['ru'] ?? '').toString(),
          englishText: (m['en'] ?? '').toString(),
        );
      }
    });

    test('Curriculum defines 10 units, 40 unique nodes, 120 unique verses, and 164 rounds',
        () {
      expect(LearningCurriculum.units.length, 10);
      expect(LearningCurriculum.flatLessons.length, 40);

      final uniqueRefKeys = <String>{};
      var totalRounds = 0;

      for (final lesson in LearningCurriculum.flatLessons) {
        expect(lesson.verseRefs.length, 3,
            reason: '${lesson.id} must have exactly 3 verses');
        totalRounds += lesson.totalRounds;
        for (final r in lesson.verseRefs) {
          final key = '${r.bookUsfm}_${r.chapter}_${r.verse}';
          expect(uniqueRefKeys.add(key), isTrue,
              reason: 'Duplicate verse $key in ${lesson.id}');
        }
      }

      expect(uniqueRefKeys.length, 120);
      expect(totalRounds, 164); // U1-2: 8*3=24, U3-7: 20*4=80, U8-10: 12*5=60
    });

    test(
        'Every round (1..totalRounds) across all 40 nodes uses ONLY that node\'s 3 verses, keeps commas glued, and has zero duplicate exercise types',
        () {
      final generator = LessonGenerator(random: Random(19));

      for (final lesson in LearningCurriculum.flatLessons) {
        final pairs = index.getParallelVerses(lesson.verseRefs);
        expect(pairs.length, 3,
            reason: 'All 3 offline verses must resolve for ${lesson.id}');
        final nodeVerseIds = pairs.map((p) => p.verseId).toSet();

        for (var round = 1; round <= lesson.totalRounds; round++) {
          final exercises = generator.generateLessonForRound(
            focusVerses: pairs,
            chapterPool: pairs,
            targetLanguageCode: 'rus',
            unitNumber: lesson.unitNumber,
            roundNumber: round,
            totalRounds: lesson.totalRounds,
          );

          expect(exercises.length, 4,
              reason: '${lesson.id} R$round must produce 4 cohesive steps');

          // Zero duplicate ExerciseType in a single round
          final types = exercises.map((e) => e.type).toSet();
          expect(types.length, exercises.length,
              reason: '${lesson.id} R$round has duplicate exercise types');

          // Every exercise strictly stays within this node's 3 verses
          for (final ex in exercises) {
            expect(nodeVerseIds.contains(ex.versePair.verseId), isTrue,
                reason:
                    '${lesson.id} R$round used foreign verse ${ex.versePair.verseId}');
            if (ex is WordBankExercise) {
              expect(ex.expectedTargetWords.any((w) => w.trim() == ','),
                  isFalse,
                  reason: 'Standalone comma token found in ${ex.id}');
            }
            if (ex is VanishingEchoExercise) {
              expect(ex.expectedTargetWords.any((w) => w.trim() == ','),
                  isFalse);
            }
          }

          if (round == 1) {
            expect(exercises[0].type, ExerciseType.verseDiscovery);
            expect(exercises[1].type, ExerciseType.matchingPairs);
            expect(exercises[2].type, ExerciseType.listening);
            expect(exercises[3].type, ExerciseType.trueFalseBlitz);
          } else if (round == 2) {
            expect(exercises[0].type, ExerciseType.listening);
            expect(exercises[1].type, ExerciseType.cloze);
            expect(exercises[2].type, ExerciseType.wordBank);
            expect(exercises[3].type, ExerciseType.matchingPairs);
          } else if (round == 3) {
            expect(exercises[0].type, ExerciseType.wordBank);
            expect(exercises[1].type, ExerciseType.cloze);
            expect(exercises[2].type, ExerciseType.listening);
            expect(
              exercises[3].type,
              lesson.unitNumber <= 2
                  ? ExerciseType.scrollScramble
                  : ExerciseType.verseDetective,
            );
          } else if (round == 4) {
            expect(exercises[0].type, ExerciseType.wordBank);
            expect(exercises[1].type, ExerciseType.verseDetective);
            expect(exercises[2].type, ExerciseType.cloze);
            expect(exercises[3].type, ExerciseType.vanishingEcho);
          } else if (round == 5) {
            expect(exercises[0].type, ExerciseType.vanishingEcho);
            expect(exercises[1].type, ExerciseType.wordBank);
            expect(exercises[2].type, ExerciseType.verseDetective);
            expect(exercises[3].type, ExerciseType.listening);
            final lst = exercises[3] as ListeningExercise;
            expect(lst.useChipAssembly, isTrue);
            expect(lst.hideEnglishUntilAnswered, isTrue);
          }
        }
      }
    });

    test('Multi-round progression unlocks next node only after all rounds complete and awards Unit chest XP once',
        () async {
      final db = await AppDatabase.open(
        factoryOverride: newDatabaseFactoryMemory(),
        dbName: 'snake_mastery_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      final notifier = container.read(progressionProvider.notifier);
      final node1 = LearningCurriculum.flatLessons[0];
      final node2 = LearningCurriculum.flatLessons[1];
      expect(node1.totalRounds, 3);
      expect(notifier.stateForLesson(node1), LessonNodeState.active);
      expect(notifier.stateForLesson(node2), LessonNodeState.locked);

      // Rounds 1 & 2 leave node1 active and node2 still locked
      await notifier.completeLesson(
        lessonId: node1.id,
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'JHN_11_35'},
        totalRounds: node1.totalRounds,
      );
      expect(
        ProgressionNotifier.completedRoundsFor(
            container.read(progressionProvider), node1),
        1,
      );
      expect(notifier.stateForLesson(node1), LessonNodeState.active);
      expect(notifier.stateForLesson(node2), LessonNodeState.locked);

      await notifier.completeLesson(
        lessonId: node1.id,
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'1TH_5_16'},
        totalRounds: node1.totalRounds,
      );
      expect(notifier.stateForLesson(node2), LessonNodeState.locked);

      // Round 3 with 100% accuracy fills ring (legendary/completed) and unlocks node 2
      await notifier.completeLesson(
        lessonId: node1.id,
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'1TH_5_17'},
        totalRounds: node1.totalRounds,
      );
      expect(
        notifier.stateForLesson(node1),
        anyOf(LessonNodeState.completed, LessonNodeState.legendary),
      );
      expect(notifier.stateForLesson(node2), LessonNodeState.active);

      // Complete all 4 nodes of Unit 1 to claim Unit 1 Treasure Chest
      final unit1 = LearningCurriculum.units.first;
      for (final lesson in unit1.lessons.skip(1)) {
        for (var r = 0; r < lesson.totalRounds; r++) {
          await notifier.completeLesson(
            lessonId: lesson.id,
            baseXp: 15,
            accuracy: 1.0,
            practicedVerseIds: const {},
            totalRounds: lesson.totalRounds,
          );
        }
      }
      expect(notifier.isUnitMastered(unit1), isTrue);

      final xpBeforeChest = container.read(progressionProvider).totalXp;
      await notifier.openUnitChest(1, bonusXp: 30);
      await notifier.openUnitChest(1, bonusXp: 30); // idempotent check
      expect(notifier.isChestOpened(1), isTrue);
      expect(container.read(progressionProvider).totalXp, xpBeforeChest + 30);
    });

    testWidgets('SnakeLessonNode renders START badge, segmented ring, and triggers locked callback',
        (tester) async {
      final activeLesson = LearningCurriculum.flatLessons[0];
      final lockedLesson = LearningCurriculum.flatLessons[1];
      var lockedTapped = false;
      var activeTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SnakeLessonNode(
                    lesson: activeLesson,
                    state: LessonNodeState.active,
                    completedRounds: 0,
                    accentColor: const Color(0xFF3A82A8),
                    isSelected: false,
                    onTap: () => activeTapped = true,
                    onLockedTap: () {},
                  ),
                  const SizedBox(width: 24),
                  SnakeLessonNode(
                    lesson: lockedLesson,
                    state: LessonNodeState.locked,
                    completedRounds: 0,
                    accentColor: const Color(0xFF3A82A8),
                    isSelected: false,
                    onTap: () {},
                    onLockedTap: () => lockedTapped = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('START'), findsOneWidget);

      await tester.tap(find.text('START'));
      await tester.pump(const Duration(milliseconds: 60));
      expect(activeTapped, isTrue);

      await tester.tap(find.byType(SnakeLessonNode).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(lockedTapped, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });

  test('PunctuationAwareTokenizer keeps commas glued on complex B2 verse', () {
    const sample =
        'Ибо так возлюбил Бог мир, что отдал Сына Своего Единородного, дабы всякий верующий в Него, не погиб, но имел жизнь вечную.';
    final tokens = PunctuationAwareTokenizer.tokenize(sample);
    expect(tokens.any((t) => t == 'мир,'), isTrue);
    expect(tokens.any((t) => t == ','), isFalse);
  });
}
