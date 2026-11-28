import 'package:flutter/foundation.dart';

import '../../progression/data/biblical_ranks.dart';

/// Lesson completion status for a node along the Learning Path.
enum LessonNodeState {
  locked,
  active,
  completed,
  legendary,
}

/// Persisted mistake entry for Gentle Review & the Mistake Bank.
@immutable
class SavedMistake {
  const SavedMistake({
    required this.verseId,
    required this.bookId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.bridgeText,
    required this.targetText,
    required this.bridgeTranslationId,
    required this.targetTranslationId,
    required this.missedCount,
    required this.lastMissedAtIso,
  });

  final String verseId;
  final String bookId;
  final int chapterNumber;
  final int verseNumber;
  final String bridgeText;
  final String targetText;
  final String bridgeTranslationId;
  final String targetTranslationId;
  final int missedCount;
  final String lastMissedAtIso;

  SavedMistake copyWith({
    String? bridgeText,
    String? targetText,
    int? missedCount,
    String? lastMissedAtIso,
  }) {
    return SavedMistake(
      verseId: verseId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      bridgeText: bridgeText ?? this.bridgeText,
      targetText: targetText ?? this.targetText,
      bridgeTranslationId: bridgeTranslationId,
      targetTranslationId: targetTranslationId,
      missedCount: missedCount ?? this.missedCount,
      lastMissedAtIso: lastMissedAtIso ?? this.lastMissedAtIso,
    );
  }

  factory SavedMistake.fromJson(Map<String, dynamic> json) {
    return SavedMistake(
      verseId: (json['verseId'] ?? '').toString(),
      bookId: (json['bookId'] ?? '').toString(),
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 1,
      bridgeText: (json['bridgeText'] ?? '').toString(),
      targetText: (json['targetText'] ?? '').toString(),
      bridgeTranslationId: (json['bridgeTranslationId'] ?? 'BSB').toString(),
      targetTranslationId: (json['targetTranslationId'] ?? 'rus_syn').toString(),
      missedCount: (json['missedCount'] as num?)?.toInt() ?? 1,
      lastMissedAtIso: (json['lastMissedAtIso'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'verseId': verseId,
        'bookId': bookId,
        'chapterNumber': chapterNumber,
        'verseNumber': verseNumber,
        'bridgeText': bridgeText,
        'targetText': targetText,
        'bridgeTranslationId': bridgeTranslationId,
        'targetTranslationId': targetTranslationId,
        'missedCount': missedCount,
        'lastMissedAtIso': lastMissedAtIso,
      };
}

/// Completion & multi-round mastery record for a specific node ID.
@immutable
class LessonProgressRecord {
  const LessonProgressRecord({
    required this.lessonId,
    required this.stars,
    required this.isLegendary,
    required this.bestAccuracy,
    required this.completedCount,
    this.completedRounds = 0,
    this.totalRounds = 3,
  });

  final String lessonId;
  final int stars;
  final bool isLegendary;
  final double bestAccuracy;
  final int completedCount;
  final int completedRounds;
  final int totalRounds;

  bool get isMastered => completedRounds >= totalRounds;

  factory LessonProgressRecord.fromJson(Map<String, dynamic> json) {
    final completedCnt = (json['completedCount'] as num?)?.toInt() ?? 1;
    final total = (json['totalRounds'] as num?)?.toInt() ?? 3;
    final rounds = (json['completedRounds'] as num?)?.toInt() ??
        (completedCnt > 0 ? total : 0);
    return LessonProgressRecord(
      lessonId: (json['lessonId'] ?? '').toString(),
      stars: (json['stars'] as num?)?.toInt() ?? 1,
      isLegendary: json['isLegendary'] == true,
      bestAccuracy: (json['bestAccuracy'] as num?)?.toDouble() ?? 1.0,
      completedCount: completedCnt,
      completedRounds: rounds,
      totalRounds: total,
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'stars': stars,
        'isLegendary': isLegendary,
        'bestAccuracy': bestAccuracy,
        'completedCount': completedCount,
        'completedRounds': completedRounds,
        'totalRounds': totalRounds,
      };
}

/// Snapshot of the player's entire progression state (20+ levels, 10 Biblical
/// ranks, Sabbath Grace Shields, zero lockout hearts, and telemetry relics).
@immutable
class UserProgressionState {
  const UserProgressionState({
    this.totalXp = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDateIso,
    this.graceShields = defaultGraceShields,
    this.versesPracticed = const <String>{},
    this.dailyXpByDate = const <String, int>{},
    this.completedLessons = const <String, LessonProgressRecord>{},
    this.mistakeBank = const <String, SavedMistake>{},
    this.mistakesClearedCount = 0,
    this.openedChests = const <String>{},
    this.ttsListenCount = 0,
    this.chaptersRead = const <String>{},
    this.rootsExplored = const <String>{},
    this.memorizedPracticedCount = 0,
    this.unlockedAchievementIds = const <String>{},
    this.unlockedCosmetics = const <String>{},
  });

  static const int defaultGraceShields = 2;
  static const int maxGraceShields = 5;

  final int totalXp;
  final int currentStreak;
  final int longestStreak;
  final String? lastActiveDateIso;
  final int graceShields;
  final Set<String> versesPracticed;
  final Map<String, int> dailyXpByDate;
  final Map<String, LessonProgressRecord> completedLessons;
  final Map<String, SavedMistake> mistakeBank;
  final int mistakesClearedCount;
  final Set<String> openedChests;
  final int ttsListenCount;
  final Set<String> chaptersRead;
  final Set<String> rootsExplored;
  final int memorizedPracticedCount;
  final Set<String> unlockedAchievementIds;
  final Set<String> unlockedCosmetics;

  /// Cumulative XP threshold required to complete [level] and reach `level + 1`:
  /// `xpRequiredForLevel(level) = 80 * level + 25 * level * (level - 1)`.
  static int xpRequiredForLevel(int level) {
    if (level <= 0) return 0;
    return 80 * level + 25 * level * (level - 1);
  }

  /// Cumulative XP at which [level] begins (Level 1 starts at 0 XP).
  static int totalXpForLevelStart(int level) {
    if (level <= 1) return 0;
    return xpRequiredForLevel(level - 1);
  }

  /// XP required inside [level] to advance to [level + 1].
  static int xpSpanForLevel(int level) {
    final safe = level < 1 ? 1 : level;
    return xpRequiredForLevel(safe) - totalXpForLevelStart(safe);
  }

  /// Current player level computed smoothly from [totalXp] (`1..20+`).
  static int levelForXp(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;
    var level = 1;
    while (xp >= xpRequiredForLevel(level)) {
      level++;
    }
    return level;
  }

  int get level => levelForXp(totalXp);

  BiblicalRankTier get rank => BiblicalRanks.forLevel(level);

  int get currentLevelXpStart => totalXpForLevelStart(level);

  int get currentLevelXpSpan => xpSpanForLevel(level);

  int get xpIntoCurrentLevel => totalXp - currentLevelXpStart;

  double get levelProgress =>
      (xpIntoCurrentLevel / currentLevelXpSpan).clamp(0.0, 1.0);

  int get masteredNodesCount =>
      completedLessons.values.where((r) => r.isMastered).length;

  int xpForDate(DateTime date) => dailyXpByDate[formatDateKey(date)] ?? 0;

  int get todayXp => xpForDate(DateTime.now());

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  List<({DateTime date, int xp, bool isToday})> last7DaysActivity({
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    return List.generate(7, (index) {
      final offset = 6 - index;
      final day = todayOnly.subtract(Duration(days: offset));
      return (
        date: day,
        xp: dailyXpByDate[formatDateKey(day)] ?? 0,
        isToday: offset == 0,
      );
    });
  }

  UserProgressionState copyWith({
    int? totalXp,
    int? currentStreak,
    int? longestStreak,
    String? lastActiveDateIso,
    bool clearLastActiveDate = false,
    int? graceShields,
    Set<String>? versesPracticed,
    Map<String, int>? dailyXpByDate,
    Map<String, LessonProgressRecord>? completedLessons,
    Map<String, SavedMistake>? mistakeBank,
    int? mistakesClearedCount,
    Set<String>? openedChests,
    int? ttsListenCount,
    Set<String>? chaptersRead,
    Set<String>? rootsExplored,
    int? memorizedPracticedCount,
    Set<String>? unlockedAchievementIds,
    Set<String>? unlockedCosmetics,
  }) {
    return UserProgressionState(
      totalXp: totalXp ?? this.totalXp,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDateIso: clearLastActiveDate
          ? null
          : (lastActiveDateIso ?? this.lastActiveDateIso),
      graceShields: graceShields ?? this.graceShields,
      versesPracticed: versesPracticed ?? this.versesPracticed,
      dailyXpByDate: dailyXpByDate ?? this.dailyXpByDate,
      completedLessons: completedLessons ?? this.completedLessons,
      mistakeBank: mistakeBank ?? this.mistakeBank,
      mistakesClearedCount: mistakesClearedCount ?? this.mistakesClearedCount,
      openedChests: openedChests ?? this.openedChests,
      ttsListenCount: ttsListenCount ?? this.ttsListenCount,
      chaptersRead: chaptersRead ?? this.chaptersRead,
      rootsExplored: rootsExplored ?? this.rootsExplored,
      memorizedPracticedCount:
          memorizedPracticedCount ?? this.memorizedPracticedCount,
      unlockedAchievementIds:
          unlockedAchievementIds ?? this.unlockedAchievementIds,
      unlockedCosmetics: unlockedCosmetics ?? this.unlockedCosmetics,
    );
  }

  factory UserProgressionState.fromJson(Map<String, dynamic> json) {
    final rawVerses = (json['versesPracticed'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();

    final rawDaily = <String, int>{};
    final dailyMap = json['dailyXpByDate'] as Map<String, dynamic>? ?? const {};
    for (final entry in dailyMap.entries) {
      if (entry.value is num) {
        rawDaily[entry.key] = (entry.value as num).toInt();
      }
    }

    final rawCompleted = <String, LessonProgressRecord>{};
    final compMap =
        json['completedLessons'] as Map<String, dynamic>? ?? const {};
    for (final entry in compMap.entries) {
      if (entry.value is Map<String, dynamic>) {
        rawCompleted[entry.key] =
            LessonProgressRecord.fromJson(entry.value as Map<String, dynamic>);
      }
    }

    final rawMistakes = <String, SavedMistake>{};
    final mistakeMap = json['mistakeBank'] as Map<String, dynamic>? ?? const {};
    for (final entry in mistakeMap.entries) {
      if (entry.value is Map<String, dynamic>) {
        rawMistakes[entry.key] =
            SavedMistake.fromJson(entry.value as Map<String, dynamic>);
      }
    }

    return UserProgressionState(
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      lastActiveDateIso: json['lastActiveDateIso'] as String?,
      graceShields: ((json['graceShields'] as num?)?.toInt() ??
              defaultGraceShields)
          .clamp(0, maxGraceShields),
      versesPracticed: rawVerses,
      dailyXpByDate: rawDaily,
      completedLessons: rawCompleted,
      mistakeBank: rawMistakes,
      mistakesClearedCount:
          (json['mistakesClearedCount'] as num?)?.toInt() ?? 0,
      openedChests: (json['openedChests'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toSet(),
      ttsListenCount: (json['ttsListenCount'] as num?)?.toInt() ?? 0,
      chaptersRead: (json['chaptersRead'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toSet(),
      rootsExplored: (json['rootsExplored'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toSet(),
      memorizedPracticedCount:
          (json['memorizedPracticedCount'] as num?)?.toInt() ?? 0,
      unlockedAchievementIds:
          (json['unlockedAchievementIds'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
      unlockedCosmetics:
          (json['unlockedCosmetics'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
    );
  }

  Map<String, dynamic> toJson() => {
        'totalXp': totalXp,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'lastActiveDateIso': lastActiveDateIso,
        'graceShields': graceShields,
        'versesPracticed': versesPracticed.toList(),
        'dailyXpByDate': dailyXpByDate,
        'completedLessons': {
          for (final e in completedLessons.entries) e.key: e.value.toJson(),
        },
        'mistakeBank': {
          for (final e in mistakeBank.entries) e.key: e.value.toJson(),
        },
        'mistakesClearedCount': mistakesClearedCount,
        'openedChests': openedChests.toList(),
        'ttsListenCount': ttsListenCount,
        'chaptersRead': chaptersRead.toList(),
        'rootsExplored': rootsExplored.toList(),
        'memorizedPracticedCount': memorizedPracticedCount,
        'unlockedAchievementIds': unlockedAchievementIds.toList(),
        'unlockedCosmetics': unlockedCosmetics.toList(),
      };
}
