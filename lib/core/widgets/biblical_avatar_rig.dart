import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/avatar/data/avatar_models.dart';
import '../../features/avatar/providers/avatar_provider.dart';
import '../audio/audio_providers.dart';
import '../audio/ui_sound_service.dart';
import '../audio/wav_synth_generator.dart';
import '../theme/app_motion.dart';
import '../theme/liquid_glass.dart';

export '../../features/avatar/data/avatar_models.dart'
    show
        AvatarFrame,
        AvatarProp,
        AvatarTunicDye,
        BiblicalHeroId,
        UserAvatarConfig;

/// Backwards-compatible alias preserving `BiblicalCharacterId` across callers.
typedef BiblicalCharacterId = BiblicalHeroId;

enum MascotEmotion {
  idle,
  thinking,
  speaking,
  happy,
  celebrating,
  encouraging,
}

typedef CustomAvatarRigBuilder = Widget Function(
  BuildContext context,
  UserAvatarConfig config,
  MascotEmotion emotion,
  double size,
);

/// Watches [avatarConfigProvider] to display the player's customized animated
/// Biblical character consistently across HUD, Profile, Lessons, Arcade & Share Cards.
class UserBiblicalAvatar extends ConsumerWidget {
  const UserBiblicalAvatar({
    super.key,
    this.emotion = MascotEmotion.idle,
    this.size = 76,
    this.showFrame = true,
    this.speechBubbleText,
    this.syncWithTts = false,
    this.heroTag,
    this.onTapOverride,
  });

  final MascotEmotion emotion;
  final double size;
  final bool showFrame;
  final String? speechBubbleText;
  final bool syncWithTts;
  final String? heroTag;
  final VoidCallback? onTapOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(avatarConfigProvider);
    final rig = BiblicalAvatarRig(
      config: config,
      emotion: emotion,
      size: size,
      showFrame: showFrame,
      speechBubbleText: speechBubbleText,
      syncWithTts: syncWithTts,
      onTapOverride: onTapOverride,
    );
    if (heroTag == null) return rig;
    return Hero(tag: heroTag!, child: rig);
  }
}

/// Legacy companion widget wrapper keeping existing mascot call sites seamless
/// while powered by the upgraded 8-hero [BiblicalAvatarRig].
class BiblicalMascotWidget extends StatelessWidget {
  const BiblicalMascotWidget({
    super.key,
    required this.character,
    this.emotion = MascotEmotion.idle,
    this.size = 96,
    this.speechBubbleText,
    this.syncWithTts = true,
    this.showFrame = false,
  });

  final BiblicalHeroId character;
  final MascotEmotion emotion;
  final double size;
  final String? speechBubbleText;
  final bool syncWithTts;
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final defaultConfig = UserAvatarConfig(
      hero: character,
      tunic: switch (character) {
        BiblicalHeroId.lamb => AvatarTunicDye.sunlitLinen,
        BiblicalHeroId.shepherd => AvatarTunicDye.oliveMeadow,
        BiblicalHeroId.noah => AvatarTunicDye.galileanBlue,
        BiblicalHeroId.ruth => AvatarTunicDye.royalPurple,
        BiblicalHeroId.david => AvatarTunicDye.oliveMeadow,
        BiblicalHeroId.esther => AvatarTunicDye.royalPurple,
        BiblicalHeroId.daniel => AvatarTunicDye.galileanBlue,
        BiblicalHeroId.peter => AvatarTunicDye.terracottaClay,
      },
      prop: switch (character) {
        BiblicalHeroId.lamb => AvatarProp.shepherdStaff,
        BiblicalHeroId.shepherd => AvatarProp.shepherdStaff,
        BiblicalHeroId.noah => AvatarProp.whiteDove,
        BiblicalHeroId.ruth => AvatarProp.ancientScroll,
        BiblicalHeroId.david => AvatarProp.goldenHarp,
        BiblicalHeroId.esther => AvatarProp.oliveBranch,
        BiblicalHeroId.daniel => AvatarProp.clayOilLamp,
        BiblicalHeroId.peter => AvatarProp.galileanSailboat,
      },
    );

    return BiblicalAvatarRig(
      config: defaultConfig,
      emotion: emotion,
      size: size,
      showFrame: showFrame,
      speechBubbleText: speechBubbleText,
      syncWithTts: syncWithTts,
    );
  }
}

/// Layered 60 fps animated vector Biblical avatar rig wrapped in a
/// [RepaintBoundary] supporting breathing, blinking, living medallion auras,
/// 8 Biblical heroes, 6 tunics, 8 animated props, TTS lip-sync, and tap-to-boop.
class BiblicalAvatarRig extends ConsumerStatefulWidget {
  const BiblicalAvatarRig({
    super.key,
    required this.config,
    this.emotion = MascotEmotion.idle,
    this.size = 96,
    this.showFrame = true,
    this.speechBubbleText,
    this.syncWithTts = true,
    this.onTapOverride,
    this.customRigBuilder,
  });

  final UserAvatarConfig config;
  final MascotEmotion emotion;
  final double size;
  final bool showFrame;
  final String? speechBubbleText;
  final bool syncWithTts;
  final VoidCallback? onTapOverride;
  final CustomAvatarRigBuilder? customRigBuilder;

  @override
  ConsumerState<BiblicalAvatarRig> createState() => _BiblicalAvatarRigState();
}

class _BiblicalAvatarRigState extends ConsumerState<BiblicalAvatarRig>
    with TickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  late final AnimationController _bounceCtrl;
  late final AnimationController _talkCtrl;
  late final AnimationController _auraCtrl;

  Timer? _blinkTimer;
  bool _isBlinking = false;
  bool _isWinking = false;
  int _boopIndex = 0;
  String? _boopOverrideText;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );

    _talkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..repeat(reverse: true);

    _auraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat();

    _scheduleBlink();
  }

  void _scheduleBlink() {
    final rng = math.Random();
    final delayMs = 2600 + rng.nextInt(2600);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _isBlinking = false);
        _scheduleBlink();
      });
    });
  }

  @override
  void didUpdateWidget(covariant BiblicalAvatarRig oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.emotion != oldWidget.emotion &&
        (widget.emotion == MascotEmotion.happy ||
            widget.emotion == MascotEmotion.celebrating)) {
      _bounceCtrl.forward(from: 0);
    }
    if (widget.config != oldWidget.config) {
      _boopOverrideText = null;
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breathCtrl.dispose();
    _bounceCtrl.dispose();
    _talkCtrl.dispose();
    _auraCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    try {
      ref.read(uiSoundServiceProvider).play(UiSoundEffect.mascotBoop);
    } catch (_) {}

    _bounceCtrl.forward(from: 0);
    final phrases = widget.config.hero.boopPhrases;
    setState(() {
      _isWinking = true;
      _boopOverrideText = phrases[_boopIndex % phrases.length];
      _boopIndex++;
    });
    Future<void>.delayed(const Duration(milliseconds: 360), () {
      if (mounted) setState(() => _isWinking = false);
    });
    widget.onTapOverride?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.customRigBuilder != null) {
      return widget.customRigBuilder!(
        context,
        widget.config,
        widget.emotion,
        widget.size,
      );
    }

    final glass = context.glass;
    final ttsPlaying = widget.syncWithTts &&
        ref.watch(ttsPlaybackProvider.select((s) => s.isPlaying));
    final effectiveEmotion =
        ttsPlaying ? MascotEmotion.speaking : widget.emotion;
    final reduced = AppMotion.respectReducedMotion(context);
    final bubbleText = _boopOverrideText ?? widget.speechBubbleText;

    final rig = RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleTap,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _breathCtrl,
              _bounceCtrl,
              _talkCtrl,
              _auraCtrl,
            ]),
            builder: (context, _) {
              final breathVal = reduced ? 0.5 : _breathCtrl.value;
              final breath = 0.98 + (breathVal * 0.04);
              final bounceWave = math.sin(_bounceCtrl.value * math.pi);
              final jumpY = reduced
                  ? 0.0
                  : (effectiveEmotion == MascotEmotion.celebrating
                      ? -5.0 * breathVal - (9.0 * bounceWave)
                      : -10.0 * bounceWave);
              final scaleX = 1.0 + (0.07 * bounceWave);
              final scaleY = breath - (0.05 * bounceWave);

              final tilt = reduced
                  ? 0.0
                  : switch (effectiveEmotion) {
                      MascotEmotion.thinking => -0.06,
                      MascotEmotion.encouraging =>
                        0.05 * math.sin(breathVal * math.pi),
                      _ => 0.0,
                    };

              return SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (widget.showFrame)
                      SizedBox(
                        width: widget.size,
                        height: widget.size,
                        child: CustomPaint(
                          painter: _AvatarFramePainter(
                            frame: widget.config.frame,
                            phase: reduced ? 0.25 : _auraCtrl.value,
                          ),
                        ),
                      ),
                    Transform.translate(
                      offset: Offset(0, jumpY),
                      child: Transform.rotate(
                        angle: tilt,
                        child: Transform.scale(
                          scaleX: scaleX,
                          scaleY: scaleY,
                          child: SizedBox(
                            width: widget.showFrame
                                ? widget.size * 0.84
                                : widget.size,
                            height: widget.showFrame
                                ? widget.size * 0.84
                                : widget.size,
                            child: CustomPaint(
                              painter: _BiblicalAvatarPainter(
                                config: widget.config,
                                emotion: effectiveEmotion,
                                isBlinking: _isBlinking,
                                isWinking: _isWinking,
                                talkPhase: _talkCtrl.value,
                                propBob: breathVal,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    if (bubbleText == null || bubbleText.isEmpty) {
      return rig;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        rig,
        const SizedBox(width: 10),
        Flexible(
          child: GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            tintColor: glass.accentSapphire,
            tintOpacity: 0.14,
            showShadow: false,
            child: Text(
              bubbleText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
            ),
          )
              .animate(key: ValueKey(bubbleText))
              .fadeIn(duration: 180.ms)
              .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),
        ),
      ],
    );
  }
}

class _AvatarFramePainter extends CustomPainter {
  const _AvatarFramePainter({
    required this.frame,
    required this.phase,
  });

  final AvatarFrame frame;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Base soft medallion backdrop
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [frame.primary, Color.lerp(frame.primary, frame.secondary, 0.36)!],
        ).createShader(rect),
    );

    switch (frame) {
      case AvatarFrame.warmParchmentGlow:
        canvas.drawCircle(
          center,
          radius - 1,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.8, radius * 0.06)
            ..color = frame.secondary.withValues(alpha: 0.72),
        );
      case AvatarFrame.morningSunbeams:
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(phase * math.pi * 2);
        final rayPaint = Paint()
          ..color = frame.secondary.withValues(alpha: 0.25)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(2.0, radius * 0.12);
        for (var i = 0; i < 8; i++) {
          final a = i * (math.pi / 4);
          canvas.drawLine(
            Offset(math.cos(a) * radius * 0.45, math.sin(a) * radius * 0.45),
            Offset(math.cos(a) * radius * 0.92, math.sin(a) * radius * 0.92),
            rayPaint,
          );
        }
        canvas.restore();
        canvas.drawCircle(
          center,
          radius - 1,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, radius * 0.07)
            ..color = frame.secondary,
        );
      case AvatarFrame.oliveWreath:
        canvas.drawCircle(
          center,
          radius - 1,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, radius * 0.06)
            ..color = frame.secondary.withValues(alpha: 0.7),
        );
        final leafPaint = Paint()..color = frame.secondary;
        for (final side in [-1.0, 1.0]) {
          for (var i = 0; i < 4; i++) {
            final a = math.pi * 0.55 + side * (0.28 + i * 0.36);
            final p = Offset(
              center.dx + math.cos(a) * (radius * 0.86),
              center.dy + math.sin(a) * (radius * 0.86),
            );
            canvas.save();
            canvas.translate(p.dx, p.dy);
            canvas.rotate(a + side * 0.4);
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset.zero,
                width: radius * 0.22,
                height: radius * 0.11,
              ),
              leafPaint,
            );
            canvas.restore();
          }
        }
      case AvatarFrame.starryBethlehemNight:
        final starPaint = Paint()..color = frame.secondary;
        for (var i = 0; i < 5; i++) {
          final a = -math.pi * 0.85 + i * 0.42;
          final twinkle = 0.65 + 0.35 * math.sin((phase * 2 * math.pi) + i * 1.4);
          final pos = Offset(
            center.dx + math.cos(a) * radius * 0.78,
            center.dy + math.sin(a) * radius * 0.78,
          );
          canvas.drawCircle(pos, radius * 0.045 * twinkle, starPaint);
        }
        canvas.drawCircle(
          center,
          radius - 1,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.2, radius * 0.08)
            ..color = frame.secondary,
        );
      case AvatarFrame.goldenArch:
        canvas.drawCircle(
          center,
          radius - 2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.5, radius * 0.09)
            ..color = frame.secondary,
        );
        canvas.drawCircle(
          center,
          radius * 0.82,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, radius * 0.03)
            ..color = const Color(0xFFFBBF24),
        );
      case AvatarFrame.candlelightHalo:
        final pulse = math.sin(phase * math.pi * 2) * 0.04;
        canvas.drawCircle(
          center,
          radius * (0.90 + pulse),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.5, radius * 0.09)
            ..color = frame.secondary.withValues(alpha: 0.85),
        );
        final emberPaint = Paint()
          ..color = const Color(0xFFFDE047).withValues(alpha: 0.9);
        canvas.drawCircle(
          Offset(center.dx - radius * 0.62, center.dy - radius * 0.62),
          radius * 0.055,
          emberPaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.66, center.dy - radius * 0.52),
          radius * 0.045,
          emberPaint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarFramePainter oldDelegate) =>
      frame != oldDelegate.frame || phase != oldDelegate.phase;
}

class _BiblicalAvatarPainter extends CustomPainter {
  const _BiblicalAvatarPainter({
    required this.config,
    required this.emotion,
    required this.isBlinking,
    required this.isWinking,
    required this.talkPhase,
    required this.propBob,
  });

  final UserAvatarConfig config;
  final MascotEmotion emotion;
  final bool isBlinking;
  final bool isWinking;
  final double talkPhase;
  final double propBob;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.34;

    // 1. Soft Ground Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.91),
        width: size.width * 0.60,
        height: size.height * 0.10,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.14),
    );

    // 2. Body & Tunic / Wool (colored cleanly by AvatarTunicDye)
    _paintBody(canvas, cx, cy, r);

    // 3. Head & Hero-specific Hair / Crown / Ears / Beard / Scarf
    final headCenter = Offset(cx, cy - r * 0.28);
    _paintHeadAndFeatures(canvas, headCenter, r);

    // 4. Eyes & Eyebrows
    _paintEyes(canvas, headCenter, r);

    // 5. Mouth (emotion + TTS lip-sync)
    _paintMouth(canvas, headCenter, r);

    // 6. Floating / Held Biblical Prop + Joy Sparkles
    _paintPropAndSparkles(canvas, cx, cy, r);
  }

  void _paintBody(Canvas canvas, double cx, double cy, double r) {
    final hero = config.hero;
    final tunicColor = hero == BiblicalHeroId.lamb &&
            config.tunic == AvatarTunicDye.sunlitLinen
        ? const Color(0xFFFFFBF0)
        : config.tunic.primary;
    final trimColor = config.tunic.trim;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 0.56),
        width: r * 1.48,
        height: r * 1.15,
      ),
      Radius.circular(r * 0.55),
    );
    canvas.drawRRect(bodyRect, Paint()..color = tunicColor);

    if (hero == BiblicalHeroId.lamb) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.16),
            width: r * 1.05,
            height: r * 0.24,
          ),
          Radius.circular(r * 0.12),
        ),
        Paint()..color = trimColor,
      );
    } else {
      // Diagonal mantle sash / belt trim
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.54),
            width: r * 1.42,
            height: r * 0.20,
          ),
          Radius.circular(r * 0.09),
        ),
        Paint()..color = trimColor,
      );
    }
  }

  void _paintHeadAndFeatures(Canvas canvas, Offset headCenter, double r) {
    final hero = config.hero;
    if (hero == BiblicalHeroId.lamb) {
      final earPaint = Paint()..color = const Color(0xFFFDE68A);
      final earWiggle = (propBob - 0.5) * 0.15;
      for (final sign in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(
          headCenter.dx + sign * r * 0.92,
          headCenter.dy - r * 0.05,
        );
        canvas.rotate(sign * (0.45 + earWiggle));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.55,
            height: r * 0.30,
          ),
          earPaint,
        );
        canvas.restore();
      }
      final woolPaint = Paint()..color = const Color(0xFFFFFDF7);
      for (final dx in [-0.45, 0.0, 0.45]) {
        canvas.drawCircle(
          Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.65),
          r * 0.38,
          woolPaint,
        );
      }
      canvas.drawCircle(
        headCenter,
        r * 0.78,
        Paint()..color = const Color(0xFFFFEDD5),
      );
      return;
    }

    // Human skin face
    final skinPaint = Paint()..color = const Color(0xFFFED7AA);
    canvas.drawCircle(headCenter, r * 0.78, skinPaint);

    switch (hero) {
      case BiblicalHeroId.shepherd:
        final hair = Paint()..color = const Color(0xFF92400E);
        for (final dx in [-0.48, -0.16, 0.16, 0.48]) {
          canvas.drawCircle(
            Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.60),
            r * 0.30,
            hair,
          );
        }
        // Woven shepherd headband
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(headCenter.dx, headCenter.dy - r * 0.44),
              width: r * 1.46,
              height: r * 0.18,
            ),
            Radius.circular(r * 0.09),
          ),
          Paint()..color = config.tunic.trim,
        );
      case BiblicalHeroId.david:
        final hair = Paint()..color = const Color(0xFF78350F);
        for (final dx in [-0.45, -0.15, 0.15, 0.45]) {
          canvas.drawCircle(
            Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.62),
            r * 0.32,
            hair,
          );
        }
      case BiblicalHeroId.noah:
        final beard = Paint()..color = const Color(0xFFE2E8F0);
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: r * 0.80),
          0.15,
          math.pi - 0.30,
          true,
          beard,
        );
        canvas.drawCircle(
          Offset(headCenter.dx, headCenter.dy - r * 0.62),
          r * 0.30,
          beard,
        );
      case BiblicalHeroId.ruth:
        final scarf = Paint()..color = const Color(0xFFF59E0B);
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: r * 0.84),
          math.pi,
          math.pi,
          true,
          scarf,
        );
      case BiblicalHeroId.esther:
        final hair = Paint()..color = const Color(0xFF432818);
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: r * 0.83),
          math.pi * 0.92,
          math.pi * 1.16,
          false,
          hair,
        );
        // Delicate golden Queen's tiara
        final crownPath = Path()
          ..moveTo(headCenter.dx - r * 0.45, headCenter.dy - r * 0.64)
          ..lineTo(headCenter.dx - r * 0.25, headCenter.dy - r * 0.96)
          ..lineTo(headCenter.dx, headCenter.dy - r * 0.78)
          ..lineTo(headCenter.dx + r * 0.25, headCenter.dy - r * 0.96)
          ..lineTo(headCenter.dx + r * 0.45, headCenter.dy - r * 0.64)
          ..close();
        canvas.drawPath(crownPath, Paint()..color = const Color(0xFFFBBF24));
      case BiblicalHeroId.daniel:
        final hair = Paint()..color = const Color(0xFF292524);
        for (final dx in [-0.42, 0.0, 0.42]) {
          canvas.drawCircle(
            Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.60),
            r * 0.30,
            hair,
          );
        }
        // Trim scholarly beard accent
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: r * 0.78),
          0.55,
          math.pi - 1.10,
          false,
          Paint()
            ..color = const Color(0xFF44403C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (r * 0.14).clamp(2.5, 5.5)
            ..strokeCap = StrokeCap.round,
        );
      case BiblicalHeroId.peter:
        final beard = Paint()..color = const Color(0xFF64748B);
        canvas.drawArc(
          Rect.fromCircle(center: headCenter, radius: r * 0.80),
          0.20,
          math.pi - 0.40,
          true,
          beard,
        );
        for (final dx in [-0.36, 0.0, 0.36]) {
          canvas.drawCircle(
            Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.62),
            r * 0.28,
            beard,
          );
        }
      case BiblicalHeroId.lamb:
        break;
    }
  }

  void _paintEyes(Canvas canvas, Offset headCenter, double r) {
    final eyeY = headCenter.dy - r * 0.08;
    final leftX = headCenter.dx - r * 0.30;
    final rightX = headCenter.dx + r * 0.30;

    final cheekPaint = Paint()
      ..color = const Color(0xFFFB7185).withValues(alpha: 0.34);
    canvas.drawCircle(
      Offset(leftX - r * 0.10, eyeY + r * 0.24),
      r * 0.13,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(rightX + r * 0.10, eyeY + r * 0.24),
      r * 0.13,
      cheekPaint,
    );

    final eyeLinePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (r * 0.08).clamp(1.8, 3.5)
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 2; i++) {
      final ex = i == 0 ? leftX : rightX;
      final closed = isBlinking || (isWinking && i == 1);

      if (emotion == MascotEmotion.happy ||
          emotion == MascotEmotion.celebrating) {
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(ex, eyeY + r * 0.04),
            width: r * 0.28,
            height: r * 0.24,
          ),
          math.pi,
          math.pi,
          false,
          eyeLinePaint,
        );
      } else if (closed) {
        canvas.drawLine(
          Offset(ex - r * 0.12, eyeY),
          Offset(ex + r * 0.12, eyeY),
          eyeLinePaint,
        );
      } else {
        final pupilOffset = emotion == MascotEmotion.thinking
            ? Offset(r * 0.04, -r * 0.04)
            : Offset.zero;
        canvas.drawCircle(
          Offset(ex, eyeY),
          r * 0.15,
          Paint()..color = const Color(0xFF0F172A),
        );
        canvas.drawCircle(
          Offset(ex - r * 0.04, eyeY - r * 0.05) + pupilOffset,
          r * 0.055,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  void _paintMouth(Canvas canvas, Offset headCenter, double r) {
    final mouthCenter = Offset(headCenter.dx, headCenter.dy + r * 0.24);
    final mouthPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (r * 0.075).clamp(1.8, 3.0)
      ..strokeCap = StrokeCap.round;

    if (emotion == MascotEmotion.speaking) {
      final openHeight = r * (0.08 + talkPhase * 0.16);
      canvas.drawOval(
        Rect.fromCenter(
          center: mouthCenter,
          width: r * 0.26,
          height: openHeight,
        ),
        Paint()..color = const Color(0xFFBE123C),
      );
    } else if (emotion == MascotEmotion.happy ||
        emotion == MascotEmotion.celebrating) {
      canvas.drawArc(
        Rect.fromCenter(center: mouthCenter, width: r * 0.34, height: r * 0.24),
        0.1,
        math.pi - 0.2,
        true,
        Paint()..color = const Color(0xFFBE123C),
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: mouthCenter, width: r * 0.30, height: r * 0.18),
        0.15,
        math.pi - 0.3,
        false,
        mouthPaint,
      );
    }
  }

  void _paintPropAndSparkles(
    Canvas canvas,
    double cx,
    double cy,
    double r,
  ) {
    final bobOffset = (propBob - 0.5) * 4.5;
    final anchor = Offset(cx + r * 0.90, cy + r * 0.32 + bobOffset);

    switch (config.prop) {
      case AvatarProp.shepherdStaff:
        final staffPaint = Paint()
          ..color = const Color(0xFF92400E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (r * 0.11).clamp(2.0, 4.0)
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          anchor + Offset(0, -r * 0.35),
          anchor + Offset(0, r * 0.45),
          staffPaint,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: anchor + Offset(-r * 0.13, -r * 0.35),
            width: r * 0.26,
            height: r * 0.24,
          ),
          math.pi,
          math.pi,
          false,
          staffPaint,
        );
      case AvatarProp.whiteDove:
        final dovePos = anchor + Offset(0, -r * 0.20);
        canvas.drawOval(
          Rect.fromCenter(center: dovePos, width: r * 0.42, height: r * 0.25),
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          dovePos + Offset(r * 0.17, -r * 0.10),
          r * 0.12,
          Paint()..color = Colors.white,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: dovePos + Offset(-r * 0.06, -r * 0.14),
            width: r * 0.24,
            height: r * 0.14,
          ),
          Paint()..color = const Color(0xFFF1F5F9),
        );
      case AvatarProp.oliveBranch:
        canvas.drawLine(
          anchor + Offset(-r * 0.15, r * 0.22),
          anchor + Offset(r * 0.18, -r * 0.24),
          Paint()
            ..color = const Color(0xFF78350F)
            ..strokeWidth = 2.2,
        );
        for (final dy in [-0.14, 0.0, 0.14]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: anchor + Offset(r * 0.04, r * dy),
              width: r * 0.24,
              height: r * 0.12,
            ),
            Paint()..color = const Color(0xFF2F8F6B),
          );
        }
      case AvatarProp.clayOilLamp:
        canvas.drawCircle(
          anchor + Offset(0, -r * 0.26),
          r * 0.18,
          Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.45),
        );
        canvas.drawCircle(
          anchor + Offset(0, -r * 0.24),
          r * 0.09,
          Paint()..color = const Color(0xFFFBBF24),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: anchor + Offset(0, r * 0.02),
              width: r * 0.36,
              height: r * 0.28,
            ),
            Radius.circular(r * 0.12),
          ),
          Paint()..color = const Color(0xFFC86D51),
        );
      case AvatarProp.ancientScroll:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: anchor,
              width: r * 0.36,
              height: r * 0.46,
            ),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFFFDE047),
        );
        canvas.drawLine(
          anchor + Offset(-r * 0.10, -r * 0.05),
          anchor + Offset(r * 0.10, -r * 0.05),
          Paint()
            ..color = const Color(0xFF92400E)
            ..strokeWidth = 1.6,
        );
      case AvatarProp.goldenHarp:
        canvas.drawArc(
          Rect.fromCenter(
            center: anchor,
            width: r * 0.46,
            height: r * 0.60,
          ),
          -math.pi / 2,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
        for (final dx in [-0.08, 0.0, 0.08]) {
          canvas.drawLine(
            anchor + Offset(dx * r, -r * 0.22),
            anchor + Offset(dx * r, r * 0.22),
            Paint()
              ..color = const Color(0xFFFDE68A)
              ..strokeWidth = 1.1,
          );
        }
      case AvatarProp.mustardSprout:
        canvas.drawLine(
          anchor + Offset(0, r * 0.22),
          anchor + Offset(0, -r * 0.14),
          Paint()
            ..color = const Color(0xFF15803D)
            ..strokeWidth = 2.4,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: anchor + Offset(-r * 0.14, -r * 0.12),
            width: r * 0.26,
            height: r * 0.14,
          ),
          Paint()..color = const Color(0xFF22C55E),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: anchor + Offset(r * 0.14, -r * 0.16),
            width: r * 0.26,
            height: r * 0.14,
          ),
          Paint()..color = const Color(0xFF4ADE80),
        );
      case AvatarProp.galileanSailboat:
        final sail = Path()
          ..moveTo(anchor.dx, anchor.dy - r * 0.34)
          ..lineTo(anchor.dx + r * 0.26, anchor.dy + r * 0.06)
          ..lineTo(anchor.dx - r * 0.16, anchor.dy + r * 0.06)
          ..close();
        canvas.drawPath(sail, Paint()..color = Colors.white);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: anchor + Offset(r * 0.04, r * 0.16),
              width: r * 0.44,
              height: r * 0.16,
            ),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF92400E),
        );
    }

    if (emotion == MascotEmotion.happy || emotion == MascotEmotion.celebrating) {
      final starPaint = Paint()..color = const Color(0xFFFACC15);
      canvas.drawCircle(
        Offset(cx - r * 0.95, cy - r * 0.85 + bobOffset),
        r * 0.11,
        starPaint,
      );
      canvas.drawCircle(
        Offset(cx + r * 0.95, cy - r * 0.78 - bobOffset),
        r * 0.13,
        starPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BiblicalAvatarPainter oldDelegate) =>
      config != oldDelegate.config ||
      emotion != oldDelegate.emotion ||
      isBlinking != oldDelegate.isBlinking ||
      isWinking != oldDelegate.isWinking ||
      talkPhase != oldDelegate.talkPhase ||
      propBob != oldDelegate.propBob;
}
