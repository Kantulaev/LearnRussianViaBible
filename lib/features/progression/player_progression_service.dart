import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../avatar/data/avatar_models.dart';
import '../learning_path/data/progression_models.dart';
import '../learning_path/providers/progression_provider.dart';
import 'data/achievements_repository.dart';
import 'data/biblical_ranks.dart';

/// Standard generous XP rewards across the whole learning ecosystem.
abstract final class ProgressionXpRewards {
  static const int snakeRoundCompleted = 15;
  static const int nodeMasteredBonus = 25;
  static const int radiantFinishBonus = 10;
  static const int persistenceRecoveryBonus = 5;
  static const int dailyBrainMixBonus = 25;
  static const int miniGameCompleted = 10;
  static const int miniGameNewHighScore = 15;
  static const int dailyVerseMicroDrill = 10;
  static const int unitTreasureChest = 40;
}

/// Emitted whenever XP gains cross a Level threshold or unlock notable relics
/// / Biblical cosmetics, triggering the celebratory `LevelUpCeremonyOverlay`.
@immutable
class CeremonyEvent {
  const CeremonyEvent({
    required this.previousLevel,
    required this.newLevel,
    required this.xpAwarded,
    this.newlyUnlockedCosmeticIds = const [],
    this.newlyUnlockedAchievements = const [],
  });

  final int previousLevel;
  final int newLevel;
  final int xpAwarded;
  final List<String> newlyUnlockedCosmeticIds;
  final List<AchievementRelicDefinition> newlyUnlockedAchievements;

  bool get isLevelUp => newLevel > previousLevel;

  BiblicalRankTier get newRank => BiblicalRanks.forLevel(newLevel);
}

class CeremonyQueueNotifier extends Notifier<CeremonyEvent?> {
  @override
  CeremonyEvent? build() => null;

  void emit(CeremonyEvent event) {
    // Show ceremony when player levels up OR unlocks a collectible hero/relic.
    if (event.isLevelUp ||
        event.newlyUnlockedCosmeticIds.isNotEmpty ||
        event.newlyUnlockedAchievements.isNotEmpty) {
      state = event;
    }
  }

  void dismiss() => state = null;
}

final ceremonyEventProvider =
    NotifierProvider<CeremonyQueueNotifier, CeremonyEvent?>(
  CeremonyQueueNotifier.new,
);

/// Pure progression calculation helpers + unified alias to [progressionProvider].
abstract final class PlayerProgressionService {
  static int xpRequiredForLevel(int level) =>
      UserProgressionState.xpRequiredForLevel(level);

  static int levelForXp(int totalXp) =>
      UserProgressionState.levelForXp(totalXp);

  static BiblicalRankTier rankForLevel(int level) =>
      BiblicalRanks.forLevel(level);

  /// Finds hero / cosmetic IDs that unlocked purely from advancing from
  /// [previousLevel] to [newLevel].
  static List<String> levelUpUnlockedCosmetics({
    required int previousLevel,
    required int newLevel,
  }) {
    if (newLevel <= previousLevel) return const [];
    final unlocked = <String>[];
    for (final h in BiblicalHeroId.values) {
      if (h.minLevel > previousLevel && h.minLevel <= newLevel) {
        unlocked.add('hero_${h.id}');
      }
    }
    for (final f in AvatarFrame.values) {
      if (f.minLevel > previousLevel && f.minLevel <= newLevel) {
        unlocked.add(f.id);
      }
    }
    for (final p in AvatarProp.values) {
      if (p.minLevel > previousLevel && p.minLevel <= newLevel) {
        unlocked.add(p.id);
      }
    }
    for (final t in AvatarTunicDye.values) {
      if (t.minLevel > previousLevel && t.minLevel <= newLevel) {
        unlocked.add(t.id);
      }
    }
    return unlocked;
  }
}

/// Canonical Riverpod alias requested across Phases 1–4.
final playerProgressionProvider = progressionProvider;
