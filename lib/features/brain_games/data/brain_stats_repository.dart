import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../learning_path/providers/progression_provider.dart';
import 'brain_game_models.dart';

/// Persists brain skill meters, high scores, and arcade XP locally using
/// `SharedPreferences` (offline-first, cross-platform Web/Mobile/Desktop).
class BrainStatsRepository {
  static const String storageKey = 'brain_games_stats_v1';

  /// Pure state transition applying a finished mini-game run.
  static BrainStatsState applyGameResult(
    BrainStatsState current, {
    required MiniGameType game,
    required int score,
    required double accuracy,
    required int xpEarned,
    bool isDailyMix = false,
  }) {
    final nextSkills = Map<BrainDomain, double>.from(current.skillLevels);
    final oldSkill = nextSkills[game.domain] ?? 12.0;
    final gain = (accuracy.clamp(0.0, 1.0) * 14.0 + math.min(6.0, score / 40.0))
        .clamp(2.0, 18.0);
    nextSkills[game.domain] = (oldSkill + gain).clamp(0.0, 100.0);

    final nextBest = Map<MiniGameType, int>.from(current.bestScores);
    final prevBest = nextBest[game] ?? 0;
    if (score > prevBest) {
      nextBest[game] = score;
    }

    final nextPlayed = Map<MiniGameType, int>.from(current.gamesPlayed);
    nextPlayed[game] = (nextPlayed[game] ?? 0) + 1;

    return current.copyWith(
      skillLevels: nextSkills,
      bestScores: nextBest,
      gamesPlayed: nextPlayed,
      totalArcadeXp: current.totalArcadeXp + math.max(0, xpEarned),
      dailyMixCount: current.dailyMixCount + (isDailyMix ? 1 : 0),
    );
  }

  static BrainStatsState decodeState(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const BrainStatsState();
    }
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final rawSkills = map['skillLevels'] as Map<String, dynamic>? ?? const {};
      final skills = <BrainDomain, double>{};
      for (final e in rawSkills.entries) {
        final d = BrainDomain.fromId(e.key);
        if (d != null && e.value is num) {
          skills[d] = (e.value as num).toDouble().clamp(0.0, 100.0);
        }
      }

      final rawBest = map['bestScores'] as Map<String, dynamic>? ?? const {};
      final best = <MiniGameType, int>{};
      for (final e in rawBest.entries) {
        final g = MiniGameType.fromId(e.key);
        if (g != null && e.value is num) {
          best[g] = (e.value as num).toInt();
        }
      }

      final rawPlayed = map['gamesPlayed'] as Map<String, dynamic>? ?? const {};
      final played = <MiniGameType, int>{};
      for (final e in rawPlayed.entries) {
        final g = MiniGameType.fromId(e.key);
        if (g != null && e.value is num) {
          played[g] = (e.value as num).toInt();
        }
      }

      return BrainStatsState(
        skillLevels: skills,
        bestScores: best,
        gamesPlayed: played,
        totalArcadeXp: (map['totalArcadeXp'] as num?)?.toInt() ?? 0,
        dailyMixCount: (map['dailyMixCount'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return const BrainStatsState();
    }
  }

  static String encodeState(BrainStatsState state) {
    return jsonEncode({
      'skillLevels': {
        for (final e in state.skillLevels.entries) e.key.id: e.value,
      },
      'bestScores': {
        for (final e in state.bestScores.entries) e.key.id: e.value,
      },
      'gamesPlayed': {
        for (final e in state.gamesPlayed.entries) e.key.id: e.value,
      },
      'totalArcadeXp': state.totalArcadeXp,
      'dailyMixCount': state.dailyMixCount,
    });
  }

  Future<BrainStatsState> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return decodeState(prefs.getString(storageKey));
    } catch (_) {
      return const BrainStatsState();
    }
  }

  Future<void> save(BrainStatsState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, encodeState(state));
    } catch (_) {}
  }
}

class BrainStatsNotifier extends Notifier<BrainStatsState> {
  final BrainStatsRepository _repo = BrainStatsRepository();

  @override
  BrainStatsState build() {
    Future.microtask(_hydrate);
    return const BrainStatsState();
  }

  Future<void> _hydrate() async {
    final loaded = await _repo.load();
    state = loaded;
  }

  Future<({int xpAwarded, bool isNewRecord})> recordGameResult({
    required MiniGameType game,
    required int score,
    required double accuracy,
    int bonusXp = 0,
    bool isDailyMix = false,
  }) async {
    final baseXp = (15 + (accuracy * 20).round() + bonusXp).clamp(10, 80);
    final prevBest = state.bestScoreFor(game);
    final updated = BrainStatsRepository.applyGameResult(
      state,
      game: game,
      score: score,
      accuracy: accuracy,
      xpEarned: baseXp,
      isDailyMix: isDailyMix,
    );
    state = updated;
    await _repo.save(updated);

    try {
      await ref.read(progressionProvider.notifier).completeLesson(
            lessonId: null,
            baseXp: baseXp,
            accuracy: accuracy,
            practicedVerseIds: const {},
          );
    } catch (_) {}

    return (xpAwarded: baseXp, isNewRecord: score > prevBest && score > 0);
  }
}

final brainStatsProvider =
    NotifierProvider<BrainStatsNotifier, BrainStatsState>(
  BrainStatsNotifier.new,
);
