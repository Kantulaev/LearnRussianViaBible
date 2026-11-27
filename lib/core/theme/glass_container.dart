import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Core Apple Liquid Glass surface primitive featuring optional backdrop blur,
/// translucent fill, inner specular highlight, soft diffused shadow,
/// and a directional light-refraction border.
///
/// Set [useBackdropFilter] to `false` for high-density scrolling list items to
/// preserve locked 120fps frame times while keeping full Liquid Glass styling.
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
    this.blurSigma = GlassTokens.blurCard,
    this.tintColor,
    this.tintOpacity = 0.14,
    this.elevated = false,
    this.borderWidth = GlassTokens.borderStroke,
    this.showShadow = true,
    this.useBackdropFilter = true,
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
    final glass = context.glass;
    final topColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(alpha: tintOpacity + (glass.isDark ? 0.04 : 0.02)),
            elevated ? glass.surfaceFillElevated : glass.surfaceFillTop,
          )
        : (elevated ? glass.surfaceFillElevated : glass.surfaceFillTop);
    final bottomColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(alpha: tintOpacity * 0.55),
            glass.surfaceFillBottom,
          )
        : glass.surfaceFillBottom;

    final borderTopLeft = tintColor != null
        ? Color.lerp(glass.borderHighlight, tintColor!, 0.35)!
        : glass.borderHighlight;
    final borderMid = tintColor != null
        ? Color.lerp(glass.borderMid, tintColor!, 0.25)!
        : glass.borderMid;
    final borderBottomRight = tintColor != null
        ? Color.lerp(glass.borderFade, tintColor!, 0.15)!
        : glass.borderFade;

    final effectiveShadowColor = tintColor != null
        ? tintColor!.withValues(alpha: glass.isDark ? 0.22 : 0.16)
        : glass.shadowColor;

    final paintedContent = CustomPaint(
      painter: _DirectionalGlassBorderPainter(
        borderRadius: borderRadius,
        strokeWidth: borderWidth,
        highlightColor: borderTopLeft,
        midColor: borderMid,
        fadeColor: borderBottomRight,
        innerSpecularColor: glass.innerSpecular,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topColor, bottomColor],
          ),
        ),
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: showShadow
          ? BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: effectiveShadowColor,
                  blurRadius: elevated ? 28 : 18,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ],
            )
          : null,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: useBackdropFilter
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: paintedContent,
              )
            : paintedContent,
      ),
    );
  }
}

/// Convenience card wrapper around [GlassContainer] with standard padding.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.tintColor,
    this.tintOpacity = 0.14,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(GlassTokens.radiusLg),
    ),
    this.blurSigma = GlassTokens.blurCard,
    this.elevated = false,
    this.useBackdropFilter = true,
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
      blurSigma: blurSigma,
      elevated: elevated,
      useBackdropFilter: useBackdropFilter,
      child: child,
    );

    if (onTap == null) return container;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: container,
      ),
    );
  }
}

class _DirectionalGlassBorderPainter extends CustomPainter {
  const _DirectionalGlassBorderPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.highlightColor,
    required this.midColor,
    required this.fadeColor,
    required this.innerSpecularColor,
  });

  final BorderRadius borderRadius;
  final double strokeWidth;
  final Color highlightColor;
  final Color midColor;
  final Color fadeColor;
  final Color innerSpecularColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    final innerRect = rect.deflate(strokeWidth);
    final innerRRect = borderRadius.toRRect(innerRect);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [
          innerSpecularColor,
          innerSpecularColor.withValues(alpha: 0.0),
        ],
      ).createShader(innerRect);
    canvas.drawRRect(innerRRect, innerPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [highlightColor, midColor, fadeColor],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect.deflate(strokeWidth / 2), borderPaint);
  }

  @override
  bool shouldRepaint(covariant _DirectionalGlassBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.midColor != midColor ||
        oldDelegate.fadeColor != fadeColor ||
        oldDelegate.innerSpecularColor != innerSpecularColor;
  }
}
