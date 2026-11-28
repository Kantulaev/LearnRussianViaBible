import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Calm, warm sunlit parchment / evening candlelight background engineered for
/// silky 60 fps mobile & iOS Safari rendering with zero heavy GPU blur loops.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = context.glass;

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.isDark
                ? const [
                    Color(0xFF221D1A),
                    Color(0xFF1A1614),
                    Color(0xFF171311),
                  ]
                : const [
                    Color(0xFFFFFDF9),
                    Color(0xFFFAF6F0),
                    Color(0xFFF5EDE2),
                  ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft warm radial morning glow at top center
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.75),
                      radius: 1.05,
                      colors: [
                        theme.accentAmber.withValues(
                          alpha: theme.isDark ? 0.08 : 0.09,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
