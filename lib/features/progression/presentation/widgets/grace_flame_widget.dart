import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_motion.dart';
import '../../grace_flame_controller.dart';

/// Animated warm Clay Oil Lamp ("Grace Flame / Lamp of Focus") displaying
/// `radiant`, `steady`, `gentle`, or `ember` states at 60 fps inside a
/// [RepaintBoundary] without heavy blur filters.
class GraceFlameWidget extends StatefulWidget {
  const GraceFlameWidget({
    super.key,
    required this.snapshot,
    this.compact = false,
    this.onTap,
  });

  final GraceFlameSnapshot snapshot;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<GraceFlameWidget> createState() => _GraceFlameWidgetState();
}

class _GraceFlameWidgetState extends State<GraceFlameWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flickerCtrl;

  @override
  void initState() {
    super.initState();
    _flickerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _flickerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fState = widget.snapshot.flameState;
    final tint = switch (fState) {
      GraceFlameState.radiant => const Color(0xFFD99B26),
      GraceFlameState.steady => const Color(0xFFE58F32),
      GraceFlameState.gentle => const Color(0xFFC86D51),
      GraceFlameState.ember => const Color(0xFFAE5241),
    };

    Widget lamp = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flickerCtrl,
        builder: (context, _) => SizedBox(
          width: widget.compact ? 26 : 36,
          height: widget.compact ? 26 : 36,
          child: CustomPaint(
            painter: _ClayOilLampPainter(
              flameState: fState,
              phase: AppMotion.respectReducedMotion(context)
                  ? 0.5
                  : _flickerCtrl.value,
            ),
          ),
        ),
      ),
    );

    if (widget.snapshot.justRekindledTick > 0) {
      lamp = lamp
          .animate(key: ValueKey('rekindle_${widget.snapshot.justRekindledTick}'))
          .scale(
            begin: const Offset(0.85, 0.85),
            end: const Offset(1.0, 1.0),
            duration: 380.ms,
            curve: AppMotion.springCurve,
          );
    } else if (widget.snapshot.justDimmedTick > 0) {
      lamp = lamp
          .animate(key: ValueKey('dim_${widget.snapshot.justDimmedTick}'))
          .shakeX(hz: 3, amount: 2.5, duration: 240.ms);
    }

    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 9 : 12,
        vertical: widget.compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: Color.lerp(Colors.white, tint, 0.14),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(
          color: tint.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          lamp,
          const SizedBox(width: 6),
          Text(
            fState.label,
            style: TextStyle(
              fontSize: widget.compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF2B2118),
            ),
          ),
        ],
      ),
    );

    if (widget.onTap == null) return pill;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: widget.onTap, child: pill),
    );
  }
}

class _ClayOilLampPainter extends CustomPainter {
  const _ClayOilLampPainter({
    required this.flameState,
    required this.phase,
  });

  final GraceFlameState flameState;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final breathe = math.sin(phase * math.pi * 2);

    // Subtle warm glow behind flame
    final glowScale = switch (flameState) {
      GraceFlameState.radiant => 1.0,
      GraceFlameState.steady => 0.80,
      GraceFlameState.gentle => 0.58,
      GraceFlameState.ember => 0.40,
    };

    final glowColor = flameState == GraceFlameState.ember
        ? const Color(0xFFEA580C)
        : const Color(0xFFF59E0B);

    canvas.drawCircle(
      Offset(cx, h * 0.36),
      w * (0.34 * glowScale + 0.03 * breathe),
      Paint()..color = glowColor.withValues(alpha: 0.24 * glowScale),
    );

    // Rising golden ember motes on radiant/rekindled state
    if (flameState == GraceFlameState.radiant) {
      final dotPaint = Paint()
        ..color = const Color(0xFFFDE047).withValues(alpha: 0.82);
      canvas.drawCircle(
        Offset(cx - w * 0.16, h * (0.18 - 0.05 * phase)),
        w * 0.045,
        dotPaint,
      );
      canvas.drawCircle(
        Offset(cx + w * 0.18, h * (0.24 - 0.07 * (1 - phase))),
        w * 0.038,
        dotPaint,
      );
    }

    // Flame teardrop (scales by warmth state, always visible down to warm ember)
    final flameHeight = h * (0.24 + 0.18 * glowScale + 0.02 * breathe);
    final flameWidth = w * (0.18 + 0.12 * glowScale);
    final wickTip = Offset(cx, h * 0.52);

    final flamePath = Path()
      ..moveTo(wickTip.dx, wickTip.dy)
      ..quadraticBezierTo(
        wickTip.dx - flameWidth,
        wickTip.dy - flameHeight * 0.38,
        wickTip.dx + breathe * w * 0.03,
        wickTip.dy - flameHeight,
      )
      ..quadraticBezierTo(
        wickTip.dx + flameWidth,
        wickTip.dy - flameHeight * 0.38,
        wickTip.dx,
        wickTip.dy,
      )
      ..close();

    canvas.drawPath(
      flamePath,
      Paint()
        ..color = switch (flameState) {
          GraceFlameState.radiant => const Color(0xFFF59E0B),
          GraceFlameState.steady => const Color(0xFFEB8A2C),
          GraceFlameState.gentle => const Color(0xFFDE7442),
          GraceFlameState.ember => const Color(0xFFD95B38),
        },
    );

    // Inner bright core
    final innerPath = Path()
      ..moveTo(wickTip.dx, wickTip.dy - h * 0.02)
      ..quadraticBezierTo(
        wickTip.dx - flameWidth * 0.48,
        wickTip.dy - flameHeight * 0.25,
        wickTip.dx,
        wickTip.dy - flameHeight * 0.55,
      )
      ..quadraticBezierTo(
        wickTip.dx + flameWidth * 0.48,
        wickTip.dy - flameHeight * 0.25,
        wickTip.dx,
        wickTip.dy - h * 0.02,
      )
      ..close();

    canvas.drawPath(
      innerPath,
      Paint()
        ..color = flameState == GraceFlameState.ember
            ? const Color(0xFFFCD34D).withValues(alpha: 0.72)
            : const Color(0xFFFFFBEB),
    );

    // Warm Clay Oil Pitcher Base
    final clayBowl = Path()
      ..moveTo(cx - w * 0.28, h * 0.58)
      ..lineTo(cx + w * 0.28, h * 0.58)
      ..quadraticBezierTo(cx + w * 0.33, h * 0.74, cx + w * 0.18, h * 0.86)
      ..lineTo(cx - w * 0.18, h * 0.86)
      ..quadraticBezierTo(cx - w * 0.33, h * 0.74, cx - w * 0.28, h * 0.58)
      ..close();
    canvas.drawPath(clayBowl, Paint()..color = const Color(0xFFC86D51));

    // Rim highlight + subtle curved handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.57),
          width: w * 0.62,
          height: h * 0.09,
        ),
        Radius.circular(h * 0.045),
      ),
      Paint()..color = const Color(0xFF9F4F36),
    );
  }

  @override
  bool shouldRepaint(covariant _ClayOilLampPainter oldDelegate) =>
      oldDelegate.flameState != flameState || oldDelegate.phase != phase;
}
