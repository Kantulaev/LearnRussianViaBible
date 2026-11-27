import 'dart:math';

import '../../../core/language/script_helper.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../learning_path/data/progression_models.dart';
import 'lesson_models.dart';

/// Dynamically builds 6–8 interactive Duolingo-style exercises from any
/// chapter's aligned [ParallelVersePair] list across any language pair.
class ExerciseGenerator {
  ExerciseGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Generates a 6–8 step lesson from [focusVerses] (e.g. 4–6 verses) and
  /// [chapterPool] (all verses in the chapter used for plausible distractors).
  List<LessonExercise> generateLesson({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    int maxSteps = 7,
  }) {
    if (focusVerses.isEmpty) return const [];

    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final chapterVocab = _collectChapterVocabulary(chapterPool, helper);
    final exercises = <LessonExercise>[];

    // Step 1: Verse Discovery on the opening verse
    final first = focusVerses.first;
    exercises.add(
      VerseDiscoveryExercise(
        id: 'disc_${first.verseId}',
        versePair: first,
        hintText: '${first.bookId} ${first.chapterNumber}:${first.verseNumber}',
      ),
    );

    // Step 2: Word Bank Builder on verse 1 (or concise opening clause)
    exercises.add(
      _buildWordBank(
        pair: first,
        helper: helper,
        chapterVocab: chapterVocab,
        idPrefix: 'wb1',
      ),
    );

    // Step 3: Fill in the Blank (Cloze) on verse 2 (or verse 1)
    final clozePair = focusVerses.length > 1 ? focusVerses[1] : first;
    exercises.add(
      _buildCloze(
        pair: clozePair,
        helper: helper,
        chapterVocab: chapterVocab,
        idPrefix: 'clz1',
      ),
    );

    // Step 4: Matching Pairs across focus verses + chapter pool
    exercises.add(
      _buildMatchingPairs(
        focusVerses: focusVerses,
        chapterPool: chapterPool,
        helper: helper,
        idPrefix: 'match1',
      ),
    );

    // Step 5: Listening Practice (normal 1.0x & slow 0.65x)
    final listenPair = focusVerses.length > 2 ? focusVerses[2] : clozePair;
    exercises.add(
      _buildListening(
        pair: listenPair,
        chapterPool: chapterPool,
        helper: helper,
        chapterVocab: chapterVocab,
        idPrefix: 'lst1',
      ),
    );

    // Step 6: Second Verse Discovery (if >= 4 verses) or Word Bank on verse 4
    if (focusVerses.length >= 4 && exercises.length < maxSteps) {
      final v4 = focusVerses[3];
      exercises.add(
        VerseDiscoveryExercise(
          id: 'disc_${v4.verseId}',
          versePair: v4,
          hintText: '${v4.bookId} ${v4.chapterNumber}:${v4.verseNumber}',
        ),
      );
    }

    // Step 7: Final synthesis Cloze or Word Bank on remaining verse
    if (exercises.length < maxSteps) {
      final last = focusVerses.length >= 5 ? focusVerses[4] : focusVerses.last;
      if (focusVerses.length >= 4) {
        exercises.add(
          _buildWordBank(
            pair: last,
            helper: helper,
            chapterVocab: chapterVocab,
            idPrefix: 'wb2',
          ),
        );
      } else {
        exercises.add(
          _buildCloze(
            pair: last,
            helper: helper,
            chapterVocab: chapterVocab,
            idPrefix: 'clz2',
          ),
        );
      }
    }

    // Optional Step 8 when maxSteps == 8
    if (exercises.length < maxSteps && focusVerses.length >= 3) {
      final extra = focusVerses[focusVerses.length - 1];
      exercises.add(
        _buildCloze(
          pair: extra,
          helper: helper,
          chapterVocab: chapterVocab,
          idPrefix: 'clz3',
        ),
      );
    }

    return exercises.take(maxSteps).toList();
  }

  /// Builds a focused review lesson directly from the user's Mistake Bank.
  List<LessonExercise> generateMistakeReview({
    required List<SavedMistake> mistakes,
    required String targetLanguageCode,
  }) {
    if (mistakes.isEmpty) return const [];
    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);

    final pairs = mistakes
        .take(6)
        .map(
          (m) => ParallelVersePair(
            verseId: m.verseId,
            bookId: m.bookId,
            chapterNumber: m.chapterNumber,
            verseNumber: m.verseNumber,
            bridgeText: m.bridgeText,
            targetText: m.targetText,
          ),
        )
        .toList();

    final vocab = _collectChapterVocabulary(pairs, helper);
    final exercises = <LessonExercise>[];

    for (var i = 0; i < pairs.length; i++) {
      final pair = pairs[i];
      if (i.isEven) {
        exercises.add(
          _buildCloze(
            pair: pair,
            helper: helper,
            chapterVocab: vocab,
            idPrefix: 'rev_clz_$i',
          ),
        );
      } else {
        exercises.add(
          _buildWordBank(
            pair: pair,
            helper: helper,
            chapterVocab: vocab,
            idPrefix: 'rev_wb_$i',
          ),
        );
      }
    }

    if (pairs.isNotEmpty) {
      exercises.add(
        _buildListening(
          pair: pairs.first,
          chapterPool: pairs,
          helper: helper,
          chapterVocab: vocab,
          idPrefix: 'rev_lst',
        ),
      );
    }

    return exercises;
  }

  /// Creates a targeted follow-up retry exercise when a user misses an exercise.
  LessonExercise createRetryExercise(
    LessonExercise missed, {
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
  }) {
    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final vocab = _collectChapterVocabulary(chapterPool, helper);
    return _buildCloze(
      pair: missed.versePair,
      helper: helper,
      chapterVocab: vocab,
      idPrefix: 'retry_${missed.id}',
    );
  }

  WordBankExercise _buildWordBank({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<String> chapterVocab,
    required String idPrefix,
  }) {
    final slice = _extractPlayableClause(pair, helper);
    final expectedWords = helper.tokenizeWords(slice.targetClause);
    final safeExpected = expectedWords.isEmpty
        ? helper.tokenizeWords(pair.targetText).take(6).toList()
        : expectedWords;

    final lowerExpected = safeExpected.map((w) => w.toLowerCase()).toSet();
    final distractors = chapterVocab
        .where((w) =>
            !lowerExpected.contains(w.toLowerCase()) && w.length >= 2)
        .toList()
      ..shuffle(_random);

    final chips = <String>[
      ...safeExpected,
      ...distractors.take(3),
    ]..shuffle(_random);

    return WordBankExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      bridgePrompt: slice.bridgeClause,
      expectedTargetWords: safeExpected,
      expectedTargetText: slice.targetClause,
      bankChips: chips,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  ClozeExercise _buildCloze({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<String> chapterVocab,
    required String idPrefix,
  }) {
    final tokens = helper.tokenizePreservingLayout(pair.targetText);
    final wordTokens = tokens.where((t) => t.isWord).toList();

    // Prefer a meaningful content word (length >= 4) near the middle/end.
    final candidates = wordTokens
        .where((t) => t.cleanWord.replaceAll('\u0301', '').length >= 4)
        .toList();
    final targetToken = candidates.isNotEmpty
        ? candidates[_random.nextInt(candidates.length)]
        : (wordTokens.isNotEmpty
            ? wordTokens.first
            : const ScriptToken(raw: '...', cleanWord: '...', isWord: true));

    final missingWord = targetToken.cleanWord;

    // Mask first occurrence of that exact word token.
    var maskedOnce = false;
    final sb = StringBuffer();
    for (final token in tokens) {
      if (!maskedOnce && token.isWord && token.cleanWord == missingWord) {
        sb.write('_____');
        maskedOnce = true;
      } else {
        sb.write(token.raw);
      }
    }

    final distractors = chapterVocab
        .where((w) =>
            w.toLowerCase() != missingWord.toLowerCase() && w.length >= 3)
        .toList()
      ..shuffle(_random);

    final choices = <String>[missingWord];
    for (final d in distractors) {
      if (choices.length >= 4) break;
      if (!choices.any((c) => c.toLowerCase() == d.toLowerCase())) {
        choices.add(d);
      }
    }

    // Fallback distractors if a tiny single-verse fallback was passed.
    const fallbackPool = ['свет', 'мир', 'путь', 'жизнь', 'слово', 'небо'];
    for (final f in fallbackPool) {
      if (choices.length >= 4) break;
      if (!choices.any((c) => c.toLowerCase() == f.toLowerCase())) {
        choices.add(f);
      }
    }

    choices.shuffle(_random);

    return ClozeExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      maskedTargetText: sb.toString(),
      missingWord: missingWord,
      choices: choices,
      hintText: helper.quickGloss(missingWord) ??
          '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  MatchingPairsExercise _buildMatchingPairs({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required ScriptHelper helper,
    required String idPrefix,
  }) {
    final allPool = <ParallelVersePair>[...focusVerses, ...chapterPool];
    final pairs = <MatchPairItem>[];
    final usedBridge = <String>{};
    final usedTarget = <String>{};

    // 1. Try matching bilingual Biblical word anchors present in these verses.
    for (final verse in allPool) {
      if (pairs.length >= 5) break;
      final tWords = helper.tokenizeWords(verse.targetText);
      final bLower = verse.bridgeText.toLowerCase();

      for (final tWord in tWords) {
        if (pairs.length >= 5) break;
        final lowerT = tWord.toLowerCase();
        if (usedTarget.contains(lowerT)) continue;

        final gloss = helper.quickGloss(tWord);
        if (gloss == null) continue;

        // Check if gloss concept appears in the aligned bridge verse
        final candidates = gloss
            .split('/')
            .map((e) => e.replaceAll(RegExp(r'\(.*?\)'), '').trim())
            .where((e) => e.length >= 3);

        for (final engCandidate in candidates) {
          if (bLower.contains(engCandidate.toLowerCase()) &&
              !usedBridge.contains(engCandidate.toLowerCase())) {
            usedBridge.add(engCandidate.toLowerCase());
            usedTarget.add(lowerT);
            pairs.add(
              MatchPairItem(
                id: 'mp_${pairs.length}',
                bridgeText: engCandidate,
                targetText: tWord,
              ),
            );
            break;
          }
        }
      }
    }

    // 2. For any language pair or short lessons where < 4 lexical anchors matched,
    // supplement cleanly with concise parallel verse clauses (works for all 1,500+ translations!).
    if (pairs.length < 4) {
      for (final verse in allPool) {
        if (pairs.length >= 4) break;
        final clause = _extractPlayableClause(verse, helper, maxWords: 6);
        final bKey = clause.bridgeClause.toLowerCase();
        final tKey = clause.targetClause.toLowerCase();
        if (usedBridge.contains(bKey) || usedTarget.contains(tKey)) continue;
        usedBridge.add(bKey);
        usedTarget.add(tKey);
        pairs.add(
          MatchPairItem(
            id: 'mp_clause_${pairs.length}_${verse.verseId}',
            bridgeText: clause.bridgeClause,
            targetText: clause.targetClause,
          ),
        );
      }
    }

    final shuffledTargets = List<MatchPairItem>.from(pairs)..shuffle(_random);
    return MatchingPairsExercise(
      id: '${idPrefix}_${focusVerses.first.verseId}',
      versePair: focusVerses.first,
      pairs: pairs,
      shuffledTargets: shuffledTargets,
      hintText:
          '${focusVerses.first.bookId} ${focusVerses.first.chapterNumber}',
    );
  }

  ListeningExercise _buildListening({
    required ParallelVersePair pair,
    required List<ParallelVersePair> chapterPool,
    required ScriptHelper helper,
    required List<String> chapterVocab,
    required String idPrefix,
  }) {
    final slice = _extractPlayableClause(pair, helper, maxWords: 8);
    final words = helper.tokenizeWords(slice.targetClause);
    final useChips = words.length >= 3 && words.length <= 8;

    final lowerExpected = words.map((w) => w.toLowerCase()).toSet();
    final distractors = chapterVocab
        .where((w) =>
            !lowerExpected.contains(w.toLowerCase()) && w.length >= 2)
        .toList()
      ..shuffle(_random);

    final chips = <String>[...words, ...distractors.take(2)]..shuffle(_random);

    final options = <String>[slice.bridgeClause];
    for (final other in chapterPool) {
      if (options.length >= 4) break;
      if (other.verseId == pair.verseId) continue;
      final otherClause = _extractPlayableClause(other, helper, maxWords: 8);
      if (!options.contains(otherClause.bridgeClause)) {
        options.add(otherClause.bridgeClause);
      }
    }
    options.shuffle(_random);

    return ListeningExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      audioText: slice.targetClause,
      expectedBridgeText: slice.bridgeClause,
      expectedTargetWords: words,
      wordBankChips: chips,
      bridgeOptions: options,
      useChipAssembly: useChips,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  /// Splits long verses at natural punctuation boundaries so Word Bank and
  /// Listening exercises remain snappy and readable instead of 30+ chips.
  ({String bridgeClause, String targetClause}) _extractPlayableClause(
    ParallelVersePair pair,
    ScriptHelper helper, {
    int maxWords = 10,
  }) {
    final targetWords = helper.tokenizeWords(pair.targetText);
    if (targetWords.length <= maxWords) {
      return (bridgeClause: pair.bridgeText, targetClause: pair.targetText);
    }

    final targetClauses = pair.targetText
        .split(RegExp(r'[.;:!?]+'))
        .map((s) => s.trim())
        .where((s) => helper.tokenizeWords(s).length >= 3)
        .toList();

    final bridgeClauses = pair.bridgeText
        .split(RegExp(r'[.;:!?]+'))
        .map((s) => s.trim())
        .where((s) => s.split(RegExp(r'\s+')).length >= 3)
        .toList();

    if (targetClauses.isNotEmpty &&
        bridgeClauses.isNotEmpty &&
        helper.tokenizeWords(targetClauses.first).length <= maxWords + 2) {
      return (
        bridgeClause: bridgeClauses.first,
        targetClause: targetClauses.first,
      );
    }

    // Sub-split by comma if sentences are still long
    final commaTargets = pair.targetText
        .split(RegExp(r'[,.;:!?]+'))
        .map((s) => s.trim())
        .where((s) => helper.tokenizeWords(s).length >= 3)
        .toList();
    final commaBridges = pair.bridgeText
        .split(RegExp(r'[,.;:!?]+'))
        .map((s) => s.trim())
        .where((s) => s.split(RegExp(r'\s+')).length >= 3)
        .toList();

    if (commaTargets.isNotEmpty &&
        commaBridges.isNotEmpty &&
        helper.tokenizeWords(commaTargets.first).length <= maxWords + 2) {
      return (
        bridgeClause: commaBridges.first,
        targetClause: commaTargets.first,
      );
    }

    return (bridgeClause: pair.bridgeText, targetClause: pair.targetText);
  }

  List<String> _collectChapterVocabulary(
    List<ParallelVersePair> pool,
    ScriptHelper helper,
  ) {
    final seen = <String>{};
    final vocab = <String>[];
    for (final v in pool) {
      for (final word in helper.tokenizeWords(v.targetText)) {
        final key = word.toLowerCase();
        if (seen.add(key)) {
          vocab.add(word);
        }
      }
    }
    return vocab;
  }
}
