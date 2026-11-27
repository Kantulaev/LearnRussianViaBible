import 'package:flutter/foundation.dart';

import '../../../core/language/word_analysis_result.dart';

/// Derived word inside a [RussianRootEntry], aligned with `assets/data/russian_roots.json`.
@immutable
class RootFamilyMember {
  const RootFamilyMember({
    required this.word,
    required this.stressed,
    required this.partOfSpeech,
    required this.transliteration,
    required this.englishMeaning,
    required this.morphemeBreakdown,
  });

  final String word;
  final String stressed;
  final String partOfSpeech;
  final String transliteration;
  final String englishMeaning;
  final String morphemeBreakdown;

  factory RootFamilyMember.fromJson(Map<String, dynamic> json) {
    return RootFamilyMember(
      word: (json['word'] ?? '').toString(),
      stressed: (json['stressed'] ?? '').toString(),
      partOfSpeech: (json['partOfSpeech'] ?? '').toString(),
      transliteration: (json['transliteration'] ?? '').toString(),
      englishMeaning: (json['englishMeaning'] ?? '').toString(),
      morphemeBreakdown: (json['morphemeBreakdown'] ?? '').toString(),
    );
  }
}

/// Russian root family aligned with `assets/data/russian_roots.json`.
@immutable
class RussianRootEntry {
  const RussianRootEntry({
    required this.rootId,
    required this.rootDisplay,
    required this.coreMeaning,
    required this.matchPatterns,
    required this.familyMembers,
  });

  final String rootId;
  final String rootDisplay;
  final String coreMeaning;
  final List<String> matchPatterns;
  final List<RootFamilyMember> familyMembers;

  factory RussianRootEntry.fromJson(Map<String, dynamic> json) {
    return RussianRootEntry(
      rootId: (json['rootId'] ?? '').toString(),
      rootDisplay: (json['rootDisplay'] ?? '').toString(),
      coreMeaning: (json['coreMeaning'] ?? '').toString(),
      matchPatterns: (json['matchPatterns'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      familyMembers: (json['familyMembers'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RootFamilyMember.fromJson)
          .toList(growable: false),
    );
  }

  WordRootInsight toInsight() => WordRootInsight(
        rootId: rootId,
        rootDisplay: rootDisplay,
        coreMeaning: coreMeaning,
        memberCount: familyMembers.length,
      );
}
