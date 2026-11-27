import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/learning_path/data/curriculum.dart';
import 'package:bible_game/features/learning_path/data/progression_models.dart';
import 'package:bible_game/features/learning_path/providers/progression_provider.dart';

void main() {
  group('XP & Level Curve', () {
    test('computes progressive level thresholds accurately', () {
      expect(UserProgressionState.levelForXp(0), 1);
      expect(UserProgressionState.levelForXp(79), 1);
      expect(UserProgressionState.levelForXp(80), 2);
      expect(UserProgressionState.levelForXp(199), 2);
      expect(UserProgressionState.levelForXp(200), 3);
      expect(UserProgressionState.levelForXp(360), 4);

      const s = UserProgressionState(totalXp: 140);
      expect(s.level, 2);
      expect(s.xpIntoCurrentLevel, 60);
      expect(s.currentLevelXpSpan, 120);
      expect(s.levelProgress, closeTo(0.5, 0.001));
    });
  });

  group('ProgressionNotifier: Streaks, Hearts & Mistake Bank', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = await AppDatabase.open(
        factoryOverride: newDatabaseFactoryMemory(),
        dbName: 'prog_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('completing lessons updates XP, level, consecutive streak, and unlocks next node',
        () async {
      final notifier = container.read(progressionProvider.notifier);
      final day1 = DateTime(2026, 11, 25, 10, 0);
      final day2 = DateTime(2026, 11, 26, 11, 0);

      final firstLesson = LearningCurriculum.flatLessons[0];
      final secondLesson = LearningCurriculum.flatLessons[1];

      expect(notifier.stateForLesson(firstLesson), LessonNodeState.active);
      expect(notifier.stateForLesson(secondLesson), LessonNodeState.locked);

      final r1 = await notifier.completeLesson(
        lessonId: firstLesson.id,
        baseXp: 80,
        accuracy: 1.0,
        practicedVerseIds: {'GEN_01_01', 'GEN_01_02'},
        now: day1,
      );
      expect(r1.previousLevel, 1);
      expect(r1.newLevel, 2);
      expect(r1.xpAwarded, 90); // 80 base + 10 accuracy bonus
      expect(container.read(progressionProvider).currentStreak, 1);
      expect(notifier.stateForLesson(firstLesson), LessonNodeState.completed);
      expect(notifier.stateForLesson(secondLesson), LessonNodeState.active);

      await notifier.completeLesson(
        lessonId: secondLesson.id,
        baseXp: 30,
        accuracy: 0.85,
        practicedVerseIds: {'GEN_01_06'},
        now: day2,
      );

      final state = container.read(progressionProvider);
      expect(state.currentStreak, 2);
      expect(state.longestStreak, 2);
      expect(state.totalXp, 125); // 90 + 30 + 5
      expect(state.versesPracticed.length, 3);
    });

    test('hearts decrement, regenerate over time, and restore on mistake review',
        () async {
      final notifier = container.read(progressionProvider.notifier);
      final t0 = DateTime.utc(2026, 11, 27, 10, 0);

      await notifier.loseHeart(now: t0);
      await notifier.loseHeart(now: t0.add(const Duration(minutes: 2)));
      expect(container.read(progressionProvider).hearts, 3);

      // Record and resolve mistake
      const pair = ParallelVersePair(
        verseId: 'GEN_01_01',
        bookId: 'GEN',
        chapterNumber: 1,
        verseNumber: 1,
        bridgeText: 'In the beginning God created the heavens and the earth.',
        targetText: 'В начале сотворил Бог небо и землю.',
      );
      await notifier.recordMistake(
        pair,
        bridgeTranslationId: 'BSB',
        targetTranslationId: 'rus_syn',
        now: t0,
      );
      expect(container.read(progressionProvider).mistakeBank.length, 1);

      await notifier.resolveMistake('GEN_01_01');
      await notifier.completeLesson(
        baseXp: 20,
        accuracy: 1.0,
        practicedVerseIds: {'GEN_01_01'},
        isMistakeReview: true,
        now: t0.add(const Duration(minutes: 5)),
      );
      expect(container.read(progressionProvider).mistakeBank, isEmpty);
      expect(container.read(progressionProvider).hearts, 4);

      // Time-based heart regeneration (+1 heart after 20 minutes)
      await notifier.syncHeartRegeneration(
        now: t0.add(const Duration(minutes: 25)),
      );
      expect(container.read(progressionProvider).hearts, 5);
    });
  });
}
