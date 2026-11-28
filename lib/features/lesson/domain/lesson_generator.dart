import 'dart:math' as math;

import '../../../core/language/russian_tokenizer.dart';
import '../../../core/language/script_helper.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../learning_path/data/progression_models.dart';
import '../data/lesson_models.dart';

/// Builds varied cohesive lessons & multi-round mastery sessions where **no
/// exercise type repeats** inside any single round and **commas/punctuation stay
/// directly attached to words**.
class LessonGenerator {
  LessonGenerator({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;

  /// Generates a round-specific, non-random 4-exercise session focused
  /// exclusively on this node's exact 3 verses (`v1, v2, v3`):
  /// - Round 1: Discovery (`v1`), Matching (`v1..v3`), Listening (`v1`), True/False Blitz (`v2/v3`)
  /// - Round 2: Listening (`v2`), Cloze (`v1`), Word Bank (`v3`, 1 distractor), Matching (remaining words)
  /// - Round 3: Word Bank (`v1`), Cloze (`v2`), Listening (`v3`), Scroll Scramble (U1–2) or Verse Detective (U3–10, `v2`)
  /// - Round 4: Word Bank (`v2`, 2 distractors), Verse Detective (`v1`), Cloze (`v3`, 4 choices), Vanishing Echo (`v1/v3`)
  /// - Round 5: Vanishing Echo (`v2`), Word Bank (`v3`, clause chunk >15w), Verse Detective (`v1`), Audio-Only Listening (`v2`)
  List<LessonExercise> generateLessonForRound({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    required int unitNumber,
    required int roundNumber,
    int totalRounds = 3,
  }) {
    if (focusVerses.isEmpty) return const [];

    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    // Keep distractor mining tightly within this node's 3 verses first,
    // falling back to chapterPool only if focusVerses is too small.
    final nodePool = focusVerses.length >= 2 ? focusVerses : chapterPool;
    final vocabPool = _collectVocabulary(nodePool);
    final usedTypes = <ExerciseType>{};
    final exercises = <LessonExercise>[];

    void addUnique(LessonExercise ex) {
      if (usedTypes.add(ex.type)) {
        exercises.add(ex);
      }
    }

    ParallelVersePair v(int index) => focusVerses[index % focusVerses.length];
    final clampedRound = roundNumber.clamp(1, math.max(5, totalRounds));

    switch (clampedRound) {
      case 1:
        addUnique(
          VerseDiscoveryExercise(
            id: 'r1_disc_${v(0).verseId}',
            versePair: v(0),
            hintText:
                '${v(0).bookId} ${v(0).chapterNumber}:${v(0).verseNumber}',
          ),
        );
        addUnique(
          _buildMatchingPairs(
            focusVerses: focusVerses,
            chapterPool: nodePool,
            helper: helper,
            unitNumber: unitNumber,
            skipMatches: 0,
            idPrefix: 'r1_match',
          ),
        );
        addUnique(
          _buildListening(
            pair: v(0),
            chapterPool: nodePool,
            unitNumber: unitNumber,
            idPrefix: 'r1_lst',
          ),
        );
        final blitzTarget = focusVerses.length > 1 ? v(1) : v(0);
        addUnique(
          _buildTrueFalseBlitz(
            pair: blitzTarget,
            nodeVerses: focusVerses,
            idPrefix: 'r1_tf',
          ),
        );
      case 2:
        addUnique(
          _buildListening(
            pair: v(1),
            chapterPool: nodePool,
            unitNumber: unitNumber,
            idPrefix: 'r2_lst',
          ),
        );
        addUnique(
          _buildCloze(
            pair: v(0),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            idPrefix: 'r2_clz',
          ),
        );
        addUnique(
          _buildWordBank(
            pair: v(2),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            distractorLimitOverride: 1,
            idPrefix: 'r2_wb',
          ),
        );
        addUnique(
          _buildMatchingPairs(
            focusVerses: focusVerses,
            chapterPool: nodePool,
            helper: helper,
            unitNumber: unitNumber,
            skipMatches: 3,
            idPrefix: 'r2_match',
          ),
        );
      case 3:
        addUnique(
          _buildWordBank(
            pair: v(0),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            distractorLimitOverride: unitNumber <= 2 ? 1 : 2,
            idPrefix: 'r3_wb',
          ),
        );
        addUnique(
          _buildCloze(
            pair: v(1),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            choiceCountOverride: unitNumber <= 2 ? 3 : 4,
            idPrefix: 'r3_clz',
          ),
        );
        addUnique(
          _buildListening(
            pair: v(2),
            chapterPool: nodePool,
            unitNumber: unitNumber,
            idPrefix: 'r3_lst',
          ),
        );
        if (unitNumber <= 2) {
          addUnique(
            _buildScrollScramble(
              pair: v(1),
              helper: helper,
              focusVerses: focusVerses,
              idPrefix: 'r3_scr',
            ),
          );
        } else {
          addUnique(
            _buildVerseDetective(
              pair: v(1),
              vocabPool: vocabPool,
              idPrefix: 'r3_det',
            ),
          );
        }
      case 4:
        addUnique(
          _buildWordBank(
            pair: v(1),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            distractorLimitOverride: 2,
            idPrefix: 'r4_wb',
          ),
        );
        addUnique(
          _buildVerseDetective(
            pair: v(0),
            vocabPool: vocabPool,
            idPrefix: 'r4_det',
          ),
        );
        addUnique(
          _buildCloze(
            pair: v(2),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            choiceCountOverride: 4,
            idPrefix: 'r4_clz',
          ),
        );
        addUnique(
          _buildVanishingEcho(
            pair: v(2),
            vocabPool: vocabPool,
            distractorLimit: 2,
            idPrefix: 'r4_echo',
          ),
        );
      default: // Round 5 Mastery Finale
        addUnique(
          _buildVanishingEcho(
            pair: v(1),
            vocabPool: vocabPool,
            distractorLimit: 2,
            idPrefix: 'r5_echo',
          ),
        );
        addUnique(
          _buildWordBank(
            pair: v(2),
            vocabPool: vocabPool,
            unitNumber: unitNumber,
            distractorLimitOverride: 2,
            idPrefix: 'r5_wb',
          ),
        );
        addUnique(
          _buildVerseDetective(
            pair: v(0),
            vocabPool: vocabPool,
            idPrefix: 'r5_det',
          ),
        );
        addUnique(
          _buildListening(
            pair: v(1),
            chapterPool: nodePool,
            unitNumber: unitNumber,
            vocabPool: vocabPool,
            useChipAssembly: true,
            hideEnglishUntilAnswered: true,
            idPrefix: 'r5_lst',
          ),
        );
    }

    return exercises;
  }

  /// Generates a standard 5–6 step sequence (used by chapter drills/reader) or
  /// delegates to [generateLessonForRound] when [roundNumber] is explicitly provided.
  List<LessonExercise> generateLesson({
    required List<ParallelVersePair> focusVerses,
    required List<ParallelVersePair> chapterPool,
    required String targetLanguageCode,
    int unitNumber = 1,
    int maxSteps = 6,
    int? roundNumber,
    int totalRounds = 3,
  }) {
    if (roundNumber != null) {
      return generateLessonForRound(
        focusVerses: focusVerses,
        chapterPool: chapterPool,
        targetLanguageCode: targetLanguageCode,
        unitNumber: unitNumber,
        roundNumber: roundNumber,
        totalRounds: totalRounds,
      );
    }
    if (focusVerses.isEmpty) return const [];

    final helper = ScriptHelperRegistry.forLanguage(targetLanguageCode);
    final vocabPool = _collectVocabulary(chapterPool);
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

    // Step 3: Listening Choice
    addUnique(
      _buildListening(
        pair: verseAt(1),
        chapterPool: chapterPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 4: Cloze Blank (preserving adjacent commas)
    addUnique(
      _buildCloze(
        pair: verseAt(2),
        vocabPool: vocabPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 5: Word Bank Assembly
    addUnique(
      _buildWordBank(
        pair: verseAt(3),
        vocabPool: vocabPool,
        unitNumber: unitNumber,
      ),
    );
    if (exercises.length >= maxSteps) return exercises;

    // Step 6: Finale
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
    final vocab = _collectVocabulary(pool);

    return [
      for (var i = 0; i < pool.length; i++)
        i.isEven
            ? _buildWordBank(
                pair: pool[i],
                vocabPool: vocab,
                unitNumber: 2,
              )
            : _buildCloze(
                pair: pool[i],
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
    final vocab = _collectVocabulary(chapterPool);
    return _buildWordBank(
      pair: failed.versePair,
      vocabPool: vocab,
      unitNumber: 1,
      idPrefix: 'review_${failed.id}',
    );
  }

  /// Tokenizes with [PunctuationAwareTokenizer] and splits > 15 word verses
  /// cleanly at a comma/semicolon boundary while keeping punctuation glued.
  List<String> _chunkCommaTokens(String text) {
    final tokens = PunctuationAwareTokenizer.tokenize(text);
    if (tokens.length <= 15) return tokens;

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
    return tokens.sublist(0, cutIdx);
  }

  List<String> _pickDistractors({
    required List<String> tokens,
    required List<String> vocabPool,
    required int limit,
  }) {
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
        if (distractors.length >= limit) break;
      }
    }
    return distractors;
  }

  WordBankExercise _buildWordBank({
    required ParallelVersePair pair,
    required List<String> vocabPool,
    required int unitNumber,
    int? distractorLimitOverride,
    String idPrefix = 'wb',
  }) {
    final tokens = _chunkCommaTokens(pair.targetText);
    final expectedText = tokens.join(' ');
    final distractorLimit = distractorLimitOverride ??
        (unitNumber <= 2 ? 2 : (unitNumber <= 4 ? 2 : 3));
    final distractors = _pickDistractors(
      tokens: tokens,
      vocabPool: vocabPool,
      limit: distractorLimit,
    );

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

  VanishingEchoExercise _buildVanishingEcho({
    required ParallelVersePair pair,
    required List<String> vocabPool,
    int distractorLimit = 2,
    String idPrefix = 'echo',
  }) {
    final tokens = _chunkCommaTokens(pair.targetText);
    final expectedText = tokens.join(' ');
    final distractors = _pickDistractors(
      tokens: tokens,
      vocabPool: vocabPool,
      limit: distractorLimit,
    );
    final chips = <String>[...tokens, ...distractors]..shuffle(_random);

    return VanishingEchoExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      expectedTargetWords: tokens,
      expectedTargetText: expectedText,
      bankChips: chips,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  ClozeExercise _buildCloze({
    required ParallelVersePair pair,
    required List<String> vocabPool,
    required int unitNumber,
    int? choiceCountOverride,
    String idPrefix = 'clz',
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
    final suffix = rawMissing.length > cleanMissing.length &&
            !rawMissing.startsWith('«')
        ? rawMissing.substring(cleanMissing.length)
        : '';

    final maskedTokens = List<String>.from(tokens);
    if (maskedTokens.isNotEmpty) {
      maskedTokens[maskIdx] = '_____$suffix';
    }

    final choiceCount = choiceCountOverride ?? (unitNumber <= 2 ? 3 : 4);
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
      id: '${idPrefix}_${pair.verseId}',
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
    int skipMatches = 0,
    String idPrefix = 'match',
  }) {
    final targetCount = unitNumber <= 2 ? 4 : 5;
    final discovered = <MatchPairItem>[];
    final usedTargets = <String>{};
    final pool = [...focusVerses, ...chapterPool];

    for (final v in pool) {
      for (final tok in PunctuationAwareTokenizer.tokenize(v.targetText)) {
        final clean = PunctuationAwareTokenizer.cleanForLookup(tok);
        final gloss = helper.quickGloss(clean);
        if (gloss != null &&
            gloss.isNotEmpty &&
            usedTargets.add(clean.toLowerCase())) {
          discovered.add(
            MatchPairItem(
              id: 'm_${discovered.length}_${clean.toLowerCase()}',
              bridgeText: gloss,
              targetText: clean,
            ),
          );
        }
      }
    }

    final items = <MatchPairItem>[];
    if (discovered.length > skipMatches) {
      items.addAll(discovered.skip(skipMatches).take(targetCount));
    }
    // If skipping leaves fewer than targetCount, fill from unused vocab tokens
    // in this node first before falling back to starter glossary pairs.
    for (final v in focusVerses) {
      if (items.length >= targetCount) break;
      for (final tok in PunctuationAwareTokenizer.tokenize(v.targetText)) {
        final clean = PunctuationAwareTokenizer.cleanForLookup(tok);
        final gloss = helper.quickGloss(clean);
        if (clean.length >= 3 &&
            gloss != null &&
            items.every((e) => e.targetText.toLowerCase() != clean.toLowerCase())) {
          items.add(
            MatchPairItem(
              id: 'm_extra_${items.length}_${clean.toLowerCase()}',
              bridgeText: gloss,
              targetText: clean,
            ),
          );
          if (items.length >= targetCount) break;
        }
      }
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
      if (items.every((e) => e.targetText.toLowerCase() != f.ru.toLowerCase())) {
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
      id: '${idPrefix}_${focusVerses.first.verseId}',
      versePair: focusVerses.first,
      pairs: items,
      shuffledTargets: shuffled,
      hintText: '${items.length} pairs from this node',
    );
  }

  ListeningExercise _buildListening({
    required ParallelVersePair pair,
    required List<ParallelVersePair> chapterPool,
    required int unitNumber,
    List<String> vocabPool = const [],
    bool useChipAssembly = false,
    bool hideEnglishUntilAnswered = false,
    String idPrefix = 'lst',
  }) {
    if (useChipAssembly) {
      final tokens = _chunkCommaTokens(pair.targetText);
      final distractors = _pickDistractors(
        tokens: tokens,
        vocabPool: vocabPool,
        limit: 2,
      );
      final chips = <String>[...tokens, ...distractors]..shuffle(_random);
      return ListeningExercise(
        id: '${idPrefix}_${pair.verseId}',
        versePair: pair,
        audioText: tokens.join(' '),
        expectedBridgeText: pair.bridgeText,
        expectedTargetWords: tokens,
        wordBankChips: chips,
        bridgeOptions: const [],
        useChipAssembly: true,
        hideEnglishUntilAnswered: hideEnglishUntilAnswered,
        hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
      );
    }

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
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      audioText: pair.targetText,
      expectedBridgeText: pair.bridgeText,
      expectedTargetWords: PunctuationAwareTokenizer.tokenize(pair.targetText),
      wordBankChips: const [],
      bridgeOptions: options,
      useChipAssembly: false,
      hideEnglishUntilAnswered: hideEnglishUntilAnswered,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  TrueFalseBlitzExercise _buildTrueFalseBlitz({
    required ParallelVersePair pair,
    required List<ParallelVersePair> nodeVerses,
    String idPrefix = 'tf',
  }) {
    final others = nodeVerses
        .where((v) => v.verseId != pair.verseId && v.bridgeText != pair.bridgeText)
        .toList();
    final isTrueMatch = others.isEmpty ? true : _random.nextBool();
    final shownEnglish = isTrueMatch
        ? pair.bridgeText
        : others[_random.nextInt(others.length)].bridgeText;

    return TrueFalseBlitzExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      shownEnglishText: shownEnglish,
      isTrueMatch: isTrueMatch,
      hintText: '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
    );
  }

  ScrollScrambleExercise _buildScrollScramble({
    required ParallelVersePair pair,
    required ScriptHelper helper,
    required List<ParallelVersePair> focusVerses,
    String idPrefix = 'scr',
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
      id: '${idPrefix}_${pair.verseId}',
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
    String idPrefix = 'det',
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
    final trailingPunct = originalToken.length > correctClean.length &&
            !originalToken.startsWith('«')
        ? originalToken.substring(correctClean.length)
        : '';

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
      brokenTokens[imposterIndex] = '${imposters.first}$trailingPunct';
    }

    final repairs = <String>[
      correctClean,
      imposters[0],
      imposters[1],
    ]..shuffle(_random);

    return VerseDetectiveExercise(
      id: '${idPrefix}_${pair.verseId}',
      versePair: pair,
      englishVerse: pair.bridgeText,
      tokens: brokenTokens,
      imposterIndex: imposterIndex,
      correctWord: correctClean,
      repairOptions: repairs,
      hintText: 'Spot the word that does not belong, then replace it',
    );
  }

  List<String> _collectVocabulary(List<ParallelVersePair> pool) {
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
