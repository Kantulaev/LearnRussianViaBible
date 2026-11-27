import 'dart:math' as math;

import 'memorized_verse.dart';

/// SM-2 Spaced Repetition scheduler for [MemorizedVerse] cards.
abstract final class SrsScheduler {
  /// Computes the next [MemorizedVerse] state for [rating] at [now].
  static MemorizedVerse schedule(
    MemorizedVerse card,
    SrsRating rating, {
    double? accuracy,
    DateTime? now,
  }) {
    final current = (now ?? DateTime.now()).toUtc();
    final acc = (accuracy ?? card.lastAccuracy).clamp(0.0, 1.0);

    switch (rating) {
      case SrsRating.again:
        final nextStage = math.max(0, card.stage - 1);
        final nextEase = math.max(1.3, card.easeFactor - 0.2);
        return card.copyWith(
          stage: nextStage,
          easeFactor: nextEase,
          intervalDays: 0,
          repetitions: 0,
          nextReviewAt: current.add(const Duration(minutes: 10)),
          lastAccuracy: acc,
        );

      case SrsRating.hard:
        final nextInterval =
            math.max(1, (math.max(1, card.intervalDays) * 1.2).round());
        final nextEase = math.max(1.3, card.easeFactor - 0.15);
        return card.copyWith(
          stage: card.stage,
          easeFactor: nextEase,
          intervalDays: nextInterval,
          repetitions: card.repetitions + 1,
          nextReviewAt: current.add(Duration(days: nextInterval)),
          lastAccuracy: acc,
        );

      case SrsRating.good:
        final nextStage = math.min(4, card.stage + 1);
        final nextReps = card.repetitions + 1;
        final nextInterval = nextReps == 1
            ? 1
            : (nextReps == 2
                ? 3
                : math.max(1, (card.intervalDays * card.easeFactor).round()));
        return card.copyWith(
          stage: nextStage,
          easeFactor: card.easeFactor,
          intervalDays: nextInterval,
          repetitions: nextReps,
          nextReviewAt: current.add(Duration(days: nextInterval)),
          lastAccuracy: acc,
        );

      case SrsRating.easy:
        final nextStage = math.min(4, card.stage + 1);
        final nextReps = card.repetitions + 1;
        final nextEase = math.min(3.0, card.easeFactor + 0.15);
        final baseInterval = nextReps == 1
            ? 2
            : math.max(1, (card.intervalDays * nextEase * 1.3).round());
        return card.copyWith(
          stage: nextStage,
          easeFactor: nextEase,
          intervalDays: baseInterval,
          repetitions: nextReps,
          nextReviewAt: current.add(Duration(days: baseInterval)),
          lastAccuracy: acc,
        );
    }
  }
}
