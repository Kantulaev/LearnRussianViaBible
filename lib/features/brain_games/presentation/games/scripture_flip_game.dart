import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_providers.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_mascot_rig.dart';
import '../../data/brain_game_models.dart';
import '../widgets/arcade_effects_game.dart';
import '../widgets/mini_game_scaffold.dart';

class _FlipCardItem {
  _FlipCardItem({
    required this.pairId,
    required this.text,
    required this.speakText,
    required this.isRussian,
  });

  final int pairId;
  final String text;
  final String speakText;
  final bool isRussian;
  bool isFlipped = false;
  bool isMatched = false;
}

class ScriptureFlipGameView extends ConsumerStatefulWidget {
  const ScriptureFlipGameView({
    super.key,
    required this.pairs,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<WordPairItem> pairs;
  final bool isDailyMix;
  final int? dailyMixStep;
  final int? dailyMixTotal;
  final Future<({int xpAwarded, bool isNewRecord})> Function(
    int score,
    double accuracy,
  ) onComplete;
  final VoidCallback? onNextMixGame;
  final VoidCallback? onClose;

  @override
  ConsumerState<ScriptureFlipGameView> createState() =>
      _ScriptureFlipGameViewState();
}

class _ScriptureFlipGameViewState extends ConsumerState<ScriptureFlipGameView> {
  late ArcadeEffectsGame _effects;
  late List<_FlipCardItem> _cards;
  int? _firstIndex;
  int? _secondIndex;
  bool _lockInput = false;
  int _moves = 0;
  int _matches = 0;
  int _score = 0;
  int _combo = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.idle;

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.scriptureFlip.colorA,
      secondaryColor: MiniGameType.scriptureFlip.colorB,
    );
    _buildDeck();
  }

  void _buildDeck() {
    final chosen = widget.pairs.take(6).toList();
    final deck = <_FlipCardItem>[];
    for (var i = 0; i < chosen.length; i++) {
      deck.add(
        _FlipCardItem(
          pairId: i,
          text: chosen[i].stressed,
          speakText: chosen[i].russian,
          isRussian: true,
        ),
      );
      deck.add(
        _FlipCardItem(
          pairId: i,
          text: chosen[i].english,
          speakText: chosen[i].russian,
          isRussian: false,
        ),
      );
    }
    deck.shuffle(math.Random());
    _cards = deck;
  }

  void _tapCard(int index) {
    if (_lockInput || _finished) return;
    final card = _cards[index];
    if (card.isFlipped || card.isMatched) return;

    ref.read(uiSoundServiceProvider).playChipPick();
    if (card.isRussian) {
      ref.read(audioServiceProvider).speak(card.speakText, languageCode: 'rus');
    }

    setState(() {
      card.isFlipped = true;
      if (_firstIndex == null) {
        _firstIndex = index;
      } else {
        _secondIndex = index;
        _moves++;
        _evaluatePair();
      }
    });
  }

  void _evaluatePair() {
    final i1 = _firstIndex!;
    final i2 = _secondIndex!;
    final c1 = _cards[i1];
    final c2 = _cards[i2];
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);

    if (c1.pairId == c2.pairId) {
      _matches++;
      _combo++;
      final pts = 20 * (1 + (_combo ~/ 2));
      _score += pts;
      c1.isMatched = true;
      c2.isMatched = true;
      _firstIndex = null;
      _secondIndex = null;

      _effects.spawnBurst(
        Vector2(arenaSize.x * 0.5, arenaSize.y * 0.45),
        color: const Color(0xFF10B981),
        count: 24,
      );
      _effects.spawnFloatingText(
        Vector2(arenaSize.x * 0.5, arenaSize.y * 0.4),
        '+$pts MATCH!',
        color: const Color(0xFF6EE7B7),
      );
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      setState(() => _emotion = MascotEmotion.happy);

      if (_matches >= _cards.length ~/ 2) {
        Future<void>.delayed(const Duration(milliseconds: 500), _finishGame);
      }
    } else {
      _lockInput = true;
      _combo = 0;
      _effects.setFeverMode(false);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);

      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          c1.isFlipped = false;
          c2.isFlipped = false;
          _firstIndex = null;
          _secondIndex = null;
          _lockInput = false;
          _emotion = MascotEmotion.idle;
        });
      });
    }
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    final totalPairs = _cards.length ~/ 2;
    final acc = _moves == 0 ? 1.0 : (totalPairs / _moves).clamp(0.25, 1.0);
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    final res = await widget.onComplete(_score, acc);
    if (!mounted) return;
    setState(() {
      _finished = true;
      _xpAwarded = res.xpAwarded;
      _isNewRecord = res.isNewRecord;
    });
  }

  void _restart() {
    setState(() {
      _firstIndex = null;
      _secondIndex = null;
      _lockInput = false;
      _moves = 0;
      _matches = 0;
      _score = 0;
      _combo = 0;
      _finished = false;
      _emotion = MascotEmotion.idle;
      _buildDeck();
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalPairs = math.max(1, _cards.length ~/ 2);
    final acc = _moves == 0 ? 1.0 : (totalPairs / _moves).clamp(0.25, 1.0);

    return MiniGameScaffold(
      gameType: MiniGameType.scriptureFlip,
      mascotCharacter: BiblicalCharacterId.ruth,
      score: _score,
      combo: _combo,
      progressFraction: _matches / totalPairs,
      mascotEmotion: _emotion,
      isFinished: _finished,
      accuracy: acc,
      xpAwarded: _xpAwarded,
      isNewRecord: _isNewRecord,
      isDailyMix: widget.isDailyMix,
      dailyMixStep: widget.dailyMixStep,
      dailyMixTotal: widget.dailyMixTotal,
      onRestart: _restart,
      onNextMixGame: widget.onNextMixGame,
      onClose: widget.onClose,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: GameWidget(game: _effects)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: GridView.builder(
              itemCount: _cards.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (ctx, i) => _FlipCardTile(
                card: _cards[i],
                onTap: () => _tapCard(i),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlipCardTile extends StatelessWidget {
  const _FlipCardTile({
    required this.card,
    required this.onTap,
  });

  final _FlipCardItem card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final revealed = card.isFlipped || card.isMatched;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: revealed ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, val, _) {
        final angle = val * math.pi;
        final isFront = angle >= math.pi / 2;
        return GestureDetector(
          onTap: onTap,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: isFront
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: GlassContainer(
                      elevated: true,
                      tintColor: card.isMatched
                          ? const Color(0xFF10B981)
                          : (card.isRussian
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFF0EA5E9)),
                      tintOpacity: card.isMatched ? 0.36 : 0.22,
                      padding: const EdgeInsets.all(8),
                      child: Center(
                        child: Text(
                          card.text,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                    ),
                  )
                : GlassContainer(
                    tintColor: const Color(0xFF8B5CF6),
                    tintOpacity: 0.16,
                    padding: const EdgeInsets.all(8),
                    child: Center(
                      child: Icon(
                        Icons.auto_awesome,
                        size: 26,
                        color: glass.textSecondary.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
