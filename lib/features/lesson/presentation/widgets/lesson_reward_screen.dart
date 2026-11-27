import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';

/// Celebratory lesson completion screen with Confetti, XP gain, accuracy,
/// streak summary, and Level-Up badge.
class LessonRewardScreen extends StatefulWidget {
  const LessonRewardScreen({
    super.key,
    required this.xpEarned,
    required this.accuracy,
    required this.streakDays,
    required this.previousLevel,
    required this.newLevel,
    required this.onDone,
  });

  final int xpEarned;
  final double accuracy;
  final int streakDays;
  final int previousLevel;
  final int newLevel;
  final VoidCallback onDone;

  @override
  State<LessonRewardScreen> createState() => _LessonRewardScreenState();
}

class _LessonRewardScreenState extends State<LessonRewardScreen> {
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    )..play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final leveledUp = widget.newLevel > widget.previousLevel;
    final accuracyPct = (widget.accuracy * 100).round();

    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          glass.accentGold,
                          glass.accentAmber,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: glass.accentGold.withValues(alpha: 0.45),
                          blurRadius: 34,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      LucideIcons.trophy,
                      size: 48,
                      color: Colors.white,
                    ),
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.4, 0.4),
                        end: const Offset(1.0, 1.0),
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      )
                      .fadeIn(duration: 260.ms),
                  const SizedBox(height: 22),
                  Text(
                    l10n.lessonCompleteTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.uiHeading(
                      fontSize: 28,
                      color: glass.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.lessonCompleteSubtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: glass.textSecondary),
                  ),
                  if (leveledUp) ...[
                    const SizedBox(height: 18),
                    GlassContainer(
                      tintColor: glass.accentViolet,
                      tintOpacity: 0.28,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      borderRadius: const BorderRadius.all(
                        Radius.circular(GlassTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.crown,
                            color: glass.accentGold,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.levelUpBadge(widget.newLevel),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: glass.textPrimary,
                                ),
                          ),
                        ],
                      ),
                    ).animate().scale(
                          begin: const Offset(0.7, 0.7),
                          end: const Offset(1.0, 1.0),
                          duration: 450.ms,
                          curve: Curves.easeOutBack,
                        ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _RewardStatCard(
                          icon: LucideIcons.zap,
                          color: glass.accentSapphire,
                          value: '+${widget.xpEarned}',
                          label: l10n.earnedXpLabel,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RewardStatCard(
                          icon: LucideIcons.target,
                          color: glass.accentEmerald,
                          value: '$accuracyPct%',
                          label: l10n.accuracyLabel,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RewardStatCard(
                          icon: LucideIcons.flame,
                          color: glass.accentAmber,
                          value: l10n.streakDays(widget.streakDays),
                          label: l10n.streakUpdatedLabel,
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 180.ms, duration: 320.ms),
                  const SizedBox(height: 28),
                  GlassButton(
                    expand: true,
                    tintColor: glass.accentSapphire,
                    tintOpacity: 0.36,
                    onPressed: widget.onDone,
                    child: Text(l10n.continueButton),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 24,
            emissionFrequency: 0.04,
            colors: [
              glass.accentSapphire,
              glass.accentViolet,
              glass.accentAmber,
              glass.accentEmerald,
              glass.accentGold,
            ],
          ),
        ),
      ],
    );
  }
}

class _RewardStatCard extends StatelessWidget {
  const _RewardStatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassContainer(
      tintColor: color,
      tintOpacity: 0.16,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: glass.textPrimary,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: glass.textSecondary),
          ),
        ],
      ),
    );
  }
}
