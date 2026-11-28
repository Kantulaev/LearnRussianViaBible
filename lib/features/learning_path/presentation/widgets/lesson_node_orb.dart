import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/liquid_glass.dart';
import '../../data/curriculum.dart';
import '../../data/progression_models.dart';

/// Segmented outer mastery ring (`90 px` diameter) divided cleanly into
/// `3..5` arcs with `8°` gaps showing round-by-round node completion.
class SegmentedNodeRingPainter extends CustomPainter {
  const SegmentedNodeRingPainter({
    required this.totalRounds,
    required this.completedRounds,
    required this.activeColor,
    required this.trackColor,
    required this.isMastered,
  });

  final int totalRounds;
  final int completedRounds;
  final Color activeColor;
  final Color trackColor;
  final bool isMastered;

  @override
  void paint(Canvas canvas, Size size) {
    final segments = math.max(1, totalRounds);
    const strokeWidth = 6.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - strokeWidth / 2 - 1;
    final rect = Rect.fromCircle(center: center, radius: radius);

    const gapRadians = 8.0 * math.pi / 180.0;
    final totalAngle = 2 * math.pi;
    final sweepPerSegment = (totalAngle - gapRadians * segments) / segments;
    const startBase = -math.pi / 2 + gapRadians / 2;

    for (var i = 0; i < segments; i++) {
      final isDone = i < completedRounds;
      final startAngle = startBase + i * (sweepPerSegment + gapRadians);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = isDone
            ? (isMastered ? const Color(0xFFD99B26) : activeColor)
            : trackColor;

      canvas.drawArc(rect, startAngle, sweepPerSegment, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SegmentedNodeRingPainter oldDelegate) {
    return oldDelegate.totalRounds != totalRounds ||
        oldDelegate.completedRounds != completedRounds ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isMastered != isMastered;
  }
}

/// Multi-round `90 px` Duolingo-style circular node with a `70 px` tactile 3D
/// button inside a segmented (`3..5`) progress ring. Zero heavy `BackdropFilter`.
class SnakeLessonNode extends StatefulWidget {
  const SnakeLessonNode({
    super.key,
    required this.lesson,
    required this.state,
    required this.completedRounds,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
    required this.onLockedTap,
  });

  final CurriculumLesson lesson;
  final LessonNodeState state;
  final int completedRounds;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLockedTap;

  @override
  State<SnakeLessonNode> createState() => _SnakeLessonNodeState();
}

/// Backwards-compatible alias while keeping [SnakeLessonNode] canonical.
typedef LessonNodeOrb = SnakeLessonNode;

class _SnakeLessonNodeState extends State<SnakeLessonNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _pressed = false;
  int _wobbleTick = 0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (widget.state == LessonNodeState.active) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant SnakeLessonNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == LessonNodeState.active && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    } else if (widget.state != LessonNodeState.active &&
        _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.12, 0.92))
        .toColor();
  }

  void _handleTap() {
    if (widget.state == LessonNodeState.locked) {
      setState(() => _wobbleTick++);
      widget.onLockedTap();
      return;
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final isLocked = widget.state == LessonNodeState.locked;
    final isActive = widget.state == LessonNodeState.active;
    final isLegendary = widget.state == LessonNodeState.legendary;
    final isMastered =
        widget.state == LessonNodeState.completed || isLegendary;

    final Color faceColor;
    final Color lipColor;
    final Color iconColor;
    final IconData iconData;

    if (isLocked) {
      faceColor = const Color(0xFFEAE2D5);
      lipColor = const Color(0xFFCFC3B0);
      iconColor = const Color(0xFF9E9384);
      iconData = LucideIcons.lock;
    } else if (isMastered) {
      faceColor =
          isLegendary ? const Color(0xFFF3B73F) : const Color(0xFFD99B26);
      lipColor = _darken(faceColor, 0.16);
      iconColor = Colors.white;
      iconData = isLegendary ? LucideIcons.crown : LucideIcons.star;
    } else {
      // Active node
      faceColor = widget.accentColor;
      lipColor = _darken(widget.accentColor, 0.17);
      iconColor = Colors.white;
      iconData =
          widget.completedRounds > 0 ? LucideIcons.flame : LucideIcons.play;
    }

    final pressOffset = (!isLocked && _pressed) ? 3.5 : 0.0;
    final total = widget.lesson.totalRounds.clamp(1, 5);
    final done = widget.completedRounds.clamp(0, total);

    Widget nodeButton = SizedBox(
      width: 90,
      height: 122,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (isActive)
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, _) {
                final t = _pulseCtrl.value;
                return Transform.scale(
                  scale: 1.0 + t * 0.09,
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.accentColor
                          .withValues(alpha: 0.14 - t * 0.06),
                    ),
                  ),
                );
              },
            ),
          SizedBox(
            width: 90,
            height: 90,
            child: CustomPaint(
              painter: SegmentedNodeRingPainter(
                totalRounds: total,
                completedRounds: done,
                activeColor: widget.accentColor,
                trackColor: isLocked
                    ? const Color(0xFFE2D7C8).withValues(alpha: 0.65)
                    : const Color(0xFFE2D7C8),
                isMastered: isMastered,
              ),
            ),
          ),
          // Selected subtle outer highlight halo
          if (widget.isSelected && !isLocked)
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.accentColor.withValues(alpha: 0.55),
                  width: 2,
                ),
              ),
            ),
          // 70px 3D tactile circular button with 5px darker bottom lip
          SizedBox(
            width: 70,
            height: 75,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: 5,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: lipColor,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 70),
                  top: pressOffset,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color.lerp(faceColor, Colors.white, 0.14)!,
                          faceColor,
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: isLocked ? 0.35 : 0.6),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      iconData,
                      size: isActive && done == 0 ? 28 : 27,
                      color: iconColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Floating START / Round indicator above active node (inside hit-test bounds)
          if (isActive)
            Positioned(
              top: 2,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  border: Border.all(
                    color: widget.accentColor.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: glass.textPrimary.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  done == 0 ? 'START' : 'R ${done + 1}/$total',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    color: widget.accentColor,
                  ),
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(begin: 0, end: -4, duration: 900.ms),
            ),
        ],
      ),
    );

    if (_wobbleTick > 0) {
      nodeButton = nodeButton
          .animate(key: ValueKey('wobble_$_wobbleTick'))
          .shakeX(hz: 5, amount: 5, duration: 340.ms);
    }

    return Semantics(
      button: true,
      enabled: !isLocked,
      label:
          '${widget.lesson.title}, Round $done of $total${isLocked ? ", locked" : ""}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: isLocked ? null : (_) => setState(() => _pressed = true),
        onTapUp: isLocked ? null : (_) => setState(() => _pressed = false),
        onTapCancel: isLocked ? null : () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: nodeButton,
      ),
    );
  }
}

/// Milestone Treasure Chest placed cleanly after the 4th lesson of each Unit.
class SnakeTreasureChestNode extends StatelessWidget {
  const SnakeTreasureChestNode({
    super.key,
    required this.unitNumber,
    required this.isUnitMastered,
    required this.isOpened,
    required this.accentColor,
    required this.onTap,
  });

  final int unitNumber;
  final bool isUnitMastered;
  final bool isOpened;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final readyToClaim = isUnitMastered && !isOpened;
    final Color faceColor;
    final Color lipColor;
    final Color iconColor;
    final IconData icon;

    if (isOpened) {
      faceColor = const Color(0xFFD99B26);
      lipColor = const Color(0xFFA77112);
      iconColor = Colors.white;
      icon = LucideIcons.badgeCheck;
    } else if (readyToClaim) {
      faceColor = const Color(0xFFF59E0B);
      lipColor = const Color(0xFFB45309);
      iconColor = Colors.white;
      icon = LucideIcons.gift;
    } else {
      faceColor = const Color(0xFFE7DEC9);
      lipColor = const Color(0xFFCBBFA6);
      iconColor = const Color(0xFF9E9384);
      icon = LucideIcons.gift;
    }

    Widget chest = SizedBox(
      width: 78,
      height: 66,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 8,
            child: Container(
              width: 68,
              height: 54,
              decoration: BoxDecoration(
                color: lipColor,
                borderRadius: const BorderRadius.all(Radius.circular(18)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 3,
            child: Container(
              width: 68,
              height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(faceColor, Colors.white, 0.16)!,
                    faceColor,
                  ],
                ),
                borderRadius: const BorderRadius.all(Radius.circular(18)),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: iconColor),
                  const SizedBox(height: 2),
                  Text(
                    isOpened
                        ? 'Claimed'
                        : (readyToClaim ? '+30 XP' : 'Unit $unitNumber'),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: isOpened || readyToClaim
                          ? Colors.white
                          : const Color(0xFF7B7062),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (readyToClaim) {
      chest = chest
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 1.0, end: 1.07, duration: 850.ms);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: chest,
    );
  }
}
