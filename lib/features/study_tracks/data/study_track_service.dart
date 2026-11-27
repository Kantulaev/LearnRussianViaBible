import 'dart:convert';

import 'package:flutter/services.dart';

import 'study_track_models.dart';

/// Loads and caches the curated A1–B2 study tracks from `assets/data/study_tracks.json`.
class StudyTrackService {
  StudyTrackService._(this.tracks);

  static const String assetPath = 'assets/data/study_tracks.json';

  final List<StudyTrack> tracks;

  static StudyTrackService? _cached;

  static Future<StudyTrackService> load() async {
    if (_cached != null) return _cached!;
    final raw = await rootBundle.loadString(assetPath);
    final service = fromJsonString(raw);
    _cached = service;
    return service;
  }

  static StudyTrackService fromJsonString(String jsonStr) {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final list = (decoded['tracks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StudyTrack.fromJson)
        .toList(growable: false);
    return StudyTrackService._(list);
  }
}
