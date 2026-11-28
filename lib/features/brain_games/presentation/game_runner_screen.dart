import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../data/brain_game_content_provider.dart';
import '../data/brain_game_models.dart';
import '../data/brain_stats_repository.dart';
import 'games/echo_sniper_game.dart';
import 'games/odd_word_out_game.dart';
import 'games/path_of_light_game.dart';
import 'games/root_sorter_game.dart';
import 'games/scripture_flip_game.dart';
import 'games/scroll_scramble_game.dart';
import 'games/vanishing_echo_game.dart';
import 'games/verse_blitz_game.dart';
import 'games/verse_detective_game.dart';
import 'games/word_rain_game.dart';

class MiniGameRunnerScreen extends ConsumerWidget {
  const MiniGameRunnerScreen({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameType = MiniGameType.fromId(gameId);
    if (gameType == null) {
      return Scaffold(
        body: Center(child: Text('Unknown mini-game: $gameId')),
      );
    }

    final contentAsync = ref.watch(brainGameContentProvider);
    return contentAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.transparent,
        body: AmbientBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (err, _) => Scaffold(
        body: Center(child: Text('Failed to load arcade data: $err')),
      ),
      data: (content) => _buildGameWidget(
        key: ValueKey('single_${gameType.id}'),
        context: context,
        ref: ref,
        type: gameType,
        content: content,
        isDailyMix: false,
      ),
    );
  }
}

class DailyMixRunnerScreen extends ConsumerStatefulWidget {
  const DailyMixRunnerScreen({super.key});

  @override
  ConsumerState<DailyMixRunnerScreen> createState() =>
      _DailyMixRunnerScreenState();
}

class _DailyMixRunnerScreenState extends ConsumerState<DailyMixRunnerScreen> {
  late final List<MiniGameType> _playlist;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    // Pick 3 random games spanning 3 distinct BrainDomains.
    final rng = math.Random();
    final domains = List<BrainDomain>.from(BrainDomain.values)..shuffle(rng);
    _playlist = [];
    for (final d in domains) {
      final matching =
          MiniGameType.values.where((g) => g.domain == d).toList()..shuffle(rng);
      if (matching.isNotEmpty) {
        _playlist.add(matching.first);
        if (_playlist.length == 3) break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final contentAsync = ref.watch(brainGameContentProvider);
    return contentAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.transparent,
        body: AmbientBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (err, _) => Scaffold(
        body: Center(child: Text('Failed to load Daily Mix: $err')),
      ),
      data: (content) {
        final currentGame = _playlist[_step];
        return _buildGameWidget(
          key: ValueKey('mix_${_step}_${currentGame.id}'),
          context: context,
          ref: ref,
          type: currentGame,
          content: content,
          isDailyMix: true,
          dailyMixStep: _step + 1,
          dailyMixTotal: _playlist.length,
          onNextMixGame: () {
            if (_step + 1 < _playlist.length) {
              setState(() => _step++);
            } else {
              context.pop();
            }
          },
        );
      },
    );
  }
}

Widget _buildGameWidget({
  required Key key,
  required BuildContext context,
  required WidgetRef ref,
  required MiniGameType type,
  required BrainGameContentProvider content,
  required bool isDailyMix,
  int? dailyMixStep,
  int? dailyMixTotal,
  VoidCallback? onNextMixGame,
}) {
  Future<({int xpAwarded, bool isNewRecord})> onComplete(
    int score,
    double accuracy,
  ) {
    final isFinalMix = isDailyMix && dailyMixStep == dailyMixTotal;
    return ref.read(brainStatsProvider.notifier).recordGameResult(
          game: type,
          score: score,
          accuracy: accuracy,
          bonusXp: isFinalMix ? 25 : 0,
          isDailyMix: isFinalMix,
        );
  }

  void onClose() => context.pop();

  switch (type) {
    case MiniGameType.wordRain:
      return WordRainGameView(
        key: key,
        wordPool: content.generateWordPool(24),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.scriptureFlip:
      return ScriptureFlipGameView(
        key: key,
        pairs: content.generateMemoryPairs(6),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.oddWordOut:
      return OddWordOutGameView(
        key: key,
        rounds: content.generateOddWordRounds(10),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.echoSniper:
      return EchoSniperGameView(
        key: key,
        wordPool: content.generateWordPool(20),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.rootSorter:
      return RootSorterGameView(
        key: key,
        deck: content.generateRootSorterDeck(14),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.verseBlitz:
      return VerseBlitzGameView(
        key: key,
        cards: content.generateVerseBlitzDeck(30),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.scrollScramble:
      return ScrollScrambleGameView(
        key: key,
        words: content.generateScrambleWords(8),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.verseDetective:
      return VerseDetectiveGameView(
        key: key,
        rounds: content.generateDetectiveRounds(6),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.vanishingEcho:
      return VanishingEchoGameView(
        key: key,
        clauses: content.generateVanishingEchoRounds(5),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
    case MiniGameType.pathOfLight:
      return PathOfLightGameView(
        key: key,
        rounds: content.generatePathOfLightRounds(5),
        isDailyMix: isDailyMix,
        dailyMixStep: dailyMixStep,
        dailyMixTotal: dailyMixTotal,
        onComplete: onComplete,
        onNextMixGame: onNextMixGame,
        onClose: onClose,
      );
  }
}
