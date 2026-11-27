import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bible_api/providers/bible_providers.dart';
import '../data/study_track_models.dart';
import '../data/study_track_service.dart';

const String defaultStudyTrackId = 'track_a1';
const Set<String> validStudyTrackIds = {
  'track_a1',
  'track_a2',
  'track_b1',
  'track_b2',
};

final studyTracksProvider = FutureProvider<List<StudyTrack>>((ref) async {
  try {
    final service = await StudyTrackService.load();
    return service.tracks;
  } catch (_) {
    return const [];
  }
});

/// Manages the active CEFR Study Track (`track_a1` .. `track_b2`) with safe
/// migration away from legacy `"all_units"` or invalid saved track IDs.
class ActiveStudyTrackNotifier extends Notifier<String> {
  static const String _prefsKey = 'active_study_track_id';

  /// Normalizes any legacy or unknown track ID safely to [defaultStudyTrackId].
  static String normalizeTrackId(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'all_units') {
      return defaultStudyTrackId;
    }
    return validStudyTrackIds.contains(raw) ? raw : defaultStudyTrackId;
  }

  @override
  String build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final saved = prefs?.getString(_prefsKey);
    final normalized = normalizeTrackId(saved);
    if (prefs != null && saved != normalized) {
      prefs.setString(_prefsKey, normalized);
    }
    return normalized;
  }

  Future<void> selectTrack(String trackId) async {
    final normalized = normalizeTrackId(trackId);
    state = normalized;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString(_prefsKey, normalized);
  }
}

final activeStudyTrackIdProvider =
    NotifierProvider<ActiveStudyTrackNotifier, String>(
  ActiveStudyTrackNotifier.new,
);
