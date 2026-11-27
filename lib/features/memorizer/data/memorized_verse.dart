import 'package:flutter/foundation.dart';

enum SrsRating {
  again,
  hard,
  good,
  easy,
}

/// Persisted SRS verse memorization card stored in local DB (`AppDatabase`).
@immutable
class MemorizedVerse {
  const MemorizedVerse({
    required this.verseId,
    required this.reference,
    required this.targetText,
    required this.bridgeText,
    this.stage = 0,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    required this.nextReviewAt,
    this.lastAccuracy = 1.0,
  });

  final String verseId;
  final String reference;
  final String targetText;
  final String bridgeText;

  /// Vanishing stage: `0` (0% hidden) .. `4` (100% hidden).
  final int stage;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime nextReviewAt;
  final double lastAccuracy;

  bool get isDue => DateTime.now().toUtc().isAfter(nextReviewAt);
  bool get isMastered => stage >= 4 && intervalDays >= 6;

  MemorizedVerse copyWith({
    String? verseId,
    String? reference,
    String? targetText,
    String? bridgeText,
    int? stage,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    DateTime? nextReviewAt,
    double? lastAccuracy,
  }) {
    return MemorizedVerse(
      verseId: verseId ?? this.verseId,
      reference: reference ?? this.reference,
      targetText: targetText ?? this.targetText,
      bridgeText: bridgeText ?? this.bridgeText,
      stage: stage ?? this.stage,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      lastAccuracy: lastAccuracy ?? this.lastAccuracy,
    );
  }

  Map<String, dynamic> toJson() => {
        'verseId': verseId,
        'reference': reference,
        'targetText': targetText,
        'bridgeText': bridgeText,
        'stage': stage,
        'easeFactor': easeFactor,
        'intervalDays': intervalDays,
        'repetitions': repetitions,
        'nextReviewAt': nextReviewAt.toUtc().toIso8601String(),
        'lastAccuracy': lastAccuracy,
      };

  factory MemorizedVerse.fromJson(Map<String, dynamic> json) {
    return MemorizedVerse(
      verseId: (json['verseId'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      targetText: (json['targetText'] ?? '').toString(),
      bridgeText: (json['bridgeText'] ?? '').toString(),
      stage: ((json['stage'] as num?)?.toInt() ?? 0).clamp(0, 4),
      easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 0,
      repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
      nextReviewAt: DateTime.tryParse(
            (json['nextReviewAt'] ?? '').toString(),
          )?.toUtc() ??
          DateTime.now().toUtc(),
      lastAccuracy: (json['lastAccuracy'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
