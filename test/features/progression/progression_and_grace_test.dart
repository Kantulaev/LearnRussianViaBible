import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/features/avatar/data/avatar_models.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/learning_path/data/progression_models.dart';
import 'package:bible_game/features/learning_path/providers/progression_provider.dart';
import 'package:bible_game/features/progression/data/biblical_ranks.dart';
import 'package:bible_game/features/progression/grace_flame_controller.dart';
import 'package:bible_game/features/progression/player_progression_service.dart';

void main() {
  group('XP Curve, 20 Levels & 10 Biblical Ranks', () {
    test('matches xpRequiredForLevel(level) = 80*level + 25*level*(level-1) across Lvl 1..20',
        () {
      for (var level = 1; level <= 20; level++) {
        final expected = 80 * level + 25 * level * (level - 1);
        expect(PlayerProgressionService.xpRequiredForLevel(level), expected);
        expect(UserProgressionState.xpRequiredForLevel(level), expected);

        // Reaching exact threshold unlocks `level + 1`
        expect(PlayerProgressionService.levelForXp(expected - 1), level);
        expect(PlayerProgressionService.levelForXp(expected), level + 1);
      }
    });

    test('unlocks all 10 Biblical Ranks smoothly from Level 1 to 20+', () {
      expect(BiblicalRanks.tiers.length, 10);
      expect(BiblicalRanks.forLevel(1).title, 'Seeker of Light');
      expect(BiblicalRanks.forLevel(3).title, 'Young Shepherd');
      expect(BiblicalRanks.forLevel(5).title, 'Keeper of the Scroll');
      expect(BiblicalRanks.forLevel(7).title, 'Peacemaker');
      expect(BiblicalRanks.forLevel(9).title, 'Psalmist');
      expect(BiblicalRanks.forLevel(11).title, 'Traveler of Galilee');
      expect(BiblicalRanks.forLevel(13).title, 'Sower of the Word');
      expect(BiblicalRanks.forLevel(15).title, 'Voice of Wisdom');
      expect(BiblicalRanks.forLevel(17).title, 'Bearer of Grace');
      expect(BiblicalRanks.forLevel(19).title, 'Master of the Word');
      expect(BiblicalRanks.forLevel(25).title, 'Master of the Word');
    });
  });

  group('GraceFlameController (Zero-Lockout Gentle Focus)', () {
    test('dims cleanly through 4 warmth states, NEVER locks out even after 10 mistakes, and rekindles on Gentle Review',
        () {
      final ctrl = GraceFlameController();
      expect(ctrl.flameState, GraceFlameState.radiant);
      expect(ctrl.canContinue, isTrue);
      expect(ctrl.state.radiantFinishBonusXp, 10);

      ctrl.recordMistake();
      expect(ctrl.flameState, GraceFlameState.steady);
      expect(ctrl.canContinue, isTrue);

      ctrl.recordMistake();
      expect(ctrl.flameState, GraceFlameState.gentle);

      // 8 more mistakes (10 total) — stays at warm ember and NEVER blocks
      for (var i = 0; i < 8; i++) {
        ctrl.recordMistake();
        expect(ctrl.flameState, GraceFlameState.ember);
        expect(ctrl.canContinue, isTrue);
      }
      expect(ctrl.mistakeCount, 10);
      expect(ctrl.state.radiantFinishBonusXp, 0);

      // Gentle Review recovery rekindles brighter and awards +5 Persistence XP
      final bonus1 = ctrl.recordGentleRecovery();
      expect(bonus1, 5);
      expect(ctrl.flameState, GraceFlameState.gentle);
      expect(ctrl.persistenceBonusXpEarned, 5);

      ctrl.recordGentleRecovery();
      expect(ctrl.flameState, GraceFlameState.steady);

      ctrl.recordGentleRecovery();
      expect(ctrl.flameState, GraceFlameState.radiant);
      expect(ctrl.recoveredCount, 3);
      expect(ctrl.persistenceBonusXpEarned, 15);
    });
  });

  group('Sabbath Grace Shields & Unit Chest Unlocks', () {
    test('new players start with 2 Grace Shields which preserve missed streak days without lockout',
        () async {
      final db = await AppDatabase.open(
        factoryOverride: newDatabaseFactoryMemory(),
        dbName: 'prog_grace_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      final notifier = container.read(progressionProvider.notifier);
      expect(container.read(progressionProvider).graceShields, 2);

      final day1 = DateTime(2026, 11, 20, 10);
      final day2 = DateTime(2026, 11, 21, 10);
      final day4SkippedOne = DateTime(2026, 11, 23, 10);

      await notifier.completeLesson(
        lessonId: 'u01_n01',
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'JHN_11_35'},
        now: day1,
      );
      await notifier.completeLesson(
        lessonId: 'u01_n01',
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'1TH_5_16'},
        now: day2,
      );
      expect(container.read(progressionProvider).currentStreak, 2);

      // Skip day 3 cleanly — Sabbath Grace Shield protects streak automatically
      await notifier.completeLesson(
        lessonId: 'u01_n01',
        baseXp: 15,
        accuracy: 1.0,
        practicedVerseIds: {'1TH_5_17'},
        totalRounds: 3,
        now: day4SkippedOne,
      );
      final afterSkip = container.read(progressionProvider);
      expect(afterSkip.currentStreak, 3);
      expect(afterSkip.graceShields, 1);

      // Opening Unit 1 Chest grants +40 XP, +1 Shield, and guaranteed Avatar cosmetic
      final chest = await notifier.openUnitChest(1);
      expect(chest.xpAwarded, greaterThanOrEqualTo(40));
      expect(chest.unlockedCosmeticLabel, isNotNull);
      expect(container.read(progressionProvider).unlockedCosmetics, isNotEmpty);
    });
  });

  group('UserAvatarConfig Serialization, Starter Heroes & Unlock Rules', () {
    test('round-trips JSON cleanly, provides valid Level 1 defaults, and enforces unlock gates',
        () {
      const starter = UserAvatarConfig();
      const emptyProg = UserProgressionState();

      expect(BiblicalHeroId.values.length, 8);
      expect(AvatarTunicDye.values.length, 6);
      expect(AvatarProp.values.length, 8);
      expect(AvatarFrame.values.length, 6);

      // Starter heroes unlocked at Level 1
      expect(UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.lamb, emptyProg), isTrue);
      expect(UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.shepherd, emptyProg), isTrue);
      expect(UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.david, emptyProg), isFalse);
      expect(UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.peter, emptyProg), isFalse);

      // Achievement & level gates
      final achProg = emptyProg.copyWith(
        totalXp: PlayerProgressionService.xpRequiredForLevel(6),
        unlockedAchievementIds: {'master_of_circle', 'davids_melody'},
      );
      expect(achProg.level, 7);
      expect(UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.david, achProg), isTrue);
      expect(
        UserAvatarConfig.isTunicUnlocked(AvatarTunicDye.royalPurple, achProg),
        isTrue,
      );
      expect(
        UserAvatarConfig.isPropUnlocked(AvatarProp.goldenHarp, achProg),
        isTrue,
      );
      expect(
        UserAvatarConfig.isHeroUnlocked(BiblicalHeroId.peter, achProg),
        isFalse,
      );

      final custom = starter.copyWith(
        hero: BiblicalHeroId.esther,
        tunic: AvatarTunicDye.royalPurple,
        prop: AvatarProp.goldenHarp,
        frame: AvatarFrame.starryBethlehemNight,
        selectedRankId: 'psalmist',
        playerName: 'Miriam',
      );
      final decoded = UserAvatarConfig.fromJson(custom.toJson());
      expect(decoded, custom);

      // Inspire produces a valid unlocked configuration
      final inspired = starter.inspireRandom(achProg, random: Random(7));
      expect(UserAvatarConfig.isHeroUnlocked(inspired.hero, achProg), isTrue);
      expect(UserAvatarConfig.isTunicUnlocked(inspired.tunic, achProg), isTrue);
      expect(UserAvatarConfig.isPropUnlocked(inspired.prop, achProg), isTrue);
      expect(UserAvatarConfig.isFrameUnlocked(inspired.frame, achProg), isTrue);
    });
  });
}
