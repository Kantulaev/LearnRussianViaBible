import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_avatar_rig.dart';
import '../../avatar/providers/avatar_provider.dart';
import '../player_progression_service.dart';

/// Root listener wrapping the app navigator to present [LevelUpCeremonyOverlay]
/// whenever a level threshold, Hall of Grace relic, or avatar reward unlocks.
class GlobalCeremonyListener extends ConsumerWidget {
  const GlobalCeremonyListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(ceremonyEventProvider);
    return Stack(
      children: [
        child,
        if (event != null)
          Positioned.fill(
            child: LevelUpCeremonyOverlay(
              event: event,
              onEquipCosmetic: (cosmeticId) async {
                await ref
                    .read(avatarConfigProvider.notifier)
                    .equipById(cosmeticId);
              },
              onDismiss: () => ref.read(ceremonyEventProvider.notifier).dismiss(),
            ),
          ),
      ],
    );
  }
}

/// Skippable joyful sunlit ceremony celebrating Level-Ups, Biblical Ranks,
/// and newly unlocked Relics or Avatar Cosmetics with 1-tap **"Equip Now"**.
class LevelUpCeremonyOverlay extends StatefulWidget {
  const LevelUpCeremonyOverlay({
    super.key,
    required this.event,
    required this.onEquipCosmetic,
    required this.onDismiss,
  });

  final CeremonyEvent event;
  final Future<void> Function(String cosmeticId) onEquipCosmetic;
  final VoidCallback onDismiss;

  @override
  State<LevelUpCeremonyOverlay> createState() => _LevelUpCeremonyOverlayState();
}

class _LevelUpCeremonyOverlayState extends State<LevelUpCeremonyOverlay>
    with SingleTickerProviderStateMixin {
  late final ConfettiController _confettiCtrl;
  late final AnimationController _raysCtrl;
  final Set<String> _equippedIds = {};

  @override
  void initState() {
    super.initState();
    _confettiCtrl = ConfettiController(
      duration: const Duration(seconds: 2),
    )..play();
    _raysCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    _raysCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ev = widget.event;
    final reduced = AppMotion.respectReducedMotion(context);
    final rank = ev.newRank;

    return Material(
      color: const Color(0xFF1E1710).withValues(alpha: 0.62),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!reduced)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _raysCtrl,
                  builder: (ctx, _) => CustomPaint(
                    painter: _SunlitRaysPainter(angle: _raysCtrl.value * math.pi * 2),
                  ),
                ),
              ),
            ),
          if (!reduced)
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiCtrl,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 28,
                emissionFrequency: 0.05,
                colors: const [
                  Color(0xFFF5B041),
                  Color(0xFF2F8F6B),
                  Color(0xFF3A82A8),
                  Color(0xFFFDE047),
                  Color(0xFFC86D51),
                ],
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GlassContainer(
                  elevated: true,
                  tintColor: rank.accentColor,
                  tintOpacity: 0.14,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const UserBiblicalAvatar(
                        size: 96,
                        emotion: MascotEmotion.celebrating,
                        showFrame: true,
                      ),
                      const SizedBox(height: 12),
                      if (ev.isLevelUp) ...[
                        Text(
                          'Level Up!',
                          style: AppTypography.uiHeading(
                            fontSize: 28,
                            color: const Color(0xFF231F20),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Level ${ev.previousLevel} → ',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            AnimatedCountText(
                              value: ev.newLevel,
                              prefix: 'Level ',
                              duration: AppMotion.ceremony,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: rank.accentColor,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: rank.accentColor.withValues(alpha: 0.16),
                          ),
                          child: Text(
                            'Rank: ${rank.title}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: rank.accentColor,
                            ),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Blessing Unlocked!',
                          style: AppTypography.uiHeading(
                            fontSize: 24,
                            color: const Color(0xFF231F20),
                          ),
                        ),
                      ],
                      if (ev.newlyUnlockedAchievements.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        for (final ach in ev.newlyUnlockedAchievements)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassContainer(
                              padding: const EdgeInsets.all(12),
                              tintColor: ach.accentColor,
                              tintOpacity: 0.14,
                              child: Row(
                                children: [
                                  Icon(ach.icon, color: ach.accentColor, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Relic: ${ach.title}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        Text(
                                          '+${ach.xpReward} XP · ${ach.rewardLabel}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                      if (ev.newlyUnlockedCosmeticIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        for (final cosId in ev.newlyUnlockedCosmeticIds)
                          Builder(
                            builder: (ctx) {
                              final label =
                                  UserAvatarConfig.cosmeticDisplayLabel(cosId) ??
                                      cosId;
                              final equipped = _equippedIds.contains(cosId);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: GlassContainer(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  tintColor: const Color(0xFFD99B26),
                                  tintOpacity: 0.14,
                                  child: Row(
                                    children: [
                                      const Icon(
                                        LucideIcons.sparkles,
                                        color: Color(0xFFD99B26),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: equipped
                                            ? null
                                            : () async {
                                                await widget
                                                    .onEquipCosmetic(cosId);
                                                if (mounted) {
                                                  setState(
                                                    () => _equippedIds.add(cosId),
                                                  );
                                                }
                                              },
                                        child: Text(
                                          equipped ? 'Equipped ✓' : 'Equip Now',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                      const SizedBox(height: 16),
                      TactileGlassButton(
                        expand: true,
                        color: rank.accentColor,
                        onPressed: widget.onDismiss,
                        child: const Text('Continue Journey'),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 240.ms)
                    .scale(
                      begin: const Offset(0.88, 0.88),
                      end: const Offset(1.0, 1.0),
                      duration: 380.ms,
                      curve: AppMotion.springCurve,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SunlitRaysPainter extends CustomPainter {
  const _SunlitRaysPainter({required this.angle});

  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final radius = math.max(size.width, size.height) * 0.7;
    final paint = Paint()
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.14);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    for (var i = 0; i < 12; i++) {
      final a1 = i * (math.pi / 6);
      final a2 = a1 + 0.11;
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(math.cos(a1) * radius, math.sin(a1) * radius)
        ..lineTo(math.cos(a2) * radius, math.sin(a2) * radius)
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SunlitRaysPainter oldDelegate) =>
      angle != oldDelegate.angle;
}
