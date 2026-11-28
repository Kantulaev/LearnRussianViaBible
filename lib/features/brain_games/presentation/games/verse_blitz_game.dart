import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_providers.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_mascot_rig.dart';
import '../../data/brain_game_models.dart';
import '../widgets/arcade_effects_game.dart';
import '../widgets/mini_game_scaffold.dart';

class VerseBlitzGameView extends ConsumerStatefulWidget {
  const VerseBlitzGameView({
    super.key,
    required this.cards,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<VerseBlitzCard> cards;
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
  ConsumerState<VerseBlitzGameView> createState() => _VerseBlitzGameViewState();
}

class _VerseBlitzGameViewState extends ConsumerState<VerseBlitzGameView> {
  static const int _initialSeconds = 45;

  late ArcadeEffectsGame _effects;
  Timer? _timer;
  int _secondsLeft = _initialSeconds;
  int _idx = 0;
  int _score = 0;
  int _combo = 0;
  int _correct = 0;
  int _attempts = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.idle;

  VerseBlitzCard? get _card =>
      widget.cards.isEmpty ? null : widget.cards[_idx % widget.cards.length];

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.verseBlitz.colorA,
      secondaryColor: const Color(0xFFF59E0B),
    );
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _initialSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _finished) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
        _finishGame();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _answer(bool userSaysTrue) {
    if (_finished || _card == null) return;
    _attempts++;
    final isRight = userSaysTrue == _card!.isTrueMatch;
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final pos = Vector2(
      userSaysTrue ? arenaSize.x * 0.72 : arenaSize.x * 0.28,
      arenaSize.y * 0.52,
    );

    if (isRight) {
      _correct++;
      _combo++;
      final multiplier = math.min(4, 1 + (_combo ~/ 3));
      final pts = 10 * multiplier;
      _score += pts;

      if (_combo % 5 == 0) {
        _secondsLeft += 2;
        _effects.spawnFloatingText(
          Vector2(arenaSize.x * 0.5, arenaSize.y * 0.35),
          '+2s TIME BONUS!',
          color: const Color(0xFF34D399),
        );
      }
      _effects.spawnBurst(pos, color: const Color(0xFF06B6D4), count: 18);
      _effects.spawnFloatingText(pos, '+$pts', color: Colors.white);
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      setState(() => _emotion = MascotEmotion.happy);
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 8);
      _effects.spawnBurst(pos, color: const Color(0xFFF43F5E), count: 12);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);
    }

    setState(() => _idx++);
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    _timer?.cancel();
    final acc = _attempts == 0 ? 1.0 : (_correct / _attempts).clamp(0.0, 1.0);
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
      _idx = 0;
      _score = 0;
      _combo = 0;
      _correct = 0;
      _attempts = 0;
      _finished = false;
      _emotion = MascotEmotion.idle;
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final card = _card;
    final acc = _attempts == 0 ? 1.0 : (_correct / _attempts).clamp(0.0, 1.0);

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent && !_finished) {
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _answer(false);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _answer(true);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: MiniGameScaffold(
        gameType: MiniGameType.verseBlitz,
        score: _score,
        combo: _combo,
        timeRemainingSeconds: _secondsLeft,
        progressFraction: _secondsLeft / _initialSeconds,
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
        child: card == null
            ? const SizedBox.shrink()
            : Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(child: GameWidget(game: _effects)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      children: [
                        Text(
                          'Does this English meaning match the Russian word?',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: glass.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const Spacer(),
                        GlassContainer(
                          key: ValueKey(_idx),
                          elevated: true,
                          tintColor: MiniGameType.verseBlitz.colorA,
                          tintOpacity: 0.2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 28,
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      card.russianStressed,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GlassIconButton(
                                    icon: LucideIcons.volume2,
                                    size: 34,
                                    iconSize: 16,
                                    onPressed: () => ref
                                        .read(audioServiceProvider)
                                        .speak(
                                          card.russianStressed,
                                          languageCode: 'rus',
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Divider(color: glass.borderMid),
                              const SizedBox(height: 14),
                              Text(
                                card.englishShown,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: glass.accentSapphire,
                                    ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 120.ms).scale(
                              begin: const Offset(0.95, 0.95),
                              end: const Offset(1, 1),
                              duration: 120.ms,
                            ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton(
                                tintColor: glass.accentCoral,
                                tintOpacity: 0.28,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                onPressed: () => _answer(false),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(LucideIcons.x, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'FALSE (←)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GlassButton(
                                tintColor: glass.accentEmerald,
                                tintOpacity: 0.28,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                onPressed: () => _answer(true),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(LucideIcons.check, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'TRUE (→)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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
