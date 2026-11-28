import 'dart:math' as math;

import '../../../core/language/russian_tokenizer.dart';
import '../../../core/language/script_helper.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../learning_path/data/progression_models.dart';
import '../data/lesson_models.dart';

/// Builds varied 5–6 step lessons where **no exercise type repeats** inside any
/// single lesson and **commas/punctuation stay directly attached to words**.
class LessonGenerator {
  LessonGenerator({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;

  /// Generates a strictly unique sequence of 5–6 distinct exercise mechanics:
  /// 1. `verseDiscovery`
  /// 2. `matchingPairs`
  /// 3. `listening`
  /// 4. `cloze`
  /// 5. `wordBank` (comma-preserving chunks via [PunctuationAwareTokenizer])
  /// 6. Finale (`scrollScramble` for Units 1–2, `verseDetective` for Units 3–7)
  List<LessonExercise> generateLesson({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    int unitNumber = 1,
    int maxSteps = 6,
  }) {
    if (focusVerses.isEmpty) return const [];

    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final vocabPool = _collectVocabulary(chapterPool, helper);
    final usedTypes = <ExerciseType>{};
    final usedPairs = <(ExerciseType, String)>{};
    final exercises = <LessonExercise>[];

    void addUnique(LessonExercise ex) {
      final pairKey = (ex.type, ex.versePair.verseId);
      if (usedTypes.contains(ex.type) || usedPairs.contains(pairKey)) return;
      usedTypes.add(ex.type);
      usedPairs.add(pairKey);
      exercises.add(ex);
    }

    ParallelVersePair verseAt(int preferredIdx) =>
        focusVerses[preferredIdx % focusVerses.length];

    // Step 1: Verse Discovery (Verse 0)
    addUnique(
      VerseDiscoveryExercise(
        id: 'disc_${verseAt(0).verseId}',
        versePair: verseAt(0),
        hintText:
            '${verseAt(0).bookId} ${verseAt(0).chapterNumber}:${verseAt(0).verseNumber}',
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 2: Matching Pairs (across lesson verses)
    addUnique(
      _buildMatchingPairs(
        focusVerses: focusVerses,
        chapterPool: chapterPool,
        helper: helper,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 3: Listening Choice (Audio Sniper)
    final listenPair = verseAt(1);
    addUnique(
      _buildListening(
        pair: listenPair,
        chapterPool: chapterPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 4: Cloze Blank (Fill in the Blank preserving adjacent commas)
    final clozePair = verseAt(2);
    addUnique(
      _buildCloze(
        pair: clozePair,
        helper: helper,
        vocabPool: vocabPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 5: Word Bank Assembly (strictly comma-attached tokens + adaptive distractors)
    final wbPair = verseAt(3);
    addUnique(
      _buildWordBank(
        pair: wbPair,
        helper: helper,
        vocabPool: vocabPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 6: Progressive Finale
    final finalePair = verseAt(focusVerses.length - 1);
    if (unitNumber <= 2) {
      addUnique(
        _buildScrollScramble(
          pair: finalePair,
          helper: helper,
          focusVerses: focusVerses,
        ),
      );
    } else {
      addUnique(
        _buildVerseDetective(
          pair: finalePair,
          vocabPool: vocabPool,
        ),
      );
    }

    return exercises;
  }

  /// Compact 1-per-missed-verse Mistake Review exercises.
  List<LessonExercise> generateMistakeReview({
    required List<SavedMistake> mistakes,
    required String targetLanguageCode,
  }) {
    if (mistakes.isEmpty) return const [];
    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final pool = mistakes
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
    final vocab = _collectVocabulary(pool, helper);

    return [
      for (var i = 0; i < pool.length; i++)
        i.isEven
            ? _buildWordBank(
                pair: pool[i],
                helper: helper,
                vocabPool: vocab,
                unitNumber: 2,
              )
            : _buildCloze(
                pair: pool[i],
                helper: helper,
                vocabPool: vocab,
                unitNumber: 2,
              ),
    ];
  }

  /// Creates one retry exercise for the compact "Quick Review" queue at the
  /// end of the lesson after all unique steps finish.
  LessonExercise createRetryExercise(
    LessonExercise failed, {
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
  }) {
    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final vocab = _collectVocabulary(chapterPool, helper);
    return _buildWordBank(
      pair: failed.versePair,
      helper: helper,
      vocabPool: vocab,
      unitNumber: 1,
      idPrefix: 'review_${failed.id}',
    );
  }

  WordBankExercise _buildWordBank({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<String> vocabPool,
    required int unitNumber,
    String idPrefix = 'wb',
  }) {
    var tokens = PunctuationAwareTokenizer.tokenize(pair.targetText);

    // Auto-chunk any long verse (> 15 words) cleanly at a comma/semicolon
    // boundary while keeping trailing punctuation attached!
    if (tokens.length > 15) {
      var cutIdx = -1;
      for (var i = 7; i < math.min(14, tokens.length); i++) {
        if (tokens[i].endsWith(',') ||
            tokens[i].endsWith(';') ||
            tokens[i].endsWith(':')) {
          cutIdx = i + 1;
          break;
        }
      }
      if (cutIdx <= 0) cutIdx = 12;
      tokens = tokens.sublist(0, cutIdx);
    }

    final expectedText = tokens.join(' ');
    final distractorLimit = unitNumber <= 2 ? 2 : (unitNumber <= 4 ? 2 : 3);
    final usedClean = tokens
        .map((t) => PunctuationAwareTokenizer.cleanForLookup(t).toLowerCase())
        .toSet();

    final distractors = <String>[];
    final candidates = List<String>.from(vocabPool)..shuffle(_random);
    for (final raw in candidates) {
      final clean = PunctuationAwareTokenizer.cleanForLookup(raw).toLowerCase();
      if (clean.length >= 3 && !usedClean.contains(clean)) {
        usedClean.add(clean);
        distractors.add(PunctuationAwareTokenizer.cleanForLookup(raw));
        if (distractors.length >= distractorLimit) break;
      }
    }

    final chips = <String>[...tokens, ...distractors]..shuffle(_random);
    return WordBankExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      bridgePrompt: pair.bridgeText,
      expectedTargetWords: tokens,
      expectedTargetText: expectedText,
      bankChips: chips,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  ClozeExercise _buildCloze({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<String> vocabPool,
    required int unitNumber,
  }) {
    final tokens = PunctuationAwareTokenizer.tokenize(pair.targetText);
    final candidates = <int>[];
    for (var i = 0; i < tokens.length; i++) {
      final clean = PunctuationAwareTokenizer.cleanForLookup(tokens[i]);
      if (clean.length >= 3) candidates.add(i);
    }
    final maskIdx = candidates.isNotEmpty
        ? candidates[_random.nextInt(candidates.length)]
        : 0;

    final rawMissing = tokens.isNotEmpty ? tokens[maskIdx] : pair.targetText;
    final cleanMissing = PunctuationAwareTokenizer.cleanForLookup(rawMissing);
    // Preserve trailing punctuation directly after the blank (e.g. "_____,").
    final suffix = rawMissing.length > cleanMissing.length &&
            !rawMissing.startsWith('«')
        ? rawMissing.substring(cleanMissing.length)
        : '';

    final maskedTokens = List<String>.from(tokens);
    if (maskedTokens.isNotEmpty) {
      maskedTokens[maskIdx] = '_____$suffix';
    }

    final choiceCount = unitNumber <= 2 ? 3 : 4;
    final choices = <String>[cleanMissing];
    final usedLower = {cleanMissing.toLowerCase()};
    final poolCopy = List<String>.from(vocabPool)..shuffle(_random);
    for (final w in poolCopy) {
      final clean = PunctuationAwareTokenizer.cleanForLookup(w);
      if (clean.length >= 3 && usedLower.add(clean.toLowerCase())) {
        choices.add(clean);
        if (choices.length >= choiceCount) break;
      }
    }
    const fallbacks = ['свет', 'слово', 'земля', 'любовь', 'мир', 'жизнь'];
    for (final f in fallbacks) {
      if (choices.length >= choiceCount) break;
      if (usedLower.add(f)) choices.add(f);
    }
    choices.shuffle(_random);

    return ClozeExercise(
      id: 'clz_${pair.verseId}',
      versePair: pair,
      maskedTargetText: maskedTokens.join(' '),
      missingWord: cleanMissing,
      choices: choices,
      hintText: pair.bridgeText,
    );
  }

  MatchingPairsExercise _buildMatchingPairs({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required ScriptHelper helper,
    required int unitNumber,
  }) {
    final targetCount = unitNumber <= 2 ? 4 : 5;
    final items = <MatchPairItem>[];
    final usedTargets = <String>{};
    final pool = [...focusVerses, ...chapterPool];

    for (final v in pool) {
      for (final tok in PunctuationAwareTokenizer.tokenize(v.targetText)) {
        final clean = PunctuationAwareTokenizer.cleanForLookup(tok);
        final gloss = helper.quickGloss(clean);
        if (gloss != null &&
            gloss.isNotEmpty &&
            usedTargets.add(clean.toLowerCase())) {
          items.add(
            MatchPairItem(
              id: 'm_${items.length}_${clean.toLowerCase()}',
              bridgeText: gloss,
              targetText: clean,
            ),
          );
          if (items.length >= targetCount) break;
        }
      }
      if (items.length >= targetCount) break;
    }

    const fallbackGlossary = <({String ru, String en})>[
      (ru: 'Бог', en: 'God'),
      (ru: 'свет', en: 'light'),
      (ru: 'любовь', en: 'love'),
      (ru: 'мир', en: 'peace'),
      (ru: 'слово', en: 'word'),
    ];
    for (final f in fallbackGlossary) {
      if (items.length >= targetCount) break;
      if (usedTargets.add(f.ru.toLowerCase())) {
        items.add(
          MatchPairItem(
            id: 'm_fb_${items.length}',
            bridgeText: f.en,
            targetText: f.ru,
          ),
        );
      }
    }

    final shuffled = List<MatchPairItem>.from(items)..shuffle(_random);
    return MatchingPairsExercise(
      id: 'match_${focusVerses.first.verseId}',
      versePair: focusVerses.first,
      pairs: items,
      shuffledTargets: shuffled,
      hintText: '${items.length} pairs from this lesson',
    );
  }

  ListeningExercise _buildListening({
    required ParallelVersePair pair,
    required List<ParallelVersePair> chapterPool,
    required int unitNumber,
  }) {
    final choiceCount = unitNumber <= 2 ? 3 : 4;
    final distractors = chapterPool
        .where((v) => v.verseId != pair.verseId && v.bridgeText.isNotEmpty)
        .map((v) => v.bridgeText)
        .toSet()
        .toList()
      ..shuffle(_random);

    const fallbackMeanings = [
      'God is love',
      'Always rejoice',
      'Let there be light',
      'Trust in the Lord with all your heart',
    ];
    final options = <String>[
      pair.bridgeText,
      ...distractors.take(choiceCount - 1),
    ];
    for (final f in fallbackMeanings) {
      if (options.length >= choiceCount) break;
      if (!options.contains(f)) options.add(f);
    }
    options.shuffle(_random);

    return ListeningExercise(
      id: 'lst_${pair.verseId}',
      versePair: pair,
      audioText: pair.targetText,
      expectedBridgeText: pair.bridgeText,
      expectedTargetWords: PunctuationAwareTokenizer.tokenize(pair.targetText),
      wordBankChips: const [],
      bridgeOptions: options,
      useChipAssembly: false,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  ScrollScrambleExercise _buildScrollScramble({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<ParallelVersePair> focusVerses,
  }) {
    String? chosenWord;
    String? chosenGloss;

    for (final v in [pair, ...focusVerses]) {
      for (final tok in PunctuationAwareTokenizer.tokenize(v.targetText)) {
        final clean = PunctuationAwareTokenizer.cleanForLookup(tok);
        if (clean.length >= 3 && clean.length <= 7 && !clean.contains('-')) {
          final gloss = helper.quickGloss(clean);
          if (gloss != null) {
            chosenWord = clean;
            chosenGloss = gloss;
            break;
          }
          chosenWord ??= clean;
        }
      }
      if (chosenGloss != null) break;
    }

    final word = (chosenWord ?? 'свет').toLowerCase();
    final letters = word.split('')..shuffle(_random);
    return ScrollScrambleExercise(
      id: 'scr_${pair.verseId}',
      versePair: pair,
      targetWord: word,
      englishHint: chosenGloss ?? pair.bridgeText,
      scrambledLetters: letters,
      hintText: 'Tap the Cyrillic letters in order',
    );
  }

  VerseDetectiveExercise _buildVerseDetective({
    required ParallelVersePair pair,
    required List<String> vocabPool,
  }) {
    final tokens = PunctuationAwareTokenizer.tokenize(pair.targetText);
    final candidates = <int>[];
    for (var i = 0; i < tokens.length; i++) {
      final clean = PunctuationAwareTokenizer.cleanForLookup(tokens[i]);
      if (clean.length >= 4) candidates.add(i);
    }
    final imposterIndex = candidates.isNotEmpty
        ? candidates[_random.nextInt(candidates.length)]
        : 0;
    final originalToken =
        tokens.isNotEmpty ? tokens[imposterIndex] : pair.targetText;
    final correctClean = PunctuationAwareTokenizer.cleanForLookup(originalToken);

    const imposterPool = [
      'камень',
      'дорога',
      'город',
      'ветер',
      'рыба',
      'дерево',
    ];
    final imposters = imposterPool
        .where((w) => w.toLowerCase() != correctClean.toLowerCase())
        .toList()
      ..shuffle(_random);
    final brokenTokens = List<String>.from(tokens);
    if (brokenTokens.isNotEmpty) {
      brokenTokens[imposterIndex] = imposters.first;
    }

    final repairs = <String>[
      correctClean,
      imposters[0],
      imposters[1],
    ]..shuffle(_random);

    return VerseDetectiveExercise(
      id: 'det_${pair.verseId}',
      versePair: pair,
      englishVerse: pair.bridgeText,
      tokens: brokenTokens,
      imposterIndex: imposterIndex,
      correctWord: correctClean,
      repairOptions: repairs,
      hintText: 'Spot the word that does not belong, then replace it',
    );
  }

  List<String> _collectVocabulary(
    List<ParallelVersePair> pool,
    ScriptHelper helper,
  ) {
    final words = <String>{};
    for (final v in pool) {
      for (final tok in PunctuationAwareTokenizer.tokenize(v.targetText)) {
        final clean = PunctuationAwareTokenizer.cleanForLookup(tok);
        if (clean.length >= 3) words.add(clean);
      }
    }
    return words.toList(growable: false);
  }
}
