import '../../../core/language/russian_stemmer.dart';
import '../../../core/language/russian_tokenizer.dart';
import '../../../core/language/word_analysis_result.dart';
import 'grammar_models.dart';

/// Two-tier offline Russian Grammar X-Ray analyzer:
/// - Tier 1: Curated exact word-level annotations when supplied for a verse.
/// - Tier 2: Rule-based heuristic analyzer checking prepositions, noun/adj
///   endings, and verb prefixes/suffixes (marked with `isEstimated: true`).
class GrammarAnalyzerService {
  const GrammarAnalyzerService();

  static const Set<String> _genitivePreps = {
    'из', 'от', 'до', 'без', 'для', 'у', 'ради', 'около', 'после', 'против',
  };
  static const Set<String> _dativePreps = {'к', 'ко', 'по', 'благодаря'};
  static const Set<String> _instrumentalPreps = {
    'с', 'со', 'над', 'под', 'перед', 'между', 'за',
  };
  static const Set<String> _prepositionalPreps = {
    'в', 'во', 'на', 'о', 'об', 'обо', 'при',
  };
  static const Set<String> _accusativePreps = {
    'через', 'сквозь', 'про', 'под',
  };

  static const Set<String> _stopWords = {
    'и', 'а', 'но', 'да', 'или', 'что', 'как', 'же', 'ли', 'бы', 'не', 'ни',
    'то', 'это', 'вот', 'вон', 'уже', 'еще', 'ещё', 'так', 'там', 'тут',
    'в', 'во', 'на', 'с', 'со', 'к', 'ко', 'о', 'об', 'обо', 'у', 'из', 'от',
    'до', 'без', 'для', 'по', 'при', 'над', 'под', 'за', 'про', 'через',
  };

  static const List<String> _perfectivePrefixes = [
    'со', 'с', 'по', 'про', 'при', 'у', 'вы', 'за', 'на', 'от', 'под', 'пере',
    'раз', 'рас', 'воз', 'вос', 'из', 'ис',
  ];

  static const Map<String, VerbAspect> _knownVerbs = {
    'сотворил': VerbAspect.perfective,
    'создал': VerbAspect.perfective,
    'сказал': VerbAspect.perfective,
    'увидел': VerbAspect.perfective,
    'отделил': VerbAspect.perfective,
    'назвал': VerbAspect.perfective,
    'благословил': VerbAspect.perfective,
    'дал': VerbAspect.perfective,
    'послал': VerbAspect.perfective,
    'пришел': VerbAspect.perfective,
    'стал': VerbAspect.perfective,
    'была': VerbAspect.imperfective,
    'было': VerbAspect.imperfective,
    'был': VerbAspect.imperfective,
    'были': VerbAspect.imperfective,
    'носился': VerbAspect.imperfective,
    'витал': VerbAspect.imperfective,
    'говорил': VerbAspect.imperfective,
    'творил': VerbAspect.imperfective,
    'светит': VerbAspect.imperfective,
    'любит': VerbAspect.imperfective,
    'живет': VerbAspect.imperfective,
  };

  /// Analyzes all word tokens in [russianText], keyed by `wordIndex`.
  /// Optional [curatedTags] (Tier 1) override Tier 2 heuristics for matched indices.
  Map<int, WordGrammarTag> analyzeVerse(
    String russianText, {
    Map<int, WordGrammarTag>? curatedTags,
  }) {
    final words = RussianTokenizer.tokenizeWords(russianText);
    final result = <int, WordGrammarTag>{};

    for (var i = 0; i < words.length; i++) {
      final token = words[i];
      final curated = curatedTags?[token.wordIndex];
      if (curated != null) {
        result[token.wordIndex] = curated;
        continue;
      }

      final prevWord = i > 0 ? words[i - 1].normalized : null;
      final tag = _analyzeTokenHeuristic(token, prevWord);
      if (tag != null) {
        result[token.wordIndex] = tag;
      }
    }
    return result;
  }

  /// Converts a [WordGrammarTag] into a [WordGrammarInsight] for popovers.
  WordGrammarInsight? toInsight(WordGrammarTag? tag) {
    if (tag == null || !tag.hasHighlight) return null;
    if (tag.russianCase != null) {
      final c = tag.russianCase!;
      return WordGrammarInsight(
        label: '${c.englishName} Case',
        shortCode: c.shortCode,
        explanation: tag.reason,
        lemma: tag.lemma,
        isEstimated: tag.isEstimated,
        isVerb: false,
      );
    }
    final v = tag.verbAspect!;
    return WordGrammarInsight(
      label: '${v.englishName} Verb',
      shortCode: v.badge,
      explanation: '${v.explanation} ${tag.reason}'.trim(),
      lemma: tag.lemma,
      isEstimated: tag.isEstimated,
      isVerb: true,
    );
  }

  WordGrammarTag? _analyzeTokenHeuristic(VerseToken token, String? prevWord) {
    final w = token.normalized;
    if (w.length < 3 || _stopWords.contains(w)) return null;

    // 1. Check verb first (known list or clear verb suffix)
    final knownAspect = _knownVerbs[w];
    if (knownAspect != null) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        verbAspect: knownAspect,
        reason: 'Recognized ${knownAspect.englishName.toLowerCase()} verb form.',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    if (_looksLikeVerb(w)) {
      final aspect = _guessVerbAspect(w);
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        verbAspect: aspect,
        reason: aspect == VerbAspect.perfective
            ? 'Perfective prefix/ending pattern.'
            : 'Imperfective verb stem pattern.',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    // 2. Preposition-governed case detection
    if (prevWord != null) {
      if (_prepositionalPreps.contains(prevWord)) {
        if (w.endsWith('е') || w.endsWith('и') || w.endsWith('ах') || w.endsWith('ях')) {
          return WordGrammarTag(
            wordIndex: token.wordIndex,
            russianCase: RussianCase.prepositional,
            reason: 'Governed by preposition "$prevWord" + locative ending.',
            lemma: RussianStemmer.stem(w),
            isEstimated: true,
          );
        }
        if (prevWord == 'в' || prevWord == 'во' || prevWord == 'на') {
          if (w.endsWith('у') || w.endsWith('ю') || w.endsWith('о') || w.endsWith('ь')) {
            return WordGrammarTag(
              wordIndex: token.wordIndex,
              russianCase: RussianCase.accusative,
              reason: 'Direction/motion with "$prevWord" (Accusative).',
              lemma: RussianStemmer.stem(w),
              isEstimated: true,
            );
          }
        }
      }

      if (_dativePreps.contains(prevWord)) {
        return WordGrammarTag(
          wordIndex: token.wordIndex,
          russianCase: RussianCase.dative,
          reason: 'Governed by dative preposition "$prevWord".',
          lemma: RussianStemmer.stem(w),
          isEstimated: true,
        );
      }

      if (_instrumentalPreps.contains(prevWord) &&
          (w.endsWith('ом') ||
              w.endsWith('ем') ||
              w.endsWith('ой') ||
              w.endsWith('ей') ||
              w.endsWith('ою') ||
              w.endsWith('ею') ||
              w.endsWith('ами') ||
              w.endsWith('ями'))) {
        return WordGrammarTag(
          wordIndex: token.wordIndex,
          russianCase: RussianCase.instrumental,
          reason: 'Governed by preposition "$prevWord" + instrumental ending.',
          lemma: RussianStemmer.stem(w),
          isEstimated: true,
        );
      }

      if (_genitivePreps.contains(prevWord)) {
        return WordGrammarTag(
          wordIndex: token.wordIndex,
          russianCase: RussianCase.genitive,
          reason: 'Governed by genitive preposition "$prevWord".',
          lemma: RussianStemmer.stem(w),
          isEstimated: true,
        );
      }

      if (_accusativePreps.contains(prevWord)) {
        return WordGrammarTag(
          wordIndex: token.wordIndex,
          russianCase: RussianCase.accusative,
          reason: 'Governed by accusative preposition "$prevWord".',
          lemma: RussianStemmer.stem(w),
          isEstimated: true,
        );
      }
    }

    // 3. Pure ending heuristics (when no preposition precedes)
    if (w.endsWith('ом') ||
        w.endsWith('ем') ||
        w.endsWith('ою') ||
        w.endsWith('ею') ||
        w.endsWith('ами') ||
        w.endsWith('ями')) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        russianCase: RussianCase.instrumental,
        reason: 'Instrumental ending (-ом/-ем/-ою/-ами).',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    if (w.endsWith('ую') || w.endsWith('юю')) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        russianCase: RussianCase.accusative,
        reason: 'Feminine accusative ending (-ую/-юю).',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    if (w.endsWith('ов') || w.endsWith('ев') || w.endsWith('ого') || w.endsWith('его')) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        russianCase: RussianCase.genitive,
        reason: 'Genitive ending (-ов/-ев/-ого/-его).',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    if (w.endsWith('ому') || w.endsWith('ему') || w.endsWith('ам') || w.endsWith('ям')) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        russianCase: RussianCase.dative,
        reason: 'Dative ending (-ому/-ему/-ам/-ям).',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    // Default nominative for capitalized proper nouns or base dictionary-like nouns
    if (token.cleanWord.isNotEmpty &&
        token.cleanWord[0] == token.cleanWord[0].toUpperCase() &&
        token.wordIndex > 0) {
      return WordGrammarTag(
        wordIndex: token.wordIndex,
        russianCase: RussianCase.nominative,
        reason: 'Subject / proper noun base form.',
        lemma: RussianStemmer.stem(w),
        isEstimated: true,
      );
    }

    return null;
  }

  bool _looksLikeVerb(String w) {
    const suffixes = [
      'ть', 'ться', 'ал', 'ала', 'али', 'ало', 'ил', 'ила', 'или', 'ило',
      'ел', 'ела', 'ели', 'ело', 'ет', 'ит', 'ут', 'ют', 'ат', 'ят',
      'ешь', 'ишь', 'ете', 'ите',
    ];
    if (w.length < 4) return false;
    for (final s in suffixes) {
      if (w.endsWith(s)) return true;
    }
    return false;
  }

  VerbAspect _guessVerbAspect(String w) {
    if (w.contains('ива') || w.contains('ыва') || w.contains('ева')) {
      return VerbAspect.imperfective;
    }
    for (final prefix in _perfectivePrefixes) {
      if (w.startsWith(prefix) && w.length - prefix.length >= 4) {
        return VerbAspect.perfective;
      }
    }
    return VerbAspect.imperfective;
  }
}
