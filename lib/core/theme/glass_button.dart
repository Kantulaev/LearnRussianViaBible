import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'glass_container.dart';
import 'glass_tokens.dart';

/// Tactile Liquid Glass button with press-scale spring physics, mobile haptics,
/// and Web/Desktop hover feedback.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.tintColor,
    this.tintOpacity = 0.22,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.borderRadius = const BorderRadius.all(
      Radius.circular(GlassTokens.radiusMd),
    ),
    this.isLoading = false,
    this.expand = false,
    this.blurSigma = GlassTokens.blurSubtle,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color? tintColor;
  final double tintOpacity;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final bool isLoading;
  final bool expand;
  final double blurSigma;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _triggerHaptic() {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final effectiveTint = widget.tintColor;
    final hoverBoost = _isHovered && _enabled ? 0.08 : 0.0;

    final content = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: _enabled ? 1.0 : 0.5,
      child: AnimatedScale(
        scale: _isPressed && _enabled ? 0.96 : (_isHovered && _enabled ? 1.01 : 1.0),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: GlassContainer(
          width: widget.expand ? double.infinity : null,
          padding: widget.padding,
          borderRadius: widget.borderRadius,
          blurSigma: widget.blurSigma,
          tintColor: effectiveTint ?? ( _isHovered ? glass.accentSapphire : null ),
          tintOpacity: effectiveTint != null
              ? widget.tintOpacity + hoverBoost
              : (_isHovered ? 0.09 : 0.0),
          elevated: _isHovered,
          child: Center(
            widthFactor: widget.expand ? null : 1.0,
            child: widget.isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: glass.textPrimary,
                    ),
                  )
                : DefaultTextStyle.merge(
                    style: TextStyle(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    child: widget.child,
                  ),
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: GlassTokens.minTouchTarget,
          minHeight: GlassTokens.minTouchTarget,
        ),
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _isPressed = false) : null,
        onTap: _enabled
            ? () {
                _triggerHaptic();
                widget.onPressed?.call();
              }
            : null,
        child: content,
        ),
      ),
    );
  }
}

/// Circular or squircle icon button in Liquid Glass styling.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.tintColor,
    this.size = 44,
    this.iconSize = 20,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? tintColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final button = GlassButton(
      onPressed: onPressed,
      tintColor: tintColor,
      tintOpacity: tintColor != null ? 0.2 : 0.0,
      padding: EdgeInsets.zero,
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusPill),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          icon,
          size: iconSize,
          color: glass.textPrimary,
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
