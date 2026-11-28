import 'package:flutter/foundation.dart';

/// Lesson inside a [StudyTrackUnit], aligned with `assets/data/study_tracks.json`.
@immutable
class StudyTrackLesson {
  const StudyTrackLesson({
    required this.id,
    required this.title,
    required this.bookUsfm,
    required this.bookNumber,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
    required this.keyVocabulary,
    this.totalRounds = 3,
  });

  final String id;
  final String title;
  final String bookUsfm;
  final int bookNumber;
  final int chapter;
  final int verseStart;
  final int verseEnd;
  final List<String> keyVocabulary;
  final int totalRounds;

  factory StudyTrackLesson.fromJson(Map<String, dynamic> json) {
    return StudyTrackLesson(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      bookUsfm: (json['bookUsfm'] ?? 'GEN').toString(),
      bookNumber: (json['bookNumber'] as num?)?.toInt() ?? 1,
      chapter: (json['chapter'] as num?)?.toInt() ?? 1,
      verseStart: (json['verseStart'] as num?)?.toInt() ?? 1,
      verseEnd: (json['verseEnd'] as num?)?.toInt() ?? 5,
      keyVocabulary: (json['keyVocabulary'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      totalRounds: (json['totalRounds'] as num?)?.toInt() ?? 3,
    );
  }
}

/// Thematic unit inside a [StudyTrack], aligned with `assets/data/study_tracks.json`.
@immutable
class StudyTrackUnit {
  const StudyTrackUnit({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.bookUsfm,
    required this.bookNumber,
    required this.chapter,
    required this.grammarFocus,
    required this.lessons,
  });

  final String id;
  final String title;
  final String subtitle;
  final String bookUsfm;
  final int bookNumber;
  final int chapter;
  final String grammarFocus;
  final List<StudyTrackLesson> lessons;

  factory StudyTrackUnit.fromJson(Map<String, dynamic> json) {
    return StudyTrackUnit(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      bookUsfm: (json['bookUsfm'] ?? 'GEN').toString(),
      bookNumber: (json['bookNumber'] as num?)?.toInt() ?? 1,
      chapter: (json['chapter'] as num?)?.toInt() ?? 1,
      grammarFocus: (json['grammarFocus'] ?? '').toString(),
      lessons: (json['lessons'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StudyTrackLesson.fromJson)
          .toList(growable: false),
    );
  }
}

/// Curated CEFR study track (A1–B2), aligned with `assets/data/study_tracks.json`.
@immutable
class StudyTrack {
  const StudyTrack({
    required this.id,
    required this.cefrLevel,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.accentColorHex,
    required this.estimatedHours,
    required this.units,
  });

  final String id;
  final String cefrLevel;
  final String title;
  final String subtitle;
  final String description;
  final String accentColorHex;
  final int estimatedHours;
  final List<StudyTrackUnit> units;

  factory StudyTrack.fromJson(Map<String, dynamic> json) {
    return StudyTrack(
      id: (json['id'] ?? '').toString(),
      cefrLevel: (json['cefrLevel'] ?? 'A1').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      accentColorHex: (json['accentColorHex'] ?? '#38BDF8').toString(),
      estimatedHours: (json['estimatedHours'] as num?)?.toInt() ?? 6,
      units: (json['units'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StudyTrackUnit.fromJson)
          .toList(growable: false),
    );
  }
}
