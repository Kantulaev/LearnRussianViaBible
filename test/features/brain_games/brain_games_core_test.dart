import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/features/brain_games/data/brain_game_content_provider.dart';
import 'package:bible_game/features/brain_games/data/brain_game_models.dart';
import 'package:bible_game/features/brain_games/data/brain_stats_repository.dart';

void main() {
  group('BrainGames Core Logic', () {
    test('BrainGameContentProvider produces valid non-empty items for all 10 games', () {
      final provider = BrainGameContentProvider();
      final rng = math.Random(42);

      for (final game in MiniGameType.values) {
        final items = provider.generateFor(game, random: rng);
        expect(
          items,
          isNotEmpty,
          reason: '${game.id} should produce non-empty items',
        );
      }

      // Check oddWordOut has valid intruder indices & explanations
      final oddRounds = provider.generateOddWordRounds(5, random: rng);
      for (final r in oddRounds) {
        expect(r.options.length, equals(4));
        expect(r.intruderIndex, inInclusiveRange(0, 3));
        expect(r.ruleExplanation, isNotEmpty);
      }

      // Check detective rounds have repair options containing the correct word
      final detectiveRounds = provider.generateDetectiveRounds(5, random: rng);
      for (final r in detectiveRounds) {
        expect(r.imposterIndex, inInclusiveRange(0, r.tokens.length - 1));
        expect(r.repairOptions, contains(r.correctWord));
      }

      // Check pathOfLight generates 16-tile 4x4 grids with ordered indices
      final pathRounds = provider.generatePathOfLightRounds(4, random: rng);
      for (final r in pathRounds) {
        expect(r.gridWords.length, equals(16));
        expect(r.targetPathIndices.length, equals(r.targetWords.length));
      }
    });

    test('BrainStatsRepository updates XP, domain levels, high scores, and roundtrips JSON', () {
      const initial = BrainStatsState();

      final afterFirst = BrainStatsRepository.applyGameResult(
        initial,
        game: MiniGameType.wordRain,
        score: 140,
        accuracy: 0.9,
        xpEarned: 35,
      );

      expect(afterFirst.totalArcadeXp, equals(35));
      expect(afterFirst.bestScoreFor(MiniGameType.wordRain), equals(140));
      expect(afterFirst.playsFor(MiniGameType.wordRain), equals(1));
      expect(afterFirst.skillFor(BrainDomain.reflexSpeed), greaterThan(12.0));

      // Lower score does not overwrite higher bestScore, Daily Mix increments count
      final afterSecond = BrainStatsRepository.applyGameResult(
        afterFirst,
        game: MiniGameType.wordRain,
        score: 80,
        accuracy: 0.75,
        xpEarned: 25,
        isDailyMix: true,
      );

      expect(afterSecond.totalArcadeXp, equals(60));
      expect(afterSecond.bestScoreFor(MiniGameType.wordRain), equals(140));
      expect(afterSecond.playsFor(MiniGameType.wordRain), equals(2));
      expect(afterSecond.dailyMixCount, equals(1));

      // JSON roundtrip check
      final encoded = BrainStatsRepository.encodeState(afterSecond);
      final decoded = BrainStatsRepository.decodeState(encoded);
      expect(decoded.totalArcadeXp, equals(60));
      expect(decoded.bestScoreFor(MiniGameType.wordRain), equals(140));
      expect(decoded.dailyMixCount, equals(1));
      expect(
        decoded.skillFor(BrainDomain.reflexSpeed),
        closeTo(afterSecond.skillFor(BrainDomain.reflexSpeed), 0.001),
      );
    });
  });
}
