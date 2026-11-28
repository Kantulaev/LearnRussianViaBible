import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../avatar/data/avatar_models.dart';
import '../../brain_games/data/brain_game_models.dart';
import '../../learning_path/data/progression_models.dart';

/// A Biblical Relic badge in the **Hall of Grace** (12 total).
@immutable
class AchievementRelicDefinition {
  const AchievementRelicDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.xpReward,
    required this.rewardLabel,
    this.rewardCosmeticId,
    this.bonusGraceShields = 0,
    required this.currentValue,
    required this.targetValue,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final int xpReward;
  final String rewardLabel;
  final String? rewardCosmeticId;
  final int bonusGraceShields;
  final int Function(UserProgressionState prog, BrainStatsState brain)
      currentValue;
  final int targetValue;

  bool isUnlocked(UserProgressionState prog, BrainStatsState brain) =>
      prog.unlockedAchievementIds.contains(id) ||
      currentValue(prog, brain) >= targetValue;

  double progressFraction(UserProgressionState prog, BrainStatsState brain) {
    if (targetValue <= 0) return 1.0;
    return (currentValue(prog, brain) / targetValue).clamp(0.0, 1.0);
  }
}

/// Evaluates and defines all 12 illustrated **Hall of Grace** Biblical Relics.
abstract final class AchievementsRepository {
  static final List<AchievementRelicDefinition> all = [
    AchievementRelicDefinition(
      id: 'first_light',
      title: 'First Light',
      subtitle: 'Complete your very first lesson round',
      icon: LucideIcons.sun,
      accentColor: const Color(0xFFF59E0B),
      xpReward: 20,
      rewardLabel: 'Morning Sunbeams Aura',
      rewardCosmeticId: AvatarFrame.morningSunbeams.id,
      currentValue: (p, _) => p.completedLessons.isNotEmpty ? 1 : 0,
      targetValue: 1,
    ),
    AchievementRelicDefinition(
      id: 'gentle_persistence',
      title: 'Gentle Persistence',
      subtitle: 'Fix 10 missed steps in Gentle Review',
      icon: LucideIcons.flame,
      accentColor: const Color(0xFFC86D51),
      xpReward: 30,
      rewardLabel: 'Clay Oil Lamp Prop',
      rewardCosmeticId: AvatarProp.clayOilLamp.id,
      currentValue: (p, _) => p.mistakesClearedCount,
      targetValue: 10,
    ),
    AchievementRelicDefinition(
      id: 'davids_melody',
      title: 'David’s Melody',
      subtitle: 'Listen to 50 Russian verses or words via audio',
      icon: LucideIcons.music,
      accentColor: const Color(0xFFD99B26),
      xpReward: 25,
      rewardLabel: 'Golden Harp Prop',
      rewardCosmeticId: AvatarProp.goldenHarp.id,
      currentValue: (p, _) => p.ttsListenCount,
      targetValue: 50,
    ),
    AchievementRelicDefinition(
      id: 'olive_peace',
      title: 'Olive Peace',
      subtitle: 'Reach a 3-day learning streak',
      icon: LucideIcons.leaf,
      accentColor: const Color(0xFF2F8F6B),
      xpReward: 25,
      rewardLabel: 'Olive Wreath Frame',
      rewardCosmeticId: AvatarFrame.oliveWreath.id,
      currentValue: (p, _) => p.longestStreak,
      targetValue: 3,
    ),
    AchievementRelicDefinition(
      id: 'faithful_path',
      title: 'Faithful Path',
      subtitle: 'Reach a 7-day learning streak',
      icon: LucideIcons.sparkles,
      accentColor: const Color(0xFF1E40AF),
      xpReward: 40,
      rewardLabel: '+1 Grace Shield & Starry Bethlehem',
      rewardCosmeticId: AvatarFrame.starryBethlehemNight.id,
      bonusGraceShields: 1,
      currentValue: (p, _) => p.longestStreak,
      targetValue: 7,
    ),
    AchievementRelicDefinition(
      id: 'master_of_circle',
      title: 'Master of the Circle',
      subtitle: 'Fill all segmented rings on 5 snake nodes',
      icon: LucideIcons.circleCheckBig,
      accentColor: const Color(0xFF7C5AA6),
      xpReward: 40,
      rewardLabel: 'Royal Purple Tunic',
      rewardCosmeticId: AvatarTunicDye.royalPurple.id,
      currentValue: (p, _) => p.masteredNodesCount,
      targetValue: 5,
    ),
    AchievementRelicDefinition(
      id: 'scripture_explorer',
      title: 'Scripture Explorer',
      subtitle: 'Read 5 chapters in the Parallel Reader',
      icon: LucideIcons.bookOpen,
      accentColor: const Color(0xFF3A82A8),
      xpReward: 30,
      rewardLabel: 'Ancient Scroll Prop',
      rewardCosmeticId: AvatarProp.ancientScroll.id,
      currentValue: (p, _) => p.chaptersRead.length,
      targetValue: 5,
    ),
    AchievementRelicDefinition(
      id: 'sharp_mind',
      title: 'Sharp Mind',
      subtitle: 'Try 5 different Brain Training mini-games',
      icon: LucideIcons.brain,
      accentColor: const Color(0xFF0EA5E9),
      xpReward: 30,
      rewardLabel: 'Galilean Sailboat Prop',
      rewardCosmeticId: AvatarProp.galileanSailboat.id,
      currentValue: (_, b) => b.gamesPlayed.keys.length,
      targetValue: 5,
    ),
    AchievementRelicDefinition(
      id: 'full_arcade',
      title: 'Full Arcade',
      subtitle: 'Play all 10 Brain Training mini-games',
      icon: LucideIcons.gamepad2,
      accentColor: const Color(0xFFD97706),
      xpReward: 50,
      rewardLabel: 'Golden Arch Frame',
      rewardCosmeticId: AvatarFrame.goldenArch.id,
      currentValue: (_, b) => b.gamesPlayed.keys.length,
      targetValue: 10,
    ),
    AchievementRelicDefinition(
      id: 'memory_keeper',
      title: 'Memory Keeper',
      subtitle: 'Practice 10 verses in Memorizer or Vanishing Echo',
      icon: LucideIcons.sprout,
      accentColor: const Color(0xFF10B981),
      xpReward: 35,
      rewardLabel: 'Mustard Sprout Prop',
      rewardCosmeticId: AvatarProp.mustardSprout.id,
      currentValue: (p, _) => p.memorizedPracticedCount,
      targetValue: 10,
    ),
    AchievementRelicDefinition(
      id: 'word_root_scholar',
      title: 'Word Root Scholar',
      subtitle: 'Explore 10 Russian word root families',
      icon: LucideIcons.gitBranch,
      accentColor: const Color(0xFFD99B26),
      xpReward: 35,
      rewardLabel: 'Honey Gold Tunic',
      rewardCosmeticId: AvatarTunicDye.honeyGold.id,
      currentValue: (p, _) => p.rootsExplored.length,
      targetValue: 10,
    ),
    AchievementRelicDefinition(
      id: 'beacon_of_hope',
      title: 'Beacon of Hope',
      subtitle: 'Reach Level 10 (Psalmist rank)',
      icon: LucideIcons.crown,
      accentColor: const Color(0xFFEA580C),
      xpReward: 50,
      rewardLabel: 'Candlelight Halo Frame',
      rewardCosmeticId: AvatarFrame.candlelightHalo.id,
      currentValue: (p, _) => p.level,
      targetValue: 10,
    ),
  ];

  /// Returns all achievement definitions newly satisfied that have not yet been
  /// recorded in `prog.unlockedAchievementIds`.
  static List<AchievementRelicDefinition> findNewlyUnlocked(
    UserProgressionState prog,
    BrainStatsState brain,
  ) {
    return [
      for (final def in all)
        if (!prog.unlockedAchievementIds.contains(def.id) &&
            def.currentValue(prog, brain) >= def.targetValue)
          def,
    ];
  }
}
