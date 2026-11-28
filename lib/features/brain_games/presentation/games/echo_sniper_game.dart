import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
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

class EchoSniperGameView extends ConsumerStatefulWidget {
  const EchoSniperGameView({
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
  ConsumerState<EchoSniperGameView> createState() => _EchoSniperGameViewState();
}

class _EchoSniperGameViewState extends ConsumerState<EchoSniperGameView> {
  static const int _totalRounds = 10;

  late _EchoSniperFlameArena _arena;
  int _round = 0;
  int _score = 0;
  int _combo = 0;
  int _focusSparks = 3;
  int _hits = 0;
  int _attempts = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  String? _clueFeedback;
  MascotEmotion _emotion = MascotEmotion.thinking;

  WordPairItem? get _target =>
      widget.wordPool.isEmpty ? null : widget.wordPool[_round % widget.wordPool.length];

  @override
  void initState() {
    super.initState();
    _initArena();
  }

  void _initArena() {
    _arena = _EchoSniperFlameArena(
      accentColor: MiniGameType.echoSniper.colorA,
      secondaryColor: MiniGameType.echoSniper.colorB,
      onOrbSniped: _handleOrbSniped,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRound());
  }

  void _startRound() {
    if (!mounted || _finished || _target == null) return;
    final target = _target!;
    final rng = math.Random();
    final decoys = widget.wordPool
        .where((w) => w.russian != target.russian)
        .toList()
      ..shuffle(rng);
    final options = <WordPairItem>[target, ...decoys.take(4)]..shuffle(rng);
    _arena.spawnTargets(options);
    _speakTarget(speed: 1.0);
  }

  void _speakTarget({required double speed}) {
    final target = _target;
    if (target == null) return;
    ref
        .read(audioServiceProvider)
        .speak(target.russian, languageCode: 'rus', speed: speed);
  }

  void _handleOrbSniped(WordPairItem item, Vector2 worldPos) {
    if (_finished || _target == null) return;
    _attempts++;

    if (item.russian == _target!.russian) {
      _hits++;
      _combo++;
      final pts = 15 * (1 + (_combo ~/ 3));
      _score += pts;
      _arena.spawnBurst(worldPos, color: const Color(0xFF10B981), count: 24);
      _arena.spawnFloatingText(
        worldPos,
        '+$pts BULLSEYE!',
        color: const Color(0xFF6EE7B7),
      );
      _arena.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);

      setState(() {
        _clueFeedback = '${item.stressed} — ${item.english}';
        _emotion = MascotEmotion.happy;
      });
      Future<void>.delayed(const Duration(milliseconds: 520), () {
        if (!mounted || _finished) return;
        if (_round + 1 >= _totalRounds) {
          _finishGame();
        } else {
          setState(() {
            _round++;
            _clueFeedback = null;
            _emotion = MascotEmotion.thinking;
          });
          _startRound();
        }
      });
    } else {
      _combo = 0;
      _focusSparks = math.max(0, _focusSparks - 1);
      _arena.setFeverMode(false);
      _arena.triggerShake(intensity: 9);
      _arena.spawnBurst(worldPos, color: const Color(0xFFF43F5E), count: 14);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);
      if (_focusSparks <= 0) {
        _finishGame();
      }
    }
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    _arena.clearTargets();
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
      _round = 0;
      _score = 0;
      _combo = 0;
      _focusSparks = 3;
      _hits = 0;
      _attempts = 0;
      _finished = false;
      _clueFeedback = null;
      _emotion = MascotEmotion.thinking;
      _initArena();
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final acc = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.space &&
            !_finished) {
          _speakTarget(speed: 1.0);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: MiniGameScaffold(
        gameType: MiniGameType.echoSniper,
        mascotCharacter: BiblicalCharacterId.david,
        score: _score,
        combo: _combo,
        focusSparks: _focusSparks,
        progressFraction: (_round + (_finished ? 1 : 0)) / _totalRounds,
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Column(
            children: [
              GlassContainer(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                tintColor: MiniGameType.echoSniper.colorA,
                tintOpacity: 0.16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.radio,
                      color: MiniGameType.echoSniper.colorA,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _clueFeedback ??
                            'Listen carefully & tap the drifting Russian orb!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(GlassTokens.radiusLg),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(GlassTokens.radiusLg),
                      border: Border.all(color: glass.borderMid),
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF10B981).withValues(alpha: 0.16),
                          const Color(0xFF0F172A).withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                    child: GameWidget(game: _arena),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      tintColor: MiniGameType.echoSniper.colorA,
                      tintOpacity: 0.28,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      onPressed: () => _speakTarget(speed: 1.0),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.volume2, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Replay Audio (Space)',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GlassButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    onPressed: () => _speakTarget(speed: 0.65),
                    child: const Row(
                      children: [
                        Icon(LucideIcons.turtle, size: 18),
                        SizedBox(width: 6),
                        Text(
                          '0.65x',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EchoSniperFlameArena extends ArcadeEffectsGame {
  _EchoSniperFlameArena({
    required super.accentColor,
    required super.secondaryColor,
    required this.onOrbSniped,
  });

  final void Function(WordPairItem item, Vector2 worldPos) onOrbSniped;
  final List<_TargetOrbComponent> _orbs = [];
  double _ringPhase = 0;

  void clearTargets() {
    for (final orb in List<_TargetOrbComponent>.from(_orbs)) {
      orb.removeFromParent();
    }
    _orbs.clear();
  }

  void spawnTargets(List<WordPairItem> items) {
    clearTargets();
    final w = hasLayout && size.x > 100 ? size.x : 380.0;
    final h = hasLayout && size.y > 100 ? size.y : 360.0;
    final center = Vector2(w / 2, h / 2);
    final rx = math.min(w, h) * 0.34;
    final ry = math.min(w, h) * 0.30;

    const palette = [
      Color(0xFF10B981),
      Color(0xFF0EA5E9),
      Color(0xFF8B5CF6),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
    ];

    for (var i = 0; i < items.length; i++) {
      final angle = (math.pi * 2 * i) / items.length;
      final orb = _TargetOrbComponent(
        item: items[i],
        color: palette[i % palette.length],
        orbitCenter: center,
        orbitRadiusX: rx,
        orbitRadiusY: ry,
        initialAngle: angle,
        onTap: (o) => onOrbSniped(o.item, o.position.clone()),
      );
      _orbs.add(orb);
      add(orb);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _ringPhase = (_ringPhase + dt * 0.8) % 1.0;
    if (hasLayout && _orbs.isNotEmpty) {
      final center = Vector2(size.x / 2, size.y / 2);
      final rx = math.min(size.x, size.y) * 0.34;
      final ry = math.min(size.x, size.y) * 0.30;
      for (final o in _orbs) {
        o.orbitCenter = center;
        o.orbitRadiusX = rx;
        o.orbitRadiusY = ry;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (hasLayout) {
      final center = Offset(size.x / 2, size.y / 2);
      final maxR = math.min(size.x, size.y) * 0.45;
      for (var i = 0; i < 3; i++) {
        final t = (_ringPhase + i / 3) % 1.0;
        final radius = maxR * t;
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = const Color(0xFF10B981).withValues(alpha: (1.0 - t) * 0.4),
        );
      }
      canvas.drawCircle(
        center,
        14,
        Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.45),
      );
    }
    super.render(canvas);
  }
}

class _TargetOrbComponent extends PositionComponent with TapCallbacks {
  _TargetOrbComponent({
    required this.item,
    required this.color,
    required this.orbitCenter,
    required this.orbitRadiusX,
    required this.orbitRadiusY,
    required this.initialAngle,
    required this.onTap,
  }) : _angle = initialAngle,
       super(size: Vector2(118, 50), anchor: Anchor.center);

  final WordPairItem item;
  final Color color;
  Vector2 orbitCenter;
  double orbitRadiusX;
  double orbitRadiusY;
  final double initialAngle;
  final void Function(_TargetOrbComponent) onTap;
  double _angle;

  @override
  void update(double dt) {
    super.update(dt);
    _angle += dt * 0.55;
    position.setValues(
      orbitCenter.x + math.cos(_angle) * orbitRadiusX,
      orbitCenter.y + math.sin(_angle) * orbitRadiusY,
    );
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(25));
    canvas.drawRRect(
      rrect.inflate(3),
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.92),
            Color.lerp(color, Colors.black, 0.25)!,
          ],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.6),
    );

    final painter = TextPainter(
      text: TextSpan(
        text: item.stressed,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.x - 14);
    painter.paint(
      canvas,
      Offset((size.x - painter.width) / 2, (size.y - painter.height) / 2),
    );
  }

  @override
  void onTapDown(TapDownEvent event) => onTap(this);
}
