import 'package:material_ui/material_ui.dart';

/// Six Russian grammatical cases used by Grammar X-Ray.
enum RussianCase {
  nominative(
    shortCode: 'NOM',
    englishName: 'Nominative',
    coreFunction: 'Subject of the sentence or predicate noun (who / what?).',
    colorLight: Color(0xFF0284C7),
    colorDark: Color(0xFF38BDF8),
  ),
  genitive(
    shortCode: 'GEN',
    englishName: 'Genitive',
    coreFunction: 'Possession ("of"), absence, or after из / от / до / без / у.',
    colorLight: Color(0xFFD97706),
    colorDark: Color(0xFFFBBF24),
  ),
  dative(
    shortCode: 'DAT',
    englishName: 'Dative',
    coreFunction: 'Indirect recipient ("to / for") or after к / по.',
    colorLight: Color(0xFF059669),
    colorDark: Color(0xFF34D399),
  ),
  accusative(
    shortCode: 'ACC',
    englishName: 'Accusative',
    coreFunction: 'Direct object of an action, or motion into (в / на + destination).',
    colorLight: Color(0xFF7C3AED),
    colorDark: Color(0xFFA78BFA),
  ),
  instrumental(
    shortCode: 'INS',
    englishName: 'Instrumental',
    coreFunction: 'Means or accompaniment ("with / by"), or after с / над / под / между.',
    colorLight: Color(0xFFE11D48),
    colorDark: Color(0xFFFB7185),
  ),
  prepositional(
    shortCode: 'PRP',
    englishName: 'Prepositional',
    coreFunction: 'Static location or topic ("in / on / about") after в / на / о / при.',
    colorLight: Color(0xFF0D9488),
    colorDark: Color(0xFF2DD4BF),
  );

  const RussianCase({
    required this.shortCode,
    required this.englishName,
    required this.coreFunction,
    required this.colorLight,
    required this.colorDark,
  });

  final String shortCode;
  final String englishName;
  final String coreFunction;
  final Color colorLight;
  final Color colorDark;

  Color colorForBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? colorDark : colorLight;
}

/// Russian verb aspect used by Grammar X-Ray.
enum VerbAspect {
  perfective(
    badge: 'PF',
    englishName: 'Perfective',
    explanation: 'Completed, single, or result-focused action.',
  ),
  imperfective(
    badge: 'IPF',
    englishName: 'Imperfective',
    explanation: 'Ongoing, repeated, or habitual action.',
  );

  const VerbAspect({
    required this.badge,
    required this.englishName,
    required this.explanation,
  });

  final String badge;
  final String englishName;
  final String explanation;
}

/// Word-level grammatical annotation produced by [GrammarAnalyzerService].
@immutable
class WordGrammarTag {
  const WordGrammarTag({
    required this.wordIndex,
    this.russianCase,
    this.verbAspect,
    required this.reason,
    this.lemma,
    this.isEstimated = true,
  });

  final int wordIndex;
  final RussianCase? russianCase;
  final VerbAspect? verbAspect;
  final String reason;
  final String? lemma;
  final bool isEstimated;

  bool get hasHighlight => russianCase != null || verbAspect != null;
}
