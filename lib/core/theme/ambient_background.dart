import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Smoothly animated multi-layered mesh gradient backdrop tailored for 120fps
/// GPU layer compositing without per-frame shader allocations.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: GlassTokens.ambientDuration,
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AmbientBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    return ColoredBox(
      color: glass.meshBase,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final size = math.max(w, h);

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _AnimatedMeshBlob(
                      controller: _controller,
                      baseLeft: w * 0.18 - size * 0.65,
                      baseTop: h * 0.16 - size * 0.65,
                      diameter: size * 1.3,
                      dxAmp: 28,
                      dyAmp: 24,
                      phaseOffset: 0.0,
                      color: glass.meshSapphire
                          .withValues(alpha: glass.isDark ? 0.50 : 0.70),
                    ),
                    _AnimatedMeshBlob(
                      controller: _controller,
                      baseLeft: w * 0.84 - size * 0.6,
                      baseTop: h * 0.34 - size * 0.6,
                      diameter: size * 1.2,
                      dxAmp: -26,
                      dyAmp: -20,
                      phaseOffset: 1.4,
                      color: glass.meshViolet
                          .withValues(alpha: glass.isDark ? 0.42 : 0.62),
                    ),
                    _AnimatedMeshBlob(
                      controller: _controller,
                      baseLeft: w * 0.42 - size * 0.55,
                      baseTop: h * 0.88 - size * 0.55,
                      diameter: size * 1.1,
                      dxAmp: 20,
                      dyAmp: -22,
                      phaseOffset: 2.8,
                      color: glass.meshAmber
                          .withValues(alpha: glass.isDark ? 0.28 : 0.58),
                    ),
                    _AnimatedMeshBlob(
                      controller: _controller,
                      baseLeft: w * 0.12 - size * 0.45,
                      baseTop: h * 0.68 - size * 0.45,
                      diameter: size * 0.9,
                      dxAmp: -18,
                      dyAmp: 18,
                      phaseOffset: 4.1,
                      color: (glass.isDark
                              ? const Color(0xFFEC4899)
                              : const Color(0xFFFBCFE8))
                          .withValues(alpha: glass.isDark ? 0.18 : 0.48),
                    ),
                  ],
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AnimatedMeshBlob extends StatelessWidget {
  const _AnimatedMeshBlob({
    required this.controller,
    required this.baseLeft,
    required this.baseTop,
    required this.diameter,
    required this.dxAmp,
    required this.dyAmp,
    required this.phaseOffset,
    required this.color,
  });

  final AnimationController controller;
  final double baseLeft;
  final double baseTop;
  final double diameter;
  final double dxAmp;
  final double dyAmp;
  final double phaseOffset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final blob = RepaintBoundary(
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color,
                color.withValues(alpha: color.a * 0.35),
                color.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.52, 1.0],
            ),
          ),
        ),
      ),
    );

    return Positioned(
      left: baseLeft,
      top: baseTop,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final angle = controller.value * math.pi * 2 + phaseOffset;
          return Transform.translate(
            offset: Offset(
              math.cos(angle) * dxAmp,
              math.sin(angle) * dyAmp,
            ),
            child: child,
          );
        },
        child: blob,
      ),
    );
  }
}
