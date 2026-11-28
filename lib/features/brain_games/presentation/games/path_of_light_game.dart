import 'package:flame/game.dart';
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

class PathOfLightGameView extends ConsumerStatefulWidget {
  const PathOfLightGameView({
    super.key,
    required this.rounds,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<PathOfLightRound> rounds;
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
  ConsumerState<PathOfLightGameView> createState() =>
      _PathOfLightGameViewState();
}

class _PathOfLightGameViewState extends ConsumerState<PathOfLightGameView> {
  late _PathBeamFlameArena _arena;
  final GlobalKey _stackKey = GlobalKey();
  final List<GlobalKey> _tileKeys = List.generate(16, (_) => GlobalKey());

  int _roundIdx = 0;
  int _stepIdx = 0;
  int _score = 0;
  int _combo = 0;
  int _hits = 0;
  int _attempts = 0;
  final List<int> _litGridIndices = [];
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.thinking;

  PathOfLightRound? get _round =>
      widget.rounds.isEmpty ? null : widget.rounds[_roundIdx % widget.rounds.length];

  @override
  void initState() {
    super.initState();
    _arena = _PathBeamFlameArena(
      accentColor: MiniGameType.pathOfLight.colorA,
      secondaryColor: const Color(0xFFFBBF24),
    );
  }

  Vector2? _centerOfTile(int gridIndex) {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final tileBox =
        _tileKeys[gridIndex].currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || tileBox == null) return null;
    final globalCenter = tileBox.localToGlobal(
      Offset(tileBox.size.width / 2, tileBox.size.height / 2),
    );
    final local = stackBox.globalToLocal(globalCenter);
    return Vector2(local.dx, local.dy);
  }

  void _tapTile(int gridIdx) {
    if (_finished || _round == null) return;
    final round = _round!;
    final expectedGridIdx = round.targetPathIndices[_stepIdx];
    final center = _centerOfTile(gridIdx);
    _attempts++;

    if (gridIdx == expectedGridIdx ||
        round.gridWords[gridIdx] == round.targetWords[_stepIdx]) {
      _hits++;
      _combo++;
      final pts = 15 + (_combo * 2);
      _score += pts;
      _litGridIndices.add(gridIdx);

      final centers = _litGridIndices
          .map(_centerOfTile)
          .whereType<Vector2>()
          .toList(growable: false);
      _arena.setBeamNodes(centers);

      if (center != null) {
        _arena.spawnBurst(center, color: const Color(0xFFFBBF24), count: 20);
        _arena.spawnFloatingText(center, '+$pts', color: const Color(0xFFFDE047));
      }
      _arena.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);

      if (_stepIdx + 1 >= round.targetWords.length) {
        // Completed entire verse path!
        ref.read(audioServiceProvider).speak(
              round.targetWords.join(' '),
              languageCode: 'rus',
            );
        setState(() {
          _stepIdx++;
          _emotion = MascotEmotion.celebrating;
        });
        Future<void>.delayed(const Duration(milliseconds: 850), () {
          if (!mounted || _finished) return;
          if (_roundIdx + 1 >= widget.rounds.length) {
            _finishGame();
          } else {
            setState(() {
              _roundIdx++;
              _stepIdx = 0;
              _litGridIndices.clear();
              _arena.setBeamNodes(const []);
              _emotion = MascotEmotion.thinking;
            });
          }
        });
      } else {
        setState(() {
          _stepIdx++;
          _emotion = MascotEmotion.happy;
        });
      }
    } else {
      _combo = 0;
      _arena.setFeverMode(false);
      _arena.triggerShake(intensity: 7);
      if (center != null) {
        _arena.spawnBurst(center, color: const Color(0xFFF43F5E), count: 12);
      }
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);
    }
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    final acc = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);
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
      _roundIdx = 0;
      _stepIdx = 0;
      _score = 0;
      _combo = 0;
      _hits = 0;
      _attempts = 0;
      _litGridIndices.clear();
      _arena.setBeamNodes(const []);
      _finished = false;
      _emotion = MascotEmotion.thinking;
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final round = _round;
    final acc = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);

    return MiniGameScaffold(
      gameType: MiniGameType.pathOfLight,
      mascotCharacter: BiblicalCharacterId.ruth,
      score: _score,
      combo: _combo,
      progressFraction: widget.rounds.isEmpty
          ? 1.0
          : (_roundIdx + (_finished ? 1 : 0)) / widget.rounds.length,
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
      child: round == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                children: [
                  GlassContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    tintColor: MiniGameType.pathOfLight.colorA,
                    tintOpacity: 0.16,
                    child: Column(
                      children: [
                        Text(
                          round.englishVerse,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Path progress: $_stepIdx / ${round.targetWords.length} tiles',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFFFBBF24),
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Stack(
                      key: _stackKey,
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(child: GameWidget(game: _arena)),
                        ),
                        GridView.builder(
                          itemCount: 16,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.25,
                          ),
                          itemBuilder: (ctx, i) {
                            final order = _litGridIndices.indexOf(i);
                            final isLit = order >= 0;
                            return GlassButton(
                              key: _tileKeys[i],
                              tintColor: isLit
                                  ? const Color(0xFFF59E0B)
                                  : glass.accentSapphire,
                              tintOpacity: isLit ? 0.42 : 0.12,
                              padding: const EdgeInsets.all(6),
                              onPressed: isLit ? null : () => _tapTile(i),
                              child: Center(
                                child: Text(
                                  round.gridWords[i],
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: isLit
                                            ? const Color(0xFFFEF08A)
                                            : glass.textPrimary,
                                      ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PathBeamFlameArena extends ArcadeEffectsGame {
  _PathBeamFlameArena({
    required super.accentColor,
    required super.secondaryColor,
  });

  List<Vector2> _nodes = const [];
  double _pulse = 0;

  void setBeamNodes(List<Vector2> nodes) {
    _nodes = nodes;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulse = (_pulse + dt * 1.4) % 1.0;
  }

  @override
  void render(Canvas canvas) {
    if (_nodes.length >= 2) {
      for (var i = 0; i < _nodes.length - 1; i++) {
        final a = Offset(_nodes[i].x, _nodes[i].y);
        final b = Offset(_nodes[i + 1].x, _nodes[i + 1].y);

        // Outer golden beam glow
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.45)
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );

        // Bright core beam
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xFFFEF08A)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );

        // Traveling spark along the beam
        final sparkT = (_pulse + i * 0.25) % 1.0;
        final sparkPos = Offset.lerp(a, b, sparkT)!;
        canvas.drawCircle(
          sparkPos,
          5.0,
          Paint()..color = Colors.white,
        );
      }
    }
    super.render(canvas);
  }
}
