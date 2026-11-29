import 'package:flutter/foundation.dart';

import '../../../core/storage/local_bible_index.dart';
import '../../bible_api/data/models/bible_models.dart';

/// Supported interactive exercise kinds in the Lesson Engine.
enum ExerciseType {
  verseDiscovery,
  matchingPairs,
  listening,
  cloze,
  wordBank,
  scrollScramble,
  verseDetective,
  trueFalseBlitz,
  vanishingEcho,
  oddWordOut,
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

/// 2. Word Bank Builder: build target-language phrase from punctuated chips + distractors.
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

/// 3. Fill in the Blank (Cloze): select the masked key word from chapter choices.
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
    this.hideEnglishUntilAnswered = false,
    super.hintText,
  }) : super(type: ExerciseType.listening);

  final String audioText;
  final String expectedBridgeText;
  final bool hideEnglishUntilAnswered;
  final List<String> expectedTargetWords;
  final List<String> wordBankChips;
  final List<String> bridgeOptions;
  final bool useChipAssembly;
}

/// 6a. Scroll Scramble Finale (Units 1–2): spell a short 3–6 letter word.
final class ScrollScrambleExercise extends LessonExercise {
  const ScrollScrambleExercise({
    required super.id,
    required super.versePair,
    required this.targetWord,
    required this.englishHint,
    required this.scrambledLetters,
    super.hintText,
  }) : super(type: ExerciseType.scrollScramble);

  final String targetWord;
  final String englishHint;
  final List<String> scrambledLetters;
}

/// 6b. Verse Detective Finale (Units 3–7): find & fix 1 imposter word in a verse.
final class VerseDetectiveExercise extends LessonExercise {
  const VerseDetectiveExercise({
    required super.id,
    required super.versePair,
    required this.englishVerse,
    required this.tokens,
    required this.imposterIndex,
    required this.correctWord,
    required this.repairOptions,
    super.hintText,
  }) : super(type: ExerciseType.verseDetective);

  final String englishVerse;
  final List<String> tokens;
  final int imposterIndex;
  final String correctWord;
  final List<String> repairOptions;
}

/// 8. True / False Blitz: quickly verify whether the English matches the Russian verse.
final class TrueFalseBlitzExercise extends LessonExercise {
  const TrueFalseBlitzExercise({
    required super.id,
    required super.versePair,
    required this.shownEnglishText,
    required this.isTrueMatch,
    super.hintText,
  }) : super(type: ExerciseType.trueFalseBlitz);

  final String shownEnglishText;
  final bool isTrueMatch;
}

/// 9. Vanishing Echo: study the Russian verse briefly before it fades, then rebuild it.
final class VanishingEchoExercise extends LessonExercise {
  const VanishingEchoExercise({
    required super.id,
    required super.versePair,
    required this.expectedTargetWords,
    required this.expectedTargetText,
    required this.bankChips,
    super.hintText,
  }) : super(type: ExerciseType.vanishingEcho);

  final List<String> expectedTargetWords;
  final String expectedTargetText;
  final List<String> bankChips;
}

/// 10. Odd Word Out: spot the single intruding word that does not belong to the verse.
final class OddWordOutExercise extends LessonExercise {
  const OddWordOutExercise({
    required super.id,
    required super.versePair,
    required this.options,
    required this.intruderWord,
    super.hintText,
  }) : super(type: ExerciseType.oddWordOut);

  final List<String> options;
  final String intruderWord;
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
    this.unitNumber = 1,
    this.roundNumber = 1,
    this.totalRounds = 1,
    this.verseRefs = const [],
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
  final int unitNumber;
  final int roundNumber;
  final int totalRounds;
  final List<CourseVerseRef> verseRefs;
  final int baseXp;
  final bool isMistakeReview;
  final ParallelChapterData? preloadedChapter;
}
