import 'package:flutter/foundation.dart';

import '../../bible_api/data/models/bible_models.dart';

/// Supported interactive exercise kinds in the Lesson Engine.
enum ExerciseType {
  verseDiscovery,
  wordBank,
  cloze,
  matchingPairs,
  listening,
}

/// Base sealed class for dynamically generated parallel-verse exercises.
@immutable
sealed class LessonExercise {
  const LessonExercise({
    required this.id,
    required this.type,
    required this.versePair,
    this.hintText,
  });

  final String id;
  final ExerciseType type;
  final ParallelVersePair versePair;
  final String? hintText;
}

/// 1. Verse Discovery: interactive parallel verse exploration with tappable words.
final class VerseDiscoveryExercise extends LessonExercise {
  const VerseDiscoveryExercise({
    required super.id,
    required super.versePair,
    super.hintText,
  }) : super(type: ExerciseType.verseDiscovery);
}

/// 2. Word Bank Builder: build target-language phrase from scrambled chips + distractors.
final class WordBankExercise extends LessonExercise {
  const WordBankExercise({
    required super.id,
    required super.versePair,
    required this.bridgePrompt,
    required this.expectedTargetWords,
    required this.expectedTargetText,
    required this.bankChips,
    super.hintText,
  }) : super(type: ExerciseType.wordBank);

  final String bridgePrompt;
  final List<String> expectedTargetWords;
  final String expectedTargetText;
  final List<String> bankChips;
}

/// 3. Fill in the Blank (Cloze): select the masked key word from 4 chapter choices.
final class ClozeExercise extends LessonExercise {
  const ClozeExercise({
    required super.id,
    required super.versePair,
    required this.maskedTargetText,
    required this.missingWord,
    required this.choices,
    super.hintText,
  }) : super(type: ExerciseType.cloze);

  final String maskedTargetText;
  final String missingWord;
  final List<String> choices;
}

/// Pair entry for [MatchingPairsExercise].
@immutable
class MatchPairItem {
  const MatchPairItem({
    required this.id,
    required this.bridgeText,
    required this.targetText,
  });

  final String id;
  final String bridgeText;
  final String targetText;
}

/// 4. Matching Pairs: match 4–5 bridge/target words or short clauses.
final class MatchingPairsExercise extends LessonExercise {
  const MatchingPairsExercise({
    required super.id,
    required super.versePair,
    required this.pairs,
    required this.shuffledTargets,
    super.hintText,
  }) : super(type: ExerciseType.matchingPairs);

  final List<MatchPairItem> pairs;
  final List<MatchPairItem> shuffledTargets;
}

/// 5. Listening Practice: listen at `1.0x` or `0.65x` and build or choose meaning.
final class ListeningExercise extends LessonExercise {
  const ListeningExercise({
    required super.id,
    required super.versePair,
    required this.audioText,
    required this.expectedBridgeText,
    required this.expectedTargetWords,
    required this.wordBankChips,
    required this.bridgeOptions,
    required this.useChipAssembly,
    super.hintText,
  }) : super(type: ExerciseType.listening);

  final String audioText;
  final String expectedBridgeText;
  final List<String> expectedTargetWords;
  final List<String> wordBankChips;
  final List<String> bridgeOptions;
  final bool useChipAssembly;
}

/// Arguments accepted by the `/lesson` route.
@immutable
class LessonLaunchArgs {
  const LessonLaunchArgs({
    this.lessonId,
    required this.title,
    required this.bookId,
    required this.chapterNumber,
    this.startVerse,
    this.endVerse,
    this.baseXp = 25,
    this.isMistakeReview = false,
    this.preloadedChapter,
  });

  final String? lessonId;
  final String title;
  final String bookId;
  final int chapterNumber;
  final int? startVerse;
  final int? endVerse;
  final int baseXp;
  final bool isMistakeReview;
  final ParallelChapterData? preloadedChapter;
}
