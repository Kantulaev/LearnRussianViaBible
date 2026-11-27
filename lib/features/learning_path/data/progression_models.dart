import 'package:flutter/foundation.dart';

/// Lesson completion status for a node along the Learning Path.
enum LessonNodeState {
  locked,
  active,
  completed,
  legendary,
}

/// Persisted mistake entry for the Mistake Bank.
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

/// Completion record for a specific lesson ID.
@immutable
class LessonProgressRecord {
  const LessonProgressRecord({
    required this.lessonId,
    required this.stars,
    required this.isLegendary,
    required this.bestAccuracy,
    required this.completedCount,
  });

  final String lessonId;
  final int stars;
  final bool isLegendary;
  final double bestAccuracy;
  final int completedCount;

  factory LessonProgressRecord.fromJson(Map<String, dynamic> json) {
    return LessonProgressRecord(
      lessonId: (json['lessonId'] ?? '').toString(),
      stars: (json['stars'] as num?)?.toInt() ?? 1,
      isLegendary: json['isLegendary'] == true,
      bestAccuracy: (json['bestAccuracy'] as num?)?.toDouble() ?? 1.0,
      completedCount: (json['completedCount'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'stars': stars,
        'isLegendary': isLegendary,
        'bestAccuracy': bestAccuracy,
        'completedCount': completedCount,
      };
}

/// Snapshot of the player's entire progression state.
@immutable
class UserProgressionState {
  const UserProgressionState({
    this.totalXp = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDateIso,
    this.hearts = maxHearts,
    this.lastHeartLostAtIso,
    this.versesPracticed = const <String>{},
    this.dailyXpByDate = const <String, int>{},
    this.completedLessons = const <String, LessonProgressRecord>{},
    this.mistakeBank = const <String, SavedMistake>{},
    this.mistakesClearedCount = 0,
  });

  static const int maxHearts = 5;
  static const Duration heartRegenInterval = Duration(minutes: 20);

  final int totalXp;
  final int currentStreak;
  final int longestStreak;
  final String? lastActiveDateIso;
  final int hearts;
  final String? lastHeartLostAtIso;
  final Set<String> versesPracticed;
  final Map<String, int> dailyXpByDate;
  final Map<String, LessonProgressRecord> completedLessons;
  final Map<String, SavedMistake> mistakeBank;
  final int mistakesClearedCount;

  /// XP required to advance *from* [level] to [level + 1].
  static int xpSpanForLevel(int level) => 80 + (level - 1) * 40;

  /// Cumulative XP threshold at which [level] begins (Level 1 = 0 XP).
  static int totalXpForLevelStart(int level) {
    if (level <= 1) return 0;
    var sum = 0;
    for (var l = 1; l < level; l++) {
      sum += xpSpanForLevel(l);
    }
    return sum;
  }

  /// Current player level computed from [totalXp].
  static int levelForXp(int totalXp) {
    var level = 1;
    var remaining = totalXp < 0 ? 0 : totalXp;
    while (remaining >= xpSpanForLevel(level)) {
      remaining -= xpSpanForLevel(level);
      level++;
    }
    return level;
  }

  int get level => levelForXp(totalXp);

  int get currentLevelXpStart => totalXpForLevelStart(level);

  int get currentLevelXpSpan => xpSpanForLevel(level);

  int get xpIntoCurrentLevel => totalXp - currentLevelXpStart;

  double get levelProgress =>
      (xpIntoCurrentLevel / currentLevelXpSpan).clamp(0.0, 1.0);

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
    int? hearts,
    String? lastHeartLostAtIso,
    bool clearLastHeartLostAt = false,
    Set<String>? versesPracticed,
    Map<String, int>? dailyXpByDate,
    Map<String, LessonProgressRecord>? completedLessons,
    Map<String, SavedMistake>? mistakeBank,
    int? mistakesClearedCount,
  }) {
    return UserProgressionState(
      totalXp: totalXp ?? this.totalXp,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDateIso: clearLastActiveDate
          ? null
          : (lastActiveDateIso ?? this.lastActiveDateIso),
      hearts: hearts ?? this.hearts,
      lastHeartLostAtIso: clearLastHeartLostAt
          ? null
          : (lastHeartLostAtIso ?? this.lastHeartLostAtIso),
      versesPracticed: versesPracticed ?? this.versesPracticed,
      dailyXpByDate: dailyXpByDate ?? this.dailyXpByDate,
      completedLessons: completedLessons ?? this.completedLessons,
      mistakeBank: mistakeBank ?? this.mistakeBank,
      mistakesClearedCount: mistakesClearedCount ?? this.mistakesClearedCount,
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
      hearts: ((json['hearts'] as num?)?.toInt() ?? maxHearts).clamp(0, maxHearts),
      lastHeartLostAtIso: json['lastHeartLostAtIso'] as String?,
      versesPracticed: rawVerses,
      dailyXpByDate: rawDaily,
      completedLessons: rawCompleted,
      mistakeBank: rawMistakes,
      mistakesClearedCount:
          (json['mistakesClearedCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalXp': totalXp,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'lastActiveDateIso': lastActiveDateIso,
        'hearts': hearts,
        'lastHeartLostAtIso': lastHeartLostAtIso,
        'versesPracticed': versesPracticed.toList(),
        'dailyXpByDate': dailyXpByDate,
        'completedLessons': {
          for (final e in completedLessons.entries) e.key: e.value.toJson(),
        },
        'mistakeBank': {
          for (final e in mistakeBank.entries) e.key: e.value.toJson(),
        },
        'mistakesClearedCount': mistakesClearedCount,
      };
}
