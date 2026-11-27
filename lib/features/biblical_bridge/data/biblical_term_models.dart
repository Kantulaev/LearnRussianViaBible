import 'package:flutter/foundation.dart';

import '../../../core/language/word_analysis_result.dart';

enum BiblicalTermCategory {
  person,
  place,
  concept;

  static BiblicalTermCategory fromString(String value) {
    return switch (value.toLowerCase()) {
      'person' => BiblicalTermCategory.person,
      'place' => BiblicalTermCategory.place,
      _ => BiblicalTermCategory.concept,
    };
  }
}

/// Entry aligned with `assets/data/biblical_terms_bridge.json`.
@immutable
class BiblicalTermEntry {
  const BiblicalTermEntry({
    required this.id,
    required this.category,
    required this.russianLemma,
    required this.russianStressed,
    required this.russianStems,
    required this.englishEquivalent,
    required this.transliteration,
    required this.shortNote,
  });

  final String id;
  final BiblicalTermCategory category;
  final String russianLemma;
  final String russianStressed;
  final List<String> russianStems;
  final String englishEquivalent;
  final String transliteration;
  final String shortNote;

  factory BiblicalTermEntry.fromJson(Map<String, dynamic> json) {
    return BiblicalTermEntry(
      id: (json['id'] ?? '').toString(),
      category: BiblicalTermCategory.fromString(
        (json['category'] ?? 'concept').toString(),
      ),
      russianLemma: (json['russianLemma'] ?? '').toString(),
      russianStressed: (json['russianStressed'] ?? '').toString(),
      russianStems: (json['russianStems'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      englishEquivalent: (json['englishEquivalent'] ?? '').toString(),
      transliteration: (json['transliteration'] ?? '').toString(),
      shortNote: (json['shortNote'] ?? '').toString(),
    );
  }

  WordBiblicalInsight toInsight() => WordBiblicalInsight(
        id: id,
        category: category.name,
        russianStressed: russianStressed,
        englishEquivalent: englishEquivalent,
        transliteration: transliteration,
        shortNote: shortNote,
      );
}
