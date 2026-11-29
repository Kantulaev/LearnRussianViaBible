import 'dart:math';

import '../../bible_api/data/models/bible_models.dart';
import '../../learning_path/data/progression_models.dart';
import '../data/lesson_models.dart';
import '../domain/lesson_generator.dart';

/// Backwards-compatible wrapper delegating to [LessonGenerator].
class ExerciseGenerator {
  ExerciseGenerator({Random? random}) : _inner = LessonGenerator(random: random);

  final LessonGenerator _inner;

  List<LessonExercise> generateLessonForRound({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    required int unitNumber,
    required int roundNumber,
    int totalRounds = 3,
  }) {
    return _inner.generateLessonForRound(
      focusVerses: focusVerses,
      chapterPool: chapterPool,
      targetLanguageCode: targetLanguageCode,
      unitNumber: unitNumber,
      roundNumber: roundNumber,
      totalRounds: totalRounds,
    );
  }

  List<LessonExercise> generateLesson({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    int unitNumber = 1,
    int maxSteps = 10,
    int? roundNumber,
    int totalRounds = 3,
  }) {
    return _inner.generateLesson(
      focusVerses: focusVerses,
      chapterPool: chapterPool,
      targetLanguageCode: targetLanguageCode,
      unitNumber: unitNumber,
      maxSteps: maxSteps,
      roundNumber: roundNumber,
      totalRounds: totalRounds,
    );
  }

  List<LessonExercise> generateMistakeReview({
    required List<SavedMistake> mistakes,
    required String targetLanguageCode,
  }) {
    return _inner.generateMistakeReview(
      mistakes: mistakes,
      targetLanguageCode: targetLanguageCode,
    );
  }

  LessonExercise createRetryExercise(
    LessonExercise failed, {
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
  }) {
    return _inner.createRetryExercise(
      failed,
      chapterPool: chapterPool,
      targetLanguageCode: targetLanguageCode,
    );
  }
}
