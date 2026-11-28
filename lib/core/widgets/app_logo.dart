import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Warm Human Design vector brand emblem: a sunlit honey-gold rounded badge
/// framing an open Bible whose pages radiate gentle morning light rays.
class AppLogoWidget extends StatelessWidget {
  const AppLogoWidget({
    super.key,
    this.size = 44,
    this.showShadow = true,
  });

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE89B48),
            Color(0xFFD9822B),
          ],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFFD9822B).withValues(alpha: 0.32),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.1),
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _AppLogoPainter(),
      ),
    );
  }
}

class _AppLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Gentle morning sunbeams above the open book
    final rayPaint = Paint()
      ..color = const Color(0xFFFFF8EC).withValues(alpha: 0.85)
      ..strokeWidth = math.max(1.5, w * 0.05)
      ..strokeCap = StrokeCap.round;

    const angles = [-math.pi * 0.72, -math.pi * 0.5, -math.pi * 0.28];
    for (final a in angles) {
      final r1 = w * 0.19;
      final r2 = w * 0.29;
      final origin = Offset(cx, h * 0.44);
      canvas.drawLine(
        origin + Offset(math.cos(a) * r1, math.sin(a) * r1),
        origin + Offset(math.cos(a) * r2, math.sin(a) * r2),
        rayPaint,
      );
    }

    // Open Bible left & right organic curved pages
    final pagePaint = Paint()
      ..color = const Color(0xFFFFFBF4)
      ..style = PaintingStyle.fill;

    final leftPage = Path()
      ..moveTo(cx - w * 0.02, h * 0.44)
      ..quadraticBezierTo(cx - w * 0.17, h * 0.37, cx - w * 0.30, h * 0.43)
      ..lineTo(cx - w * 0.30, h * 0.72)
      ..quadraticBezierTo(cx - w * 0.16, h * 0.67, cx - w * 0.02, h * 0.75)
      ..close();

    final rightPage = Path()
      ..moveTo(cx + w * 0.02, h * 0.44)
      ..quadraticBezierTo(cx + w * 0.17, h * 0.37, cx + w * 0.30, h * 0.43)
      ..lineTo(cx + w * 0.30, h * 0.72)
      ..quadraticBezierTo(cx + w * 0.16, h * 0.67, cx + w * 0.02, h * 0.75)
      ..close();

    canvas.drawPath(leftPage, pagePaint);
    canvas.drawPath(rightPage, pagePaint);

    // Subtle olive-gold bookmark ribbon at bottom center
    final ribbonPaint = Paint()..color = const Color(0xFF2F8F6B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.77),
          width: math.max(2.0, w * 0.07),
          height: h * 0.11,
        ),
        Radius.circular(w * 0.02),
      ),
      ribbonPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
