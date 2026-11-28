import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/ui_sound_service.dart';
import '../audio/wav_synth_generator.dart';
import 'glass_tokens.dart';

/// Warm Human Design 3D-pressable tactile button (`WarmTactileButton`) with
/// a 3px warm darker lip, spring press depression, minimum 44x44 touch
/// comfort, and subtle hover lift.
typedef WarmTactileButton = TactileGlassButton;

class TactileGlassButton extends StatefulWidget {
  const TactileGlassButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.borderRadius = const BorderRadius.all(
      Radius.circular(GlassTokens.radiusMd),
    ),
    this.expand = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final bool expand;

  @override
  State<TactileGlassButton> createState() => _TactileGlassButtonState();
}

class _TactileGlassButtonState extends State<TactileGlassButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  bool get _enabled => widget.onPressed != null;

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
    final baseColor = widget.color ?? glass.accentSapphire;
    final lipColor = Color.lerp(baseColor, Colors.black, 0.32)!;
    final lipHeight = _isPressed && _enabled ? 0.5 : 3.5;
    final offsetY = _isPressed && _enabled ? 3.0 : (_isHovered && _enabled ? -2.0 : 0.0);

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _isPressed = false) : null,
        onTap: _enabled
            ? () {
                _triggerHaptic();
                try {
                  ProviderScope.containerOf(context, listen: false)
                      .read(uiSoundServiceProvider)
                      .play(UiSoundEffect.tapSoft);
                } catch (_) {}
                widget.onPressed?.call();
              }
            : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 140),
          opacity: _enabled ? 1.0 : 0.48,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, offsetY, 0),
            width: widget.expand ? double.infinity : null,
            padding: widget.padding,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(baseColor, Colors.white, 0.16)!,
                  baseColor,
                ],
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.45),
                  width: 1.2,
                ),
                left: BorderSide(
                  color: Colors.white.withValues(alpha: 0.28),
                  width: 1.0,
                ),
                right: BorderSide(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 1.0,
                ),
                bottom: BorderSide(
                  color: lipColor,
                  width: lipHeight,
                ),
              ),
              boxShadow: [
                if (_isHovered && _enabled)
                  BoxShadow(
                    color: baseColor.withValues(alpha: 0.42),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
              ],
            ),
            child: Center(
              widthFactor: widget.expand ? null : 1.0,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
