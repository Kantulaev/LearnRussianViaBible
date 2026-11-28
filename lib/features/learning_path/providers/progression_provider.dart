import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../avatar/data/avatar_models.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../brain_games/data/brain_game_models.dart';
import '../../brain_games/data/brain_stats_repository.dart';
import '../../progression/data/achievements_repository.dart';
import '../../progression/player_progression_service.dart';
import '../../social/providers/social_providers.dart';
import '../data/curriculum.dart';
import '../data/progression_models.dart';

/// Optional synchronous initial progression state loaded in `main.dart`.
final initialProgressionProvider = Provider<UserProgressionState>((ref) {
  return const UserProgressionState();
});

/// Manages persisted player XP, 20+ levels, 10 Biblical ranks, Sabbath Grace
/// Shields, multi-round node mastery, 12 Hall of Grace achievements, and cloud
/// sync — with **zero** punishing heart/life lockouts.
class ProgressionNotifier extends Notifier<UserProgressionState> {
  static const String storageKey = 'progression_v1';
  String? _lastSyncedUid;

  @override
  UserProgressionState build() {
    ref.listen<AsyncValue<AuthUser?>>(authStateProvider, (prev, next) {
      final user = next.asData?.value;
      if (user != null && user.uid != _lastSyncedUid) {
        _lastSyncedUid = user.uid;
        Future.microtask(() => syncWithCloud(user: user));
      } else if (user == null) {
        _lastSyncedUid = null;
        try {
          ref.read(cloudSyncServiceProvider).clearSessionCache();
        } catch (_) {}
      }
    });

    final initialUser = ref.read(authStateProvider).asData?.value;
    if (initialUser != null && initialUser.uid != _lastSyncedUid) {
      _lastSyncedUid = initialUser.uid;
      Future.microtask(() => syncWithCloud(user: initialUser));
    }

    return ref.read(initialProgressionProvider);
  }

  AppDatabase? get _dbOrNull {
    try {
      return ref.read(appDatabaseProvider);
    } catch (_) {
      return null;
    }
  }

  AuthUser? get _currentUser {
    try {
      return ref.read(authStateProvider).asData?.value;
    } catch (_) {
      return null;
    }
  }

  BrainStatsState get _brainStatsOrEmpty {
    try {
      return ref.read(brainStatsProvider);
    } catch (_) {
      return const BrainStatsState();
    }
  }

  Future<void> _persist({bool flushCloud = false}) async {
    final db = _dbOrNull;
    if (db != null) {
      await db.saveProgressJson(storageKey, state.toJson());
    }
    final user = _currentUser;
    if (user == null) return;
    try {
      final sync = ref.read(cloudSyncServiceProvider);
      if (flushCloud) {
        await sync.flushSyncNow(user: user, state: state);
      } else {
        sync.scheduleSync(user: user, state: state);
      }
    } catch (_) {
      // Offline-safe: Sembast retains local state and syncs on next login/flush.
    }
  }

  Future<void> syncWithCloud({AuthUser? user}) async {
    final targetUser = user ?? _currentUser;
    if (targetUser == null) return;
    try {
      final merged = await ref.read(cloudSyncServiceProvider).loadAndMergeProgress(
            user: targetUser,
            localState: state,
          );
      state = merged;
      final db = _dbOrNull;
      if (db != null) {
        await db.saveProgressJson(storageKey, state.toJson());
      }
    } catch (_) {
      // Gracefully keep local state when offline.
    }
  }

  ({int nextStreak, int nextLongest, int nextShields}) _computeStreakUpdate(
    UserProgressionState current,
    DateTime currentTime,
  ) {
    final todayKey = UserProgressionState.formatDateKey(currentTime);
    var nextStreak = current.currentStreak;
    var nextShields = current.graceShields;
    final alreadyActiveToday = current.lastActiveDateIso == todayKey;

    if (alreadyActiveToday) {
      nextStreak = current.currentStreak == 0 ? 1 : current.currentStreak;
    } else if (current.lastActiveDateIso != null) {
      final lastDay = DateTime.tryParse(current.lastActiveDateIso!);
      final todayMidnight =
          DateTime(currentTime.year, currentTime.month, currentTime.day);
      final diffDays = lastDay != null
          ? todayMidnight
              .difference(DateTime(lastDay.year, lastDay.month, lastDay.day))
              .inDays
          : 99;
      if (diffDays == 1) {
        nextStreak = current.currentStreak + 1;
      } else if (diffDays >= 2 && current.currentStreak > 0 && nextShields > 0) {
        // Sabbath Grace Shield automatically preserves the player's streak!
        nextShields -= 1;
        nextStreak = current.currentStreak + 1;
      } else {
        nextStreak = 1;
      }

      // Earn +1 Grace Shield every 7-day milestone (without spamming same day).
      if (nextStreak > 0 && nextStreak % 7 == 0) {
        nextShields =
            (nextShields + 1).clamp(0, UserProgressionState.maxGraceShields);
      }
    } else {
      nextStreak = 1;
    }

    final nextLongest =
        nextStreak > current.longestStreak ? nextStreak : current.longestStreak;
    return (
      nextStreak: nextStreak,
      nextLongest: nextLongest,
      nextShields: nextShields,
    );
  }

  /// Evaluates Hall of Grace achievements, grants XP + cosmetic rewards, and
  /// emits a celebratory [CeremonyEvent] if leveling up or unlocking items.
  int _evaluateMilestonesAndEmit({
    required int previousLevel,
    required int xpAlreadyAdded,
    List<String> extraUnlockedCosmetics = const [],
    DateTime? now,
    bool emitCeremony = true,
  }) {
    final todayKey = UserProgressionState.formatDateKey(now ?? DateTime.now());
    final brain = _brainStatsOrEmpty;
    final newAchievements =
        AchievementsRepository.findNewlyUnlocked(state, brain);

    var achXp = 0;
    var bonusShields = 0;
    final newAchIds = <String>{...state.unlockedAchievementIds};
    final newCosmetics = <String>{
      ...state.unlockedCosmetics,
      ...extraUnlockedCosmetics,
    };

    for (final a in newAchievements) {
      achXp += a.xpReward;
      bonusShields += a.bonusGraceShields;
      newAchIds.add(a.id);
      if (a.rewardCosmeticId != null) {
        newCosmetics.add(a.rewardCosmeticId!);
      }
    }

    if (achXp > 0 ||
        bonusShields > 0 ||
        newAchievements.isNotEmpty ||
        extraUnlockedCosmetics.isNotEmpty) {
      final nextDaily = Map<String, int>.from(state.dailyXpByDate);
      if (achXp > 0) {
        nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + achXp;
      }
      state = state.copyWith(
        totalXp: state.totalXp + achXp,
        dailyXpByDate: nextDaily,
        graceShields: (state.graceShields + bonusShields)
            .clamp(0, UserProgressionState.maxGraceShields),
        unlockedAchievementIds: newAchIds,
        unlockedCosmetics: newCosmetics,
      );

      // Re-check in case achievement XP pushed player to Level 10 ("Beacon of Hope").
      final cascaded = AchievementsRepository.findNewlyUnlocked(state, brain);
      if (cascaded.isNotEmpty) {
        var extraXp = 0;
        final cIds = <String>{...state.unlockedAchievementIds};
        final cCos = <String>{...state.unlockedCosmetics};
        for (final a in cascaded) {
          extraXp += a.xpReward;
          cIds.add(a.id);
          if (a.rewardCosmeticId != null) cCos.add(a.rewardCosmeticId!);
        }
        final d2 = Map<String, int>.from(state.dailyXpByDate);
        if (extraXp > 0) d2[todayKey] = (d2[todayKey] ?? 0) + extraXp;
        achXp += extraXp;
        newAchievements.addAll(cascaded);
        state = state.copyWith(
          totalXp: state.totalXp + extraXp,
          dailyXpByDate: d2,
          unlockedAchievementIds: cIds,
          unlockedCosmetics: cCos,
        );
      }
    }

    final newLevel = state.level;
    final levelCosmetics = PlayerProgressionService.levelUpUnlockedCosmetics(
      previousLevel: previousLevel,
      newLevel: newLevel,
    );
    final combinedCosmetics = <String>{
      ...extraUnlockedCosmetics,
      ...levelCosmetics,
      for (final a in newAchievements) ?a.rewardCosmeticId,
    }.toList(growable: false);

    if (emitCeremony &&
        (newLevel > previousLevel ||
            combinedCosmetics.isNotEmpty ||
            newAchievements.isNotEmpty)) {
      try {
        ref.read(ceremonyEventProvider.notifier).emit(
              CeremonyEvent(
                previousLevel: previousLevel,
                newLevel: newLevel,
                xpAwarded: xpAlreadyAdded + achXp,
                newlyUnlockedCosmeticIds: combinedCosmetics,
                newlyUnlockedAchievements: newAchievements,
              ),
            );
      } catch (_) {}
    }

    return achXp;
  }

  Future<void> recordMistake(
    ParallelVersePair pair, {
    required String bridgeTranslationId,
    required String targetTranslationId,
    DateTime? now,
  }) async {
    final existing = state.mistakeBank[pair.verseId];
    final ts = (now ?? DateTime.now()).toUtc().toIso8601String();
    final updatedEntry = existing != null
        ? existing.copyWith(
            bridgeText: pair.bridgeText,
            targetText: pair.targetText,
            missedCount: existing.missedCount + 1,
            lastMissedAtIso: ts,
          )
        : SavedMistake(
            verseId: pair.verseId,
            bookId: pair.bookId,
            chapterNumber: pair.chapterNumber,
            verseNumber: pair.verseNumber,
            bridgeText: pair.bridgeText,
            targetText: pair.targetText,
            bridgeTranslationId: bridgeTranslationId,
            targetTranslationId: targetTranslationId,
            missedCount: 1,
            lastMissedAtIso: ts,
          );

    state = state.copyWith(
      mistakeBank: {
        ...state.mistakeBank,
        pair.verseId: updatedEntry,
      },
    );
    await _persist();
  }

  /// Resolves a missed verse in Gentle Review or Mistake Bank and awards
  /// `+5 Persistence XP`.
  Future<void> resolveMistake(
    String verseId, {
    int persistenceXp = ProgressionXpRewards.persistenceRecoveryBonus,
  }) async {
    final prevLevel = state.level;
    final nextBank = Map<String, SavedMistake>.from(state.mistakeBank)
      ..remove(verseId);
    final todayKey = UserProgressionState.formatDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    if (persistenceXp > 0) {
      nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + persistenceXp;
    }

    state = state.copyWith(
      totalXp: state.totalXp + persistenceXp,
      dailyXpByDate: nextDaily,
      mistakeBank: nextBank,
      mistakesClearedCount: state.mistakesClearedCount + 1,
    );
    _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: persistenceXp,
    );
    await _persist();
  }

  /// Records fixing an exercise during the end-of-lesson Gentle Review step.
  Future<void> recordGentleRecovery({
    int persistenceXp = ProgressionXpRewards.persistenceRecoveryBonus,
  }) async {
    final prevLevel = state.level;
    final todayKey = UserProgressionState.formatDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    if (persistenceXp > 0) {
      nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + persistenceXp;
    }
    state = state.copyWith(
      totalXp: state.totalXp + persistenceXp,
      dailyXpByDate: nextDaily,
      mistakesClearedCount: state.mistakesClearedCount + 1,
    );
    _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: persistenceXp,
    );
    await _persist();
  }

  Future<({int previousLevel, int newLevel, int xpAwarded})> completeLesson({
    String? lessonId,
    required int baseXp,
    required double accuracy,
    required Set<String> practicedVerseIds,
    bool isMistakeReview = false,
    bool? radiantFinishOverride,
    int persistenceXpEarned = 0,
    int totalRounds = 1,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    final todayKey = UserProgressionState.formatDateKey(currentTime);
    final prevLevel = state.level;

    // Radiant Finish (+10 XP for zero mistakes) or Persistence Bonus passed in
    final isRadiant =
        radiantFinishOverride ?? (!isMistakeReview && accuracy >= 0.99);
    final radiantBonus =
        isRadiant ? ProgressionXpRewards.radiantFinishBonus : 0;

    final nextCompleted =
        Map<String, LessonProgressRecord>.from(state.completedLessons);
    var masteryBonus = 0;

    if (lessonId != null && lessonId.isNotEmpty) {
      final stars = accuracy >= 0.95 ? 3 : (accuracy >= 0.75 ? 2 : 1);
      final prev = nextCompleted[lessonId];
      final effectiveTotal = totalRounds.clamp(1, 5);
      final nextRounds =
          ((prev?.completedRounds ?? 0) + 1).clamp(1, effectiveTotal);
      final newlyMastered = effectiveTotal >= 3 &&
          nextRounds >= effectiveTotal &&
          (prev?.completedRounds ?? 0) < effectiveTotal;
      if (newlyMastered) {
        masteryBonus = ProgressionXpRewards.nodeMasteredBonus;
      }

      final isMastered = nextRounds >= effectiveTotal;
      final alreadyThreeStars = prev != null && prev.stars == 3;
      final isLegendary = (prev?.isLegendary ?? false) ||
          (isMastered && alreadyThreeStars && accuracy >= 0.99);

      nextCompleted[lessonId] = LessonProgressRecord(
        lessonId: lessonId,
        stars: prev != null ? (stars > prev.stars ? stars : prev.stars) : stars,
        isLegendary: isLegendary,
        bestAccuracy: prev != null
            ? (accuracy > prev.bestAccuracy ? accuracy : prev.bestAccuracy)
            : accuracy,
        completedCount: (prev?.completedCount ?? 0) + 1,
        completedRounds: nextRounds,
        totalRounds: effectiveTotal,
      );
    }

    final sessionXp = baseXp + radiantBonus + masteryBonus + persistenceXpEarned;
    final streak = _computeStreakUpdate(state, currentTime);

    final nextDailyXp = Map<String, int>.from(state.dailyXpByDate);
    nextDailyXp[todayKey] = (nextDailyXp[todayKey] ?? 0) + sessionXp;

    state = state.copyWith(
      totalXp: state.totalXp + sessionXp,
      currentStreak: streak.nextStreak,
      longestStreak: streak.nextLongest,
      lastActiveDateIso: todayKey,
      graceShields: streak.nextShields,
      versesPracticed: {...state.versesPracticed, ...practicedVerseIds},
      dailyXpByDate: nextDailyXp,
      completedLessons: nextCompleted,
    );

    final achXp = _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: sessionXp,
      now: currentTime,
    );

    await _persist(flushCloud: true);
    return (
      previousLevel: prevLevel,
      newLevel: state.level,
      xpAwarded: sessionXp + achXp,
    );
  }

  Future<void> recordMiniGameXp({
    required int xpAwarded,
    DateTime? now,
  }) async {
    if (xpAwarded <= 0) return;
    final currentTime = now ?? DateTime.now();
    final todayKey = UserProgressionState.formatDateKey(currentTime);
    final prevLevel = state.level;
    final streak = _computeStreakUpdate(state, currentTime);

    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + xpAwarded;

    state = state.copyWith(
      totalXp: state.totalXp + xpAwarded,
      currentStreak: streak.nextStreak,
      longestStreak: streak.nextLongest,
      lastActiveDateIso: todayKey,
      graceShields: streak.nextShields,
      dailyXpByDate: nextDaily,
    );

    _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: xpAwarded,
      now: currentTime,
    );
    await _persist(flushCloud: true);
  }

  Future<void> addBonusXp(int amount) async {
    if (amount <= 0) return;
    final prevLevel = state.level;
    final todayKey = UserProgressionState.formatDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + amount;
    state = state.copyWith(
      totalXp: state.totalXp + amount,
      dailyXpByDate: nextDaily,
    );
    _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: amount,
    );
    await _persist();
  }

  /// Tracks spoken Russian verses/words toward "David's Melody" (50 listens).
  Future<void> recordTtsListened() async {
    final prevLevel = state.level;
    final nextCount = state.ttsListenCount + 1;
    state = state.copyWith(ttsListenCount: nextCount);
    final achXp = _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: 0,
    );
    if (nextCount % 5 == 0 || achXp > 0) {
      await _persist();
    }
  }

  /// Tracks chapters opened in Parallel Reader toward "Scripture Explorer".
  Future<void> recordChapterRead(String bookId, int chapterNumber) async {
    final key = '${bookId.toUpperCase()}_$chapterNumber';
    if (state.chaptersRead.contains(key)) return;
    final prevLevel = state.level;
    state = state.copyWith(chaptersRead: {...state.chaptersRead, key});
    _evaluateMilestonesAndEmit(previousLevel: prevLevel, xpAlreadyAdded: 0);
    await _persist();
  }

  /// Tracks Russian word root families opened toward "Word Root Scholar".
  Future<void> recordRootExplored(String rootId) async {
    if (rootId.isEmpty || state.rootsExplored.contains(rootId)) return;
    final prevLevel = state.level;
    state = state.copyWith(rootsExplored: {...state.rootsExplored, rootId});
    _evaluateMilestonesAndEmit(previousLevel: prevLevel, xpAlreadyAdded: 0);
    await _persist();
  }

  /// Tracks Memorizer / Vanishing Echo practice toward "Memory Keeper".
  Future<void> recordMemorizerPracticed() async {
    final prevLevel = state.level;
    state = state.copyWith(
      memorizedPracticedCount: state.memorizedPracticedCount + 1,
    );
    _evaluateMilestonesAndEmit(previousLevel: prevLevel, xpAlreadyAdded: 0);
    await _persist();
  }

  /// Pure transition helper returning completed rounds for [lesson].
  static int completedRoundsFor(
    UserProgressionState prog,
    CurriculumLesson lesson,
  ) {
    final rec = prog.completedLessons[lesson.id];
    if (rec == null) return 0;
    return rec.completedRounds.clamp(0, lesson.totalRounds);
  }

  /// Determines node state along the sequential multi-round Snake curriculum.
  /// Unlocks node `N+1` ONLY once node `N` has filled all `totalRounds`.
  LessonNodeState stateForLesson(CurriculumLesson lesson) {
    final record = state.completedLessons[lesson.id];
    if (record != null && record.completedRounds >= lesson.totalRounds) {
      return record.isLegendary
          ? LessonNodeState.legendary
          : LessonNodeState.completed;
    }

    final flat = LearningCurriculum.flatLessons;
    final idx = flat.indexWhere((l) => l.id == lesson.id);
    if (idx <= 0) return LessonNodeState.active;

    final prevLesson = flat[idx - 1];
    final prevRecord = state.completedLessons[prevLesson.id];
    if (prevRecord != null &&
        prevRecord.completedRounds >= prevLesson.totalRounds) {
      return LessonNodeState.active;
    }
    return LessonNodeState.locked;
  }

  bool isUnitMastered(CurriculumUnit unit) => unit.lessons.every(
        (l) => completedRoundsFor(state, l) >= l.totalRounds,
      );

  bool isChestOpened(int unitNumber) =>
      state.openedChests.contains('u$unitNumber');

  /// Opens the Unit Mastery Treasure Chest: awards `+40 XP` (default),
  /// `+1 Sabbath Grace Shield`, and guarantees an unlocked Biblical Avatar cosmetic!
  Future<({int xpAwarded, String? unlockedCosmeticLabel})> openUnitChest(
    int unitNumber, {
    int bonusXp = ProgressionXpRewards.unitTreasureChest,
  }) async {
    final key = 'u$unitNumber';
    if (state.openedChests.contains(key)) {
      return (xpAwarded: 0, unlockedCosmeticLabel: null);
    }
    final prevLevel = state.level;
    final todayKey = UserProgressionState.formatDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + bonusXp;

    final cosmeticReward = UserAvatarConfig.nextLockedCosmeticReward(state);
    final extraCosmetics =
        cosmeticReward != null ? [cosmeticReward.id] : const <String>[];

    state = state.copyWith(
      totalXp: state.totalXp + bonusXp,
      dailyXpByDate: nextDaily,
      graceShields: (state.graceShields + 1)
          .clamp(0, UserProgressionState.maxGraceShields),
      openedChests: {...state.openedChests, key},
      unlockedCosmetics: {...state.unlockedCosmetics, ...extraCosmetics},
    );

    final achXp = _evaluateMilestonesAndEmit(
      previousLevel: prevLevel,
      xpAlreadyAdded: bonusXp,
      extraUnlockedCosmetics: extraCosmetics,
    );

    await _persist(flushCloud: true);
    return (
      xpAwarded: bonusXp + achXp,
      unlockedCosmeticLabel: cosmeticReward?.label,
    );
  }
}

final progressionProvider =
    NotifierProvider<ProgressionNotifier, UserProgressionState>(
  ProgressionNotifier.new,
);
