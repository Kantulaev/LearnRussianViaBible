import 'package:flutter/foundation.dart';

/// Daily verse entry aligned with `assets/data/daily_verses.json`.
@immutable
class DailyVerseEntry {
  const DailyVerseEntry({
    required this.dayIndex,
    required this.verseId,
    required this.bookUsfm,
    required this.bookNumber,
    required this.chapter,
    required this.verse,
    required this.referenceEn,
    required this.referenceRu,
    required this.cefrLevel,
    required this.theme,
    required this.focusWords,
  });

  final int dayIndex;
  final String verseId;
  final String bookUsfm;
  final int bookNumber;
  final int chapter;
  final int verse;
  final String referenceEn;
  final String referenceRu;
  final String cefrLevel;
  final String theme;
  final List<String> focusWords;

  factory DailyVerseEntry.fromJson(Map<String, dynamic> json) {
    return DailyVerseEntry(
      dayIndex: (json['dayIndex'] as num?)?.toInt() ?? 1,
      verseId: (json['verseId'] ?? 'GEN_01_01').toString(),
      bookUsfm: (json['bookUsfm'] ?? 'GEN').toString(),
      bookNumber: (json['bookNumber'] as num?)?.toInt() ?? 1,
      chapter: (json['chapter'] as num?)?.toInt() ?? 1,
      verse: (json['verse'] as num?)?.toInt() ?? 1,
      referenceEn: (json['referenceEn'] ?? 'Genesis 1:1').toString(),
      referenceRu: (json['referenceRu'] ?? 'Бытие 1:1').toString(),
      cefrLevel: (json['cefrLevel'] ?? 'A1').toString(),
      theme: (json['theme'] ?? 'beginnings').toString(),
      focusWords: (json['focusWords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}
