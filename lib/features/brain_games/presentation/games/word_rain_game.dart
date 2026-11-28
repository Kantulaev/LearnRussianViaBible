import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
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

class WordRainGameView extends ConsumerStatefulWidget {
  const WordRainGameView({
    super.key,
    required this.wordPool,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<WordPairItem> wordPool;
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
  ConsumerState<WordRainGameView> createState() => _WordRainGameViewState();
}

class _WordRainGameViewState extends ConsumerState<WordRainGameView> {
  static const int _totalWaves = 12;

  late _WordRainFlameArena _arena;
  int _waveIndex = 0;
  int _score = 0;
  int _combo = 0;
  int _focusSparks = 3;
  int _hits = 0;
  int _attempts = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.idle;

  WordPairItem? get _currentTarget =>
      widget.wordPool.isEmpty ? null : widget.wordPool[_waveIndex % widget.wordPool.length];

  @override
  void initState() {
    super.initState();
    _initArena();
  }

  void _initArena() {
    _arena = _WordRainFlameArena(
      accentColor: MiniGameType.wordRain.colorA,
      secondaryColor: MiniGameType.wordRain.colorB,
      onDropletTapped: _handleDropletTap,
      onTargetMissed: _handleTargetMissed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _spawnWave());
  }

  void _spawnWave() {
    if (!mounted || _finished || _currentTarget == null) return;
    final target = _currentTarget!;
    final rng = math.Random();
    final decoys = widget.wordPool
        .where((w) => w.russian != target.russian)
        .toList()
      ..shuffle(rng);
    final chosen = <WordPairItem>[target, ...decoys.take(3)]..shuffle(rng);
    _arena.spawnWave(
      items: chosen,
      targetRussian: target.russian,
      waveNumber: _waveIndex,
    );
  }

  void _handleDropletTap(
    WordPairItem item,
    bool isGolden,
    Vector2 worldPos,
  ) {
    if (_finished || _currentTarget == null) return;
    _attempts++;

    if (item.russian == _currentTarget!.russian) {
      _hits++;
      _combo++;
      final pts = (isGolden ? 20 : 10) * (1 + (_combo ~/ 3));
      _score += pts;
      _arena.spawnBurst(
        worldPos,
        color: isGolden ? const Color(0xFFFBBF24) : const Color(0xFF34D399),
        count: 22,
      );
      _arena.spawnFloatingText(
        worldPos,
        isGolden ? '+$pts 2X GOLD!' : '+$pts',
        color: isGolden ? const Color(0xFFFDE047) : Colors.white,
      );
      _arena.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      ref.read(audioServiceProvider).speak(item.russian, languageCode: 'rus');

      setState(() => _emotion = MascotEmotion.happy);
      _advanceWave();
    } else {
      _onMistake(worldPos);
    }
  }

  void _handleTargetMissed(Vector2 pos) {
    if (_finished) return;
    _attempts++;
    _onMistake(pos);
  }

  void _onMistake(Vector2 pos) {
    _combo = 0;
    _focusSparks = math.max(0, _focusSparks - 1);
    _arena.setFeverMode(false);
    _arena.triggerShake(intensity: 10);
    _arena.spawnBurst(pos, color: const Color(0xFFF43F5E), count: 14);
    ref.read(uiSoundServiceProvider).playWrong();
    setState(() => _emotion = MascotEmotion.encouraging);

    if (_focusSparks <= 0) {
      _finishGame();
    } else {
      _advanceWave();
    }
  }

  void _advanceWave() {
    if (_waveIndex + 1 >= _totalWaves) {
      _finishGame();
      return;
    }
    setState(() => _waveIndex++);
    Future<void>.delayed(const Duration(milliseconds: 280), () {
      if (mounted && !_finished) _spawnWave();
    });
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    _arena.clearDroplets();
    final accuracy = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    final res = await widget.onComplete(_score, accuracy);
    if (!mounted) return;
    setState(() {
      _finished = true;
      _xpAwarded = res.xpAwarded;
      _isNewRecord = res.isNewRecord;
    });
  }

  void _restart() {
    setState(() {
      _waveIndex = 0;
      _score = 0;
      _combo = 0;
      _focusSparks = 3;
      _hits = 0;
      _attempts = 0;
      _finished = false;
      _emotion = MascotEmotion.idle;
      _initArena();
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final target = _currentTarget;
    final accuracy = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);

    return MiniGameScaffold(
      gameType: MiniGameType.wordRain,
      score: _score,
      combo: _combo,
      focusSparks: _focusSparks,
      progressFraction: (_waveIndex + (_finished ? 1 : 0)) / _totalWaves,
      mascotEmotion: _emotion,
      isFinished: _finished,
      accuracy: accuracy,
      xpAwarded: _xpAwarded,
      isNewRecord: _isNewRecord,
      isDailyMix: widget.isDailyMix,
      dailyMixStep: widget.dailyMixStep,
      dailyMixTotal: widget.dailyMixTotal,
      onRestart: _restart,
      onNextMixGame: widget.onNextMixGame,
      onClose: widget.onClose,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(GlassTokens.radiusLg),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusLg),
                    border: Border.all(color: glass.borderMid),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF0EA5E9).withValues(alpha: 0.14),
                        const Color(0xFF1E1B4B).withValues(alpha: 0.28),
                      ],
                    ),
                  ),
                  child: GameWidget(game: _arena),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (target != null)
              GlassContainer(
                elevated: true,
                tintColor: MiniGameType.wordRain.colorA,
                tintOpacity: 0.2,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.target,
                      color: MiniGameType.wordRain.colorA,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catch the Russian droplet for:',
                            style:
                                Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: glass.textSecondary,
                                    ),
                          ),
                          Text(
                            target.english,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: LucideIcons.volume2,
                      size: 40,
                      iconSize: 18,
                      onPressed: () => ref
                          .read(audioServiceProvider)
                          .speak(target.russian, languageCode: 'rus'),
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

class _WordRainFlameArena extends ArcadeEffectsGame {
  _WordRainFlameArena({
    required super.accentColor,
    required super.secondaryColor,
    required this.onDropletTapped,
    required this.onTargetMissed,
  });

  final void Function(WordPairItem item, bool isGolden, Vector2 worldPos)
      onDropletTapped;
  final void Function(Vector2 pos) onTargetMissed;

  final List<_RainDropletComponent> _activeDroplets = [];
  String? _activeTargetRussian;
  bool _waveResolved = false;

  void clearDroplets() {
    for (final d in List<_RainDropletComponent>.from(_activeDroplets)) {
      d.removeFromParent();
    }
    _activeDroplets.clear();
  }

  void spawnWave({
    required List<WordPairItem> items,
    required String targetRussian,
    required int waveNumber,
  }) {
    clearDroplets();
    _activeTargetRussian = targetRussian;
    _waveResolved = false;

    final w = hasLayout && size.x > 100 ? size.x : 380.0;
    final rng = math.Random();
    final laneWidth = w / items.length;
    final baseSpeed = 58.0 + math.min(75.0, waveNumber * 6.5);

    const dropletColors = [
      Color(0xFF0EA5E9),
      Color(0xFF8B5CF6),
      Color(0xFF10B981),
      Color(0xFFEC4899),
    ];

    for (var i = 0; i < items.length; i++) {
      final isGolden = items[i].russian == targetRussian && rng.nextInt(4) == 0;
      final drop = _RainDropletComponent(
        item: items[i],
        color: isGolden
            ? const Color(0xFFF59E0B)
            : dropletColors[i % dropletColors.length],
        isGolden: isGolden,
        startPos: Vector2(
          laneWidth * i + laneWidth / 2,
          -36.0 - rng.nextDouble() * 65.0,
        ),
        fallSpeed: baseSpeed + rng.nextDouble() * 18.0,
        swayPhase: rng.nextDouble() * math.pi * 2,
        onTap: (d) {
          if (_waveResolved) return;
          _waveResolved = true;
          final pos = d.position.clone();
          clearDroplets();
          onDropletTapped(d.item, d.isGolden, pos);
        },
        onMissedBottom: (d) {
          if (_waveResolved) return;
          if (d.item.russian == _activeTargetRussian) {
            _waveResolved = true;
            final pos = Vector2(d.position.x, size.y - 24);
            clearDroplets();
            onTargetMissed(pos);
          } else {
            d.removeFromParent();
            _activeDroplets.remove(d);
          }
        },
      );
      _activeDroplets.add(drop);
      add(drop);
    }
  }
}

class _RainDropletComponent extends PositionComponent
    with TapCallbacks, HasGameReference<_WordRainFlameArena> {
  _RainDropletComponent({
    required this.item,
    required this.color,
    required this.isGolden,
    required Vector2 startPos,
    required this.fallSpeed,
    required this.swayPhase,
    required this.onTap,
    required this.onMissedBottom,
  }) : super(
          position: startPos,
          size: Vector2(126, 52),
          anchor: Anchor.center,
        );

  final WordPairItem item;
  final Color color;
  final bool isGolden;
  final double fallSpeed;
  final double swayPhase;
  final void Function(_RainDropletComponent) onTap;
  final void Function(_RainDropletComponent) onMissedBottom;

  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    position.y += fallSpeed * dt;
    position.x += math.sin(_time * 2.4 + swayPhase) * 22 * dt;

    final maxX = math.max(80.0, game.size.x - 66);
    position.x = position.x.clamp(66.0, maxX);

    if (game.hasLayout && position.y > game.size.y - 16) {
      onMissedBottom(this);
    }
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(26));

    // Glowing droplet shadow/aura
    canvas.drawRRect(
      rrect.inflate(3),
      Paint()
        ..color = color.withValues(alpha: isGolden ? 0.45 : 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        color.withValues(alpha: 0.92),
        Color.lerp(color, Colors.black, 0.28)!.withValues(alpha: 0.95),
      ],
    );
    canvas.drawRRect(rrect, Paint()..shader = gradient.createShader(rect));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isGolden ? 2.2 : 1.4
        ..color = Colors.white.withValues(alpha: isGolden ? 0.9 : 0.55),
    );

    final painter = TextPainter(
      text: TextSpan(
        text: item.stressed,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.x - 16);

    painter.paint(
      canvas,
      Offset((size.x - painter.width) / 2, (size.y - painter.height) / 2),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    onTap(this);
  }
}
