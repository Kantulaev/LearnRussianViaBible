import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

class OddWordOutGameView extends ConsumerStatefulWidget {
  const OddWordOutGameView({
    super.key,
    required this.rounds,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<OddWordRound> rounds;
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
  ConsumerState<OddWordOutGameView> createState() => _OddWordOutGameViewState();
}

class _OddWordOutGameViewState extends ConsumerState<OddWordOutGameView> {
  static const int _roundSeconds = 10;

  late ArcadeEffectsGame _effects;
  Timer? _timer;
  int _roundIdx = 0;
  int _secondsLeft = _roundSeconds;
  int _score = 0;
  int _combo = 0;
  int _correct = 0;
  int? _pickedIndex;
  bool _resolved = false;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.thinking;

  OddWordRound? get _round => widget.rounds.isEmpty
      ? null
      : widget.rounds[_roundIdx % widget.rounds.length];

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.oddWordOut.colorA,
      secondaryColor: MiniGameType.oddWordOut.colorB,
    );
    _startRoundTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRoundTimer() {
    _timer?.cancel();
    _secondsLeft = _roundSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _finished || _resolved) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        _handleSelection(-1);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _handleSelection(int idx) {
    if (_resolved || _finished || _round == null) return;
    _timer?.cancel();
    final round = _round!;
    final isCorrect = idx == round.intruderIndex;
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final burstPos = Vector2(arenaSize.x * 0.5, arenaSize.y * 0.45);

    if (isCorrect) {
      _correct++;
      _combo++;
      final pts = 14 + _secondsLeft + (_combo * 2);
      _score += pts;
      _effects.spawnBurst(burstPos, color: const Color(0xFFF59E0B), count: 24);
      _effects.spawnFloatingText(burstPos, '+$pts', color: const Color(0xFFFDE047));
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      ref
          .read(audioServiceProvider)
          .speak(round.options[round.intruderIndex].russian, languageCode: 'rus');
      setState(() {
        _pickedIndex = idx;
        _resolved = true;
        _emotion = MascotEmotion.happy;
      });
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 8);
      _effects.spawnBurst(burstPos, color: const Color(0xFFF43F5E), count: 14);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() {
        _pickedIndex = idx;
        _resolved = true;
        _emotion = MascotEmotion.encouraging;
      });
    }

    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted || _finished) return;
      if (_roundIdx + 1 >= widget.rounds.length) {
        _finishGame();
      } else {
        setState(() {
          _roundIdx++;
          _pickedIndex = null;
          _resolved = false;
          _emotion = MascotEmotion.thinking;
        });
        _startRoundTimer();
      }
    });
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    _timer?.cancel();
    final acc = widget.rounds.isEmpty
        ? 1.0
        : (_correct / widget.rounds.length).clamp(0.0, 1.0);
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
      _score = 0;
      _combo = 0;
      _correct = 0;
      _pickedIndex = null;
      _resolved = false;
      _finished = false;
      _emotion = MascotEmotion.thinking;
    });
    _startRoundTimer();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final round = _round;
    final acc = widget.rounds.isEmpty
        ? 1.0
        : (_correct / math.max(1, _roundIdx + (_finished ? 1 : 0))).clamp(0.0, 1.0);

    const orbColors = [
      Color(0xFF0EA5E9),
      Color(0xFF8B5CF6),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
    ];

    return MiniGameScaffold(
      gameType: MiniGameType.oddWordOut,
      mascotCharacter: BiblicalCharacterId.noah,
      score: _score,
      combo: _combo,
      timeRemainingSeconds: _secondsLeft,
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
          : Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(child: GameWidget(game: _effects)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      Text(
                        'Tap the ONE intruder word that does NOT share the root:',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: GridView.builder(
                          itemCount: round.options.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.35,
                          ),
                          itemBuilder: (ctx, i) {
                            final item = round.options[i];
                            final isIntruder = i == round.intruderIndex;
                            Color tint = orbColors[i % orbColors.length];
                            double opacity = 0.22;
                            if (_resolved) {
                              if (isIntruder) {
                                tint = glass.accentCoral;
                                opacity = 0.42;
                              } else {
                                tint = glass.accentEmerald;
                                opacity = 0.34;
                              }
                            } else if (_pickedIndex == i) {
                              opacity = 0.35;
                            }

                            return GlassButton(
                              tintColor: tint,
                              tintOpacity: opacity,
                              onPressed: _resolved
                                  ? null
                                  : () => _handleSelection(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    item.stressed,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  if (_resolved) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      item.english,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: glass.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            )
                                .animate(
                                  onPlay: (c) => c.repeat(reverse: true),
                                )
                                .moveY(
                                  begin: i.isEven ? -3 : 3,
                                  end: i.isEven ? 3 : -3,
                                  duration: Duration(milliseconds: 1400 + i * 180),
                                  curve: Curves.easeInOut,
                                );
                          },
                        ),
                      ),
                      if (_resolved)
                        GlassContainer(
                          tintColor: glass.accentAmber,
                          tintOpacity: 0.2,
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            round.ruleExplanation,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ).animate().fadeIn(duration: 180.ms),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
