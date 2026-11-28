import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// Unified Warm Human Motion tokens, organic curves, reduced-motion checks,
/// and reusable GPU-light animated building blocks (60 fps on iOS Safari).
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration ceremony = Duration(milliseconds: 650);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve springCurve = Curves.easeOutBack;

  static const SpringDescription warmSpring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 24.0,
  );

  /// Respects OS / browser "Prefer Reduced Motion" accessibility settings.
  static bool respectReducedMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  static Duration effectiveDuration(BuildContext context, Duration target) {
    return respectReducedMotion(context) ? Duration.zero : target;
  }
}

/// Smoothly counts up or down whenever [value] changes instead of snapping.
class AnimatedCountText extends StatelessWidget {
  const AnimatedCountText({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 520),
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
  });

  final int value;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final effectiveDur = AppMotion.effectiveDuration(context, duration);
    if (effectiveDur == Duration.zero) {
      return Text(
        '$prefix$value$suffix',
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      );
    }

    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: value, end: value),
      duration: effectiveDur,
      curve: AppMotion.easeOut,
      builder: (context, current, _) => Text(
        '$prefix$current$suffix',
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}

/// Smooth spring-animated XP progress bar with a subtle warm sheen highlight.
class ShimmeringXpBar extends StatelessWidget {
  const ShimmeringXpBar({
    super.key,
    required this.progress,
    this.height = 10,
    this.trackColor,
    this.gradientColors = const [
      Color(0xFF3A82A8),
      Color(0xFF2F8F6B),
      Color(0xFFD99B26),
    ],
  });

  final double progress;
  final double height;
  final Color? trackColor;
  final List<Color> gradientColors;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.respectReducedMotion(context);
    final clamped = progress.clamp(0.0, 1.0);
    final effectiveTrack =
        trackColor ?? const Color(0xFFE7DDD0).withValues(alpha: 0.72);

    Widget fillBar = Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: gradientColors,
        ),
      ),
    );

    if (!reduced && clamped > 0.02) {
      fillBar = fillBar
          .animate(onPlay: (c) => c.repeat())
          .shimmer(
            duration: 2100.ms,
            color: Colors.white.withValues(alpha: 0.34),
          );
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: height,
          width: double.infinity,
          color: effectiveTrack,
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: AppMotion.effectiveDuration(
              context,
              const Duration(milliseconds: 420),
            ),
            curve: AppMotion.easeOut,
            alignment: Alignment.centerLeft,
            widthFactor: clamped > 0 ? clamped.clamp(0.04, 1.0) : 0.0,
            child: fillBar,
          ),
        ),
      ),
    );
  }
}

/// Gentle floating `+XP` pill badge that drifts up and sparkles into view.
class FloatingXpPill extends StatelessWidget {
  const FloatingXpPill({
    super.key,
    required this.xp,
    this.label = 'XP',
  });

  final int xp;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        gradient: const LinearGradient(
          colors: [Color(0xFFF5B041), Color(0xFFD9822B)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD9822B).withValues(alpha: 0.32),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        '+$xp $label',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 180.ms)
        .moveY(begin: 10, end: 0, duration: 360.ms, curve: AppMotion.springCurve);
  }
}
