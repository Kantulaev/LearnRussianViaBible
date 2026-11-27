import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bible_api/providers/bible_providers.dart';
import '../data/memorized_verse.dart';
import '../data/srs_scheduler.dart';

/// Persists and manages the user's SRS Memory Deck in [AppDatabase].
class MemorizerDeckNotifier extends Notifier<List<MemorizedVerse>> {
  static const String _storageKey = 'memory_deck_v1';

  @override
  List<MemorizedVerse> build() {
    _loadFromDb();
    return const [];
  }

  Future<void> _loadFromDb() async {
    final db = ref.read(appDatabaseProvider);
    final raw = await db.getProgressJson(_storageKey);
    if (raw == null) return;
    final list = (raw['cards'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(MemorizedVerse.fromJson)
        .toList(growable: false);
    state = list;
  }

  Future<void> _save() async {
    final db = ref.read(appDatabaseProvider);
    await db.saveProgressJson(_storageKey, {
      'cards': state.map((c) => c.toJson()).toList(growable: false),
    });
  }

  bool containsVerse(String verseId) =>
      state.any((c) => c.verseId == verseId);

  Future<void> toggleVerse({
    required String verseId,
    required String reference,
    required String targetText,
    required String bridgeText,
  }) async {
    if (containsVerse(verseId)) {
      state = state.where((c) => c.verseId != verseId).toList(growable: false);
    } else {
      final card = MemorizedVerse(
        verseId: verseId,
        reference: reference,
        targetText: targetText,
        bridgeText: bridgeText,
        nextReviewAt: DateTime.now().toUtc(),
      );
      state = [card, ...state];
    }
    await _save();
  }

  Future<void> recordReview({
    required String verseId,
    required SrsRating rating,
    required double accuracy,
  }) async {
    state = state.map((c) {
      if (c.verseId != verseId) return c;
      return SrsScheduler.schedule(c, rating, accuracy: accuracy);
    }).toList(growable: false);
    await _save();
  }

  Future<void> removeCard(String verseId) async {
    state = state.where((c) => c.verseId != verseId).toList(growable: false);
    await _save();
  }
}

final memorizerDeckProvider =
    NotifierProvider<MemorizerDeckNotifier, List<MemorizedVerse>>(
  MemorizerDeckNotifier.new,
);
