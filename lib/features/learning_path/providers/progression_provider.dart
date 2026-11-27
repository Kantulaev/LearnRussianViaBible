import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../social/providers/social_providers.dart';
import '../data/curriculum.dart';
import '../data/progression_models.dart';

/// Optional synchronous initial progression state loaded in `main.dart`.
final initialProgressionProvider = Provider<UserProgressionState>((ref) {
  return const UserProgressionState();
});

/// Manages persisted player XP, levels, daily streaks, hearts, completed lessons,
/// Mistake Bank entries, and debounced Spark-tier Firestore cloud sync.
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

    return _applyHeartRegen(ref.read(initialProgressionProvider));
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
      state = _applyHeartRegen(merged);
      final db = _dbOrNull;
      if (db != null) {
        await db.saveProgressJson(storageKey, state.toJson());
      }
    } catch (_) {
      // Gracefully keep local state when offline.
    }
  }

  /// Synchronizes time-based heart regeneration (1 heart per 20 minutes).
  UserProgressionState _applyHeartRegen(
    UserProgressionState current, {
    DateTime? now,
  }) {
    if (current.hearts >= UserProgressionState.maxHearts ||
        current.lastHeartLostAtIso == null) {
      return current;
    }

    final lostAt = DateTime.tryParse(current.lastHeartLostAtIso!);
    if (lostAt == null) return current;

    final currentTime = (now ?? DateTime.now()).toUtc();
    final elapsed = currentTime.difference(lostAt);
    final regenCount =
        elapsed.inMinutes ~/ UserProgressionState.heartRegenInterval.inMinutes;
    if (regenCount <= 0) return current;

    final restoredHearts =
        (current.hearts + regenCount).clamp(0, UserProgressionState.maxHearts);
    if (restoredHearts >= UserProgressionState.maxHearts) {
      return current.copyWith(
        hearts: UserProgressionState.maxHearts,
        clearLastHeartLostAt: true,
      );
    }

    final remainderBase = lostAt.add(
      Duration(
        minutes:
            regenCount * UserProgressionState.heartRegenInterval.inMinutes,
      ),
    );
    return current.copyWith(
      hearts: restoredHearts,
      lastHeartLostAtIso: remainderBase.toIso8601String(),
    );
  }

  Future<void> syncHeartRegeneration({DateTime? now}) async {
    final next = _applyHeartRegen(state, now: now);
    if (next.hearts != state.hearts) {
      state = next;
      await _persist();
    }
  }

  Future<void> loseHeart({DateTime? now}) async {
    final synced = _applyHeartRegen(state, now: now);
    if (synced.hearts <= 0) return;

    final newHearts = synced.hearts - 1;
    final currentTime = (now ?? DateTime.now()).toUtc();
    state = synced.copyWith(
      hearts: newHearts,
      lastHeartLostAtIso:
          synced.lastHeartLostAtIso ?? currentTime.toIso8601String(),
    );
    await _persist();
  }

  Future<void> restoreHearts(int count) async {
    final next = (state.hearts + count).clamp(0, UserProgressionState.maxHearts);
    state = state.copyWith(
      hearts: next,
      clearLastHeartLostAt: next >= UserProgressionState.maxHearts,
    );
    await _persist();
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

  Future<void> resolveMistake(String verseId) async {
    if (!state.mistakeBank.containsKey(verseId)) return;
    final nextBank = Map<String, SavedMistake>.from(state.mistakeBank)
      ..remove(verseId);
    state = state.copyWith(
      mistakeBank: nextBank,
      mistakesClearedCount: state.mistakesClearedCount + 1,
    );
    await _persist();
  }

  Future<({int previousLevel, int newLevel, int xpAwarded})> completeLesson({
    String? lessonId,
    required int baseXp,
    required double accuracy,
    required Set<String> practicedVerseIds,
    bool isMistakeReview = false,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    final todayKey = UserProgressionState.formatDateKey(currentTime);
    final prevLevel = state.level;

    // Bonus XP for high accuracy
    final bonusXp = accuracy >= 0.99 ? 10 : (accuracy >= 0.8 ? 5 : 0);
    final xpAwarded = baseXp + bonusXp;

    // Streak update
    var nextStreak = state.currentStreak;
    if (state.lastActiveDateIso == todayKey) {
      nextStreak = state.currentStreak == 0 ? 1 : state.currentStreak;
    } else if (state.lastActiveDateIso != null) {
      final lastDay = DateTime.tryParse(state.lastActiveDateIso!);
      final todayMidnight =
          DateTime(currentTime.year, currentTime.month, currentTime.day);
      final diffDays = lastDay != null
          ? todayMidnight
              .difference(DateTime(lastDay.year, lastDay.month, lastDay.day))
              .inDays
          : 99;
      nextStreak = diffDays == 1 ? state.currentStreak + 1 : 1;
    } else {
      nextStreak = 1;
    }

    final nextLongest =
        nextStreak > state.longestStreak ? nextStreak : state.longestStreak;

    final nextDailyXp = Map<String, int>.from(state.dailyXpByDate);
    nextDailyXp[todayKey] = (nextDailyXp[todayKey] ?? 0) + xpAwarded;

    final nextCompleted =
        Map<String, LessonProgressRecord>.from(state.completedLessons);
    if (lessonId != null && lessonId.isNotEmpty) {
      final stars = accuracy >= 0.95 ? 3 : (accuracy >= 0.75 ? 2 : 1);
      final prev = nextCompleted[lessonId];
      final alreadyThreeStars = prev != null && prev.stars == 3;
      final isLegendary =
          (prev?.isLegendary ?? false) || (alreadyThreeStars && accuracy >= 0.99);
      nextCompleted[lessonId] = LessonProgressRecord(
        lessonId: lessonId,
        stars: prev != null ? (stars > prev.stars ? stars : prev.stars) : stars,
        isLegendary: isLegendary,
        bestAccuracy: prev != null
            ? (accuracy > prev.bestAccuracy ? accuracy : prev.bestAccuracy)
            : accuracy,
        completedCount: (prev?.completedCount ?? 0) + 1,
      );
    }

    var nextHearts = state.hearts;
    var clearHeartTimer = false;
    if (isMistakeReview) {
      nextHearts = (nextHearts + 1).clamp(0, UserProgressionState.maxHearts);
      clearHeartTimer = nextHearts >= UserProgressionState.maxHearts;
    }

    state = state.copyWith(
      totalXp: state.totalXp + xpAwarded,
      currentStreak: nextStreak,
      longestStreak: nextLongest,
      lastActiveDateIso: todayKey,
      hearts: nextHearts,
      clearLastHeartLostAt: clearHeartTimer,
      versesPracticed: {...state.versesPracticed, ...practicedVerseIds},
      dailyXpByDate: nextDailyXp,
      completedLessons: nextCompleted,
    );

    await _persist(flushCloud: true);
    return (
      previousLevel: prevLevel,
      newLevel: state.level,
      xpAwarded: xpAwarded,
    );
  }

  Future<void> addBonusXp(int amount) async {
    if (amount <= 0) return;
    final todayKey = UserProgressionState.formatDateKey(DateTime.now());
    final nextDaily = Map<String, int>.from(state.dailyXpByDate);
    nextDaily[todayKey] = (nextDaily[todayKey] ?? 0) + amount;
    state = state.copyWith(
      totalXp: state.totalXp + amount,
      dailyXpByDate: nextDaily,
    );
    await _persist();
  }

  /// Determines node state along the sequential S-curve curriculum.
  LessonNodeState stateForLesson(CurriculumLesson lesson) {
    final record = state.completedLessons[lesson.id];
    if (record != null) {
      return record.isLegendary
          ? LessonNodeState.legendary
          : LessonNodeState.completed;
    }

    final flat = LearningCurriculum.flatLessons;
    final idx = flat.indexWhere((l) => l.id == lesson.id);
    if (idx <= 0) return LessonNodeState.active;

    final prevLesson = flat[idx - 1];
    if (state.completedLessons.containsKey(prevLesson.id)) {
      return LessonNodeState.active;
    }
    return LessonNodeState.locked;
  }
}

final progressionProvider =
    NotifierProvider<ProgressionNotifier, UserProgressionState>(
  ProgressionNotifier.new,
);
