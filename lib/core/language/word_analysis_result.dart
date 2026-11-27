import 'package:flutter/foundation.dart';

/// Compact grammar insight attached to a tapped word.
@immutable
class WordGrammarInsight {
  const WordGrammarInsight({
    required this.label,
    required this.shortCode,
    required this.explanation,
    this.lemma,
    this.isEstimated = true,
    this.isVerb = false,
  });

  final String label;
  final String shortCode;
  final String explanation;
  final String? lemma;
  final bool isEstimated;
  final bool isVerb;
}

/// Compact biblical bridge insight attached to a tapped word.
@immutable
class WordBiblicalInsight {
  const WordBiblicalInsight({
    required this.id,
    required this.category,
    required this.russianStressed,
    required this.englishEquivalent,
    required this.transliteration,
    required this.shortNote,
  });

  final String id;
  final String category;
  final String russianStressed;
  final String englishEquivalent;
  final String transliteration;
  final String shortNote;
}

/// Compact root family insight attached to a tapped word.
@immutable
class WordRootInsight {
  const WordRootInsight({
    required this.rootId,
    required this.rootDisplay,
    required this.coreMeaning,
    required this.memberCount,
  });

  final String rootId;
  final String rootDisplay;
  final String coreMeaning;
  final int memberCount;
}

/// Unified word analysis payload combining stress, transliteration, stem,
/// grammar tags, root family, and biblical term match so every tap-on-word
/// popover across the app displays rich, consistent insights.
@immutable
class WordAnalysisResult {
  const WordAnalysisResult({
    required this.rawWord,
    required this.normalized,
    required this.stem,
    required this.stressedForm,
    required this.transliteration,
    this.quickGloss,
    this.grammar,
    this.biblicalTerm,
    this.rootFamily,
  });

  final String rawWord;
  final String normalized;
  final String stem;
  final String stressedForm;
  final String transliteration;
  final String? quickGloss;
  final WordGrammarInsight? grammar;
  final WordBiblicalInsight? biblicalTerm;
  final WordRootInsight? rootFamily;
}
