import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Aliased as [WarmCard] — high-performance 60 fps Warm Human Design surface
/// featuring sunlit warm paper gradients, soft sand borders, and diffused
/// warm-brown elevation shadows (with zero expensive `BackdropFilter` GPU blur).
typedef WarmCard = GlassContainer;

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(GlassTokens.radiusLg),
    ),
    this.blurSigma = 0.0,
    this.tintColor,
    this.tintOpacity = 0.10,
    this.elevated = false,
    this.borderWidth = GlassTokens.borderStroke,
    this.showShadow = true,
    this.useBackdropFilter = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final double tintOpacity;
  final bool elevated;
  final double borderWidth;
  final bool showShadow;
  final bool useBackdropFilter;

  @override
  Widget build(BuildContext context) {
    final theme = context.glass;
    final topColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(
              alpha: (tintOpacity * (theme.isDark ? 0.55 : 0.45)).clamp(0.03, 0.25),
            ),
            elevated ? theme.surfaceFillElevated : theme.surfaceFillTop,
          )
        : (elevated ? theme.surfaceFillElevated : theme.surfaceFillTop);
    final bottomColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(
              alpha: (tintOpacity * 0.28).clamp(0.02, 0.16),
            ),
            theme.surfaceFillBottom,
          )
        : theme.surfaceFillBottom;

    final borderColor = tintColor != null
        ? Color.lerp(theme.borderHighlight, tintColor!, 0.28)!
        : theme.borderHighlight;

    final effectiveShadowColor = tintColor != null
        ? Color.lerp(theme.shadowColor, tintColor!, 0.16)!
            .withValues(alpha: theme.isDark ? 0.30 : 0.14)
        : theme.shadowColor;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: borderWidth),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: effectiveShadowColor,
                  blurRadius: elevated ? 20 : 12,
                  spreadRadius: -2,
                  offset: Offset(0, elevated ? 7 : 4),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.zero,
        child: child,
      ),
    );
  }
}

/// Convenience card wrapper around [GlassContainer] / [WarmCard].
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.tintColor,
    this.tintOpacity = 0.10,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(GlassTokens.radiusLg),
    ),
    this.blurSigma = 0.0,
    this.elevated = false,
    this.useBackdropFilter = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final double tintOpacity;
  final BorderRadius borderRadius;
  final double blurSigma;
  final bool elevated;
  final bool useBackdropFilter;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final container = GlassContainer(
      padding: padding,
      margin: margin,
      tintColor: tintColor,
      tintOpacity: tintOpacity,
      borderRadius: borderRadius,
      elevated: elevated,
      child: child,
    );

    if (onTap == null) return RepaintBoundary(child: container);

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: container,
        ),
      ),
    );
  }
}
