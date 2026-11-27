import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/curriculum.dart';
import '../../data/progression_models.dart';

/// Glossy Liquid Glass circular lesson orb with locked, active (pulsing glow),
/// completed (gold tint + stars), and legendary states.
class LessonNodeOrb extends StatefulWidget {
  const LessonNodeOrb({
    super.key,
    required this.lesson,
    required this.nodeState,
    required this.stars,
    required this.accentColor,
    required this.onTap,
  });

  final CurriculumLesson lesson;
  final LessonNodeState nodeState;
  final int stars;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<LessonNodeOrb> createState() => _LessonNodeOrbState();
}

class _LessonNodeOrbState extends State<LessonNodeOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _hovered = false;
  bool _pressed = false;

  bool get _isLocked => widget.nodeState == LessonNodeState.locked;
  bool get _isActive => widget.nodeState == LessonNodeState.active;
  bool get _isCompleted => widget.nodeState == LessonNodeState.completed;
  bool get _isLegendary => widget.nodeState == LessonNodeState.legendary;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (_isActive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LessonNodeOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isActive && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!_isActive && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _triggerTap() {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      HapticFeedback.lightImpact();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    final orbColor = switch (widget.nodeState) {
      LessonNodeState.locked => glass.textTertiary,
      LessonNodeState.active => widget.accentColor,
      LessonNodeState.completed => glass.accentGold,
      LessonNodeState.legendary => glass.accentViolet,
    };

    final iconData = switch (widget.nodeState) {
      LessonNodeState.locked => LucideIcons.lock,
      LessonNodeState.active =>
        widget.lesson.isUnitCapstone ? LucideIcons.trophy : LucideIcons.play,
      LessonNodeState.completed => LucideIcons.check,
      LessonNodeState.legendary => LucideIcons.crown,
    };

    const double orbSize = 78;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isActive)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
              color: orbColor.withValues(alpha: glass.isDark ? 0.34 : 0.22),
              border: Border.all(
                color: glass.borderHighlight.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: orbColor.withValues(alpha: 0.28),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Text(
              l10n.startLesson.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(begin: 0, end: -4, duration: 1100.ms, curve: Curves.easeInOut),
        MouseRegion(
          cursor:
              _isLocked ? SystemMouseCursors.basic : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTapDown:
                _isLocked ? null : (_) => setState(() => _pressed = true),
            onTapUp:
                _isLocked ? null : (_) => setState(() => _pressed = false),
            onTapCancel:
                _isLocked ? null : () => setState(() => _pressed = false),
            onTap: _triggerTap,
            child: AnimatedScale(
              scale: _pressed && !_isLocked
                  ? 0.93
                  : (_hovered && !_isLocked ? 1.05 : 1.0),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final glowAlpha = _isActive
                      ? (0.24 + _pulseController.value * 0.28)
                      : (_isLegendary ? 0.32 : (_isCompleted ? 0.20 : 0.06));
                  final glowSpread =
                      _isActive ? (2.0 + _pulseController.value * 6.0) : 0.0;

                  return RepaintBoundary(
                    child: Container(
                      width: orbSize,
                      height: orbSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: orbColor.withValues(alpha: glowAlpha),
                            blurRadius: _isActive ? 26 : 18,
                            spreadRadius: glowSpread,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  );
                },
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _isLocked
                              ? [
                                  glass.surfaceFillTop.withValues(alpha: 0.45),
                                  glass.surfaceFillBottom.withValues(alpha: 0.35),
                                ]
                              : [
                                  orbColor.withValues(
                                    alpha: glass.isDark ? 0.52 : 0.38,
                                  ),
                                  orbColor.withValues(
                                    alpha: glass.isDark ? 0.24 : 0.18,
                                  ),
                                ],
                        ),
                        border: Border.all(
                          width: _isActive ? 2.0 : 1.35,
                          color: _isLocked
                              ? glass.borderFade
                              : glass.borderHighlight.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Top specular lens highlight
                          Positioned(
                            top: 5,
                            left: 14,
                            right: 14,
                            height: 22,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(
                                      alpha: _isLocked ? 0.14 : 0.42,
                                    ),
                                    Colors.white.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Icon(
                            iconData,
                            size: 28,
                            color: _isLocked
                                ? glass.textTertiary
                                : Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_isCompleted || _isLegendary)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final earned = i < widget.stars;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Icon(
                  LucideIcons.star,
                  size: 14,
                  color: earned ? glass.accentGold : glass.textTertiary,
                ),
              );
            }),
          ),
        const SizedBox(height: 3),
        Text(
          '${widget.lesson.bookId} ${widget.lesson.chapterNumber}:${widget.lesson.startVerse}–${widget.lesson.endVerse}',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: _isLocked ? glass.textTertiary : glass.textPrimary,
                fontWeight: _isActive ? FontWeight.w700 : FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
