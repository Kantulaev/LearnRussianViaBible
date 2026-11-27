import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/audio_providers.dart';
import '../audio/ui_sound_service.dart';
import '../audio/wav_synth_generator.dart';
import '../theme/liquid_glass.dart';

enum BiblicalCharacterId {
  lamb(
    displayName: 'Barnaby',
    role: 'Little Lamb Mascot',
    boopPhrases: [
      'You’ve got this!',
      'Every verse brings light!',
      'Tap any word to hear it!',
      'Baa-rilliant progress!',
    ],
  ),
  david(
    displayName: 'David',
    role: 'Psalms & Poetry',
    boopPhrases: [
      'Sing it with joy!',
      'Notice the rhythm in Russian!',
      'Great ear for melody!',
    ],
  ),
  noah(
    displayName: 'Noah',
    role: 'Genesis Mentor',
    boopPhrases: [
      'Steady steps build wisdom!',
      'In the beginning — В начале!',
      'Keep your streak sailing!',
    ],
  ),
  ruth(
    displayName: 'Ruth',
    role: 'Dialogues & Gospels',
    boopPhrases: [
      'Kindness in every word!',
      'You’re reading real Scripture!',
      'Try reading it aloud!',
    ],
  );

  const BiblicalCharacterId({
    required this.displayName,
    required this.role,
    required this.boopPhrases,
  });

  final String displayName;
  final String role;
  final List<String> boopPhrases;

  static BiblicalCharacterId forUnit({
    required String bookUsfm,
    int? unitNumber,
  }) {
    final upper = bookUsfm.toUpperCase();
    if (upper == 'PSA' || upper == 'PRO' || upper == 'ECC' || upper == 'ISA') {
      return BiblicalCharacterId.david;
    }
    if (upper == 'GEN' || upper == 'EXO' || upper == 'DEU') {
      return BiblicalCharacterId.noah;
    }
    if (upper == 'RUT' ||
        upper == 'JHN' ||
        upper == 'LUK' ||
        upper == 'MRK' ||
        upper == 'ACT') {
      return BiblicalCharacterId.ruth;
    }
    if (unitNumber == 1) return BiblicalCharacterId.noah;
    if (unitNumber == 2) return BiblicalCharacterId.ruth;
    if (unitNumber == 3) return BiblicalCharacterId.david;
    return BiblicalCharacterId.lamb;
  }
}

enum MascotEmotion {
  idle,
  thinking,
  speaking,
  happy,
  celebrating,
  encouraging,
}

/// Expressive, multi-layered 60fps animated Duolingo-style Biblical character
/// widget with automatic blinking, rhythmic breathing, squash-and-stretch
/// physics, TTS lip-sync, and interactive tap-to-boop reactions.
class BiblicalMascotWidget extends ConsumerStatefulWidget {
  const BiblicalMascotWidget({
    super.key,
    required this.character,
    this.emotion = MascotEmotion.idle,
    this.size = 96,
    this.speechBubbleText,
    this.syncWithTts = true,
  });

  final BiblicalCharacterId character;
  final MascotEmotion emotion;
  final double size;
  final String? speechBubbleText;
  final bool syncWithTts;

  @override
  ConsumerState<BiblicalMascotWidget> createState() =>
      _BiblicalMascotWidgetState();
}

class _BiblicalMascotWidgetState extends ConsumerState<BiblicalMascotWidget>
    with TickerProviderStateMixin {
  late final AnimationController _breathController;
  late final AnimationController _bounceController;
  late final AnimationController _talkController;

  Timer? _blinkTimer;
  bool _isBlinking = false;
  bool _isWinking = false;
  int _boopIndex = 0;
  String? _boopOverrideText;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _talkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..repeat(reverse: true);

    _scheduleBlink();
  }

  void _scheduleBlink() {
    final rng = math.Random();
    final delayMs = 2800 + rng.nextInt(2700);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      setState(() => _isBlinking = true);
      Future<void>.delayed(const Duration(milliseconds: 130), () {
        if (!mounted) return;
        setState(() => _isBlinking = false);
        _scheduleBlink();
      });
    });
  }

  @override
  void didUpdateWidget(covariant BiblicalMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.emotion != oldWidget.emotion &&
        (widget.emotion == MascotEmotion.happy ||
            widget.emotion == MascotEmotion.celebrating)) {
      _bounceController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breathController.dispose();
    _bounceController.dispose();
    _talkController.dispose();
    super.dispose();
  }

  void _handleBoop() {
    try {
      ref.read(uiSoundServiceProvider).play(UiSoundEffect.mascotBoop);
    } catch (_) {}

    _bounceController.forward(from: 0);
    final phrases = widget.character.boopPhrases;
    setState(() {
      _isWinking = true;
      _boopOverrideText = phrases[_boopIndex % phrases.length];
      _boopIndex++;
    });
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      if (mounted) setState(() => _isWinking = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final ttsPlaying = widget.syncWithTts &&
        ref.watch(ttsPlaybackProvider.select((s) => s.isPlaying));
    final effectiveEmotion =
        ttsPlaying ? MascotEmotion.speaking : widget.emotion;

    final bubbleText = _boopOverrideText ?? widget.speechBubbleText;

    final mascotRig = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _handleBoop,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _breathController,
            _bounceController,
            _talkController,
          ]),
          builder: (context, _) {
            final breath = 0.98 + (_breathController.value * 0.04);
            final bounceWave = math.sin(_bounceController.value * math.pi);
            final jumpY = effectiveEmotion == MascotEmotion.celebrating
                ? -6.0 * _breathController.value - (10.0 * bounceWave)
                : -12.0 * bounceWave;
            final scaleX = 1.0 + (0.08 * bounceWave);
            final scaleY = breath - (0.06 * bounceWave);

            final tilt = switch (effectiveEmotion) {
              MascotEmotion.thinking => -0.07,
              MascotEmotion.encouraging => 0.06 * math.sin(_breathController.value * math.pi),
              _ => 0.0,
            };

            return Transform.translate(
              offset: Offset(0, jumpY),
              child: Transform.rotate(
                angle: tilt,
                child: Transform.scale(
                  scaleX: scaleX,
                  scaleY: scaleY,
                  child: SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: CustomPaint(
                      painter: _BiblicalCharacterPainter(
                        character: widget.character,
                        emotion: effectiveEmotion,
                        isBlinking: _isBlinking,
                        isWinking: _isWinking,
                        talkPhase: _talkController.value,
                        propBob: _breathController.value,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    if (bubbleText == null || bubbleText.isEmpty) {
      return mascotRig;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        mascotRig,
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
              .fadeIn(duration: 200.ms)
              .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),
        ),
      ],
    );
  }
}

class _BiblicalCharacterPainter extends CustomPainter {
  const _BiblicalCharacterPainter({
    required this.character,
    required this.emotion,
    required this.isBlinking,
    required this.isWinking,
    required this.talkPhase,
    required this.propBob,
  });

  final BiblicalCharacterId character;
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
        center: Offset(cx, size.height * 0.92),
        width: size.width * 0.62,
        height: size.height * 0.10,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    // 2. Body & Tunic / Wool
    _paintBody(canvas, size, cx, cy, r);

    // 3. Head & Character-specific Hair / Ears / Beard / Scarf
    final headCenter = Offset(cx, cy - r * 0.28);
    _paintHeadAndFeatures(canvas, size, headCenter, r);

    // 4. Eyes & Eyebrows
    _paintEyes(canvas, headCenter, r);

    // 5. Mouth (emotion + TTS lip-sync)
    _paintMouth(canvas, headCenter, r);

    // 6. Iconic Prop + Floating Sparkles
    _paintPropAndSparkles(canvas, size, cx, cy, r);
  }

  void _paintBody(Canvas canvas, Size size, double cx, double cy, double r) {
    final tunicColor = switch (character) {
      BiblicalCharacterId.lamb => const Color(0xFFFFFBF0),
      BiblicalCharacterId.david => const Color(0xFF10B981),
      BiblicalCharacterId.noah => const Color(0xFF2563EB),
      BiblicalCharacterId.ruth => const Color(0xFF9333EA),
    };

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 0.56),
        width: r * 1.48,
        height: r * 1.15,
      ),
      Radius.circular(r * 0.55),
    );
    canvas.drawRRect(bodyRect, Paint()..color = tunicColor);

    if (character == BiblicalCharacterId.lamb) {
      // Sky-blue ribbon scarf
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.16),
            width: r * 1.05,
            height: r * 0.24,
          ),
          Radius.circular(r * 0.12),
        ),
        Paint()..color = const Color(0xFF38BDF8),
      );
    } else if (character == BiblicalCharacterId.david) {
      // Golden sash
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.55),
            width: r * 1.44,
            height: r * 0.18,
          ),
          Radius.circular(r * 0.08),
        ),
        Paint()..color = const Color(0xFFFACC15),
      );
    }
  }

  void _paintHeadAndFeatures(
    Canvas canvas,
    Size size,
    Offset headCenter,
    double r,
  ) {
    if (character == BiblicalCharacterId.lamb) {
      // Floppy lamb ears
      final earPaint = Paint()..color = const Color(0xFFFDE68A);
      final earWiggle = (propBob - 0.5) * 0.15;
      for (final sign in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(headCenter.dx + sign * r * 0.92, headCenter.dy - r * 0.05);
        canvas.rotate(sign * (0.45 + earWiggle));
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 0.55, height: r * 0.30),
          earPaint,
        );
        canvas.restore();
      }
      // Fluffy cloud wool crown
      final woolPaint = Paint()..color = const Color(0xFFFFFDF7);
      for (final dx in [-0.45, 0.0, 0.45]) {
        canvas.drawCircle(
          Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.65),
          r * 0.38,
          woolPaint,
        );
      }
      // Peachy face
      canvas.drawCircle(
        headCenter,
        r * 0.78,
        Paint()..color = const Color(0xFFFFEDD5),
      );
      return;
    }

    // Human skin face
    canvas.drawCircle(
      headCenter,
      r * 0.78,
      Paint()..color = const Color(0xFFFED7AA),
    );

    if (character == BiblicalCharacterId.david) {
      final hair = Paint()..color = const Color(0xFF78350F);
      for (final dx in [-0.45, -0.15, 0.15, 0.45]) {
        canvas.drawCircle(
          Offset(headCenter.dx + dx * r, headCenter.dy - r * 0.62),
          r * 0.32,
          hair,
        );
      }
    } else if (character == BiblicalCharacterId.noah) {
      // Kind rounded white-silver beard & hair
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
    } else if (character == BiblicalCharacterId.ruth) {
      // Terracotta/amber woven headscarf
      final scarf = Paint()..color = const Color(0xFFF59E0B);
      canvas.drawArc(
        Rect.fromCircle(center: headCenter, radius: r * 0.84),
        math.pi,
        math.pi,
        true,
        scarf,
      );
    }
  }

  void _paintEyes(Canvas canvas, Offset headCenter, double r) {
    final eyeY = headCenter.dy - r * 0.08;
    final leftX = headCenter.dx - r * 0.30;
    final rightX = headCenter.dx + r * 0.30;

    // Rosy cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFB7185).withValues(alpha: 0.35);
    canvas.drawCircle(Offset(leftX - r * 0.10, eyeY + r * 0.24), r * 0.13, cheekPaint);
    canvas.drawCircle(Offset(rightX + r * 0.10, eyeY + r * 0.24), r * 0.13, cheekPaint);

    final eyeLinePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (r * 0.08).clamp(1.8, 3.5)
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 2; i++) {
      final ex = i == 0 ? leftX : rightX;
      final closed = isBlinking || (isWinking && i == 1);

      if (emotion == MascotEmotion.happy || emotion == MascotEmotion.celebrating) {
        // Joyful ^ ^ crescent eyes
        canvas.drawArc(
          Rect.fromCenter(center: Offset(ex, eyeY + r * 0.04), width: r * 0.28, height: r * 0.24),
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
        // Big glossy eyes with specular highlight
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
    Size size,
    double cx,
    double cy,
    double r,
  ) {
    final bobOffset = (propBob - 0.5) * 4.0;

    if (character == BiblicalCharacterId.david) {
      // Miniature golden harp
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx + r * 0.85, cy + r * 0.40 + bobOffset),
          width: r * 0.48,
          height: r * 0.62,
        ),
        -math.pi / 2,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    } else if (character == BiblicalCharacterId.noah) {
      // Tiny white dove near shoulder
      final dovePos = Offset(cx + r * 0.88, cy + r * 0.10 + bobOffset);
      canvas.drawOval(
        Rect.fromCenter(center: dovePos, width: r * 0.42, height: r * 0.26),
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        dovePos + Offset(r * 0.18, -r * 0.10),
        r * 0.12,
        Paint()..color = Colors.white,
      );
    } else if (character == BiblicalCharacterId.ruth) {
      // Golden scroll
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx + r * 0.82, cy + r * 0.45 + bobOffset),
            width: r * 0.36,
            height: r * 0.44,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFFDE047),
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
  bool shouldRepaint(covariant _BiblicalCharacterPainter oldDelegate) =>
      character != oldDelegate.character ||
      emotion != oldDelegate.emotion ||
      isBlinking != oldDelegate.isBlinking ||
      isWinking != oldDelegate.isWinking ||
      talkPhase != oldDelegate.talkPhase ||
      propBob != oldDelegate.propBob;
}
