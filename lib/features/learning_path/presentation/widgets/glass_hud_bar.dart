import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/progression_models.dart';

/// Top Liquid Glass HUD Bar showing Daily Streak, Level + XP progress bar,
/// Hearts, Daily XP Goal indicator, and active language pair badge.
class GlassHudBar extends StatelessWidget {
  const GlassHudBar({
    super.key,
    required this.progression,
    required this.dailyGoal,
    required this.bridgeShortName,
    required this.targetShortName,
    this.onTapLanguagePair,
    this.onTapHearts,
  });

  final UserProgressionState progression;
  final int dailyGoal;
  final String bridgeShortName;
  final String targetShortName;
  final VoidCallback? onTapLanguagePair;
  final VoidCallback? onTapHearts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final dailyRatio =
        dailyGoal > 0 ? (progression.todayXp / dailyGoal).clamp(0.0, 1.0) : 0.0;

    return GlassContainer(
      elevated: true,
      blurSigma: GlassTokens.blurElevated,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusLg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Streak pill
              _HudPill(
                icon: LucideIcons.flame,
                iconColor: glass.accentAmber,
                label: l10n.streakDays(progression.currentStreak),
                tint: glass.accentAmber,
              ),
              const SizedBox(width: 6),
              // Hearts pill
              _HudPill(
                icon: LucideIcons.heart,
                iconColor: progression.hearts > 0
                    ? glass.accentCoral
                    : glass.textTertiary,
                label: '${progression.hearts}/${UserProgressionState.maxHearts}',
                tint: glass.accentCoral,
                onTap: onTapHearts,
              ),
              const SizedBox(width: 6),
              // Language pair pill
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _HudPill(
                      icon: LucideIcons.languages,
                      iconColor: glass.accentSapphire,
                      label: l10n.learningPairBadge(
                        bridgeShortName,
                        targetShortName,
                      ),
                      tint: glass.accentSapphire,
                      onTap: onTapLanguagePair,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                  gradient: LinearGradient(
                    colors: [
                      glass.accentSapphire.withValues(alpha: 0.3),
                      glass.accentViolet.withValues(alpha: 0.25),
                    ],
                  ),
                  border: Border.all(
                    color: glass.borderHighlight.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  l10n.levelLabel(progression.level),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: glass.textPrimary,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(GlassTokens.radiusPill),
                      child: Stack(
                        children: [
                          Container(
                            height: 8,
                            color: glass.innerSpecular.withValues(alpha: 0.14),
                          ),
                          FractionallySizedBox(
                            widthFactor: progression.levelProgress,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    glass.accentSapphire,
                                    glass.accentViolet,
                                    glass.accentAmber,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${progression.xpIntoCurrentLevel}/${progression.currentLevelXpSpan} XP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: glass.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.target,
                                size: 12,
                                color: dailyRatio >= 1.0
                                    ? glass.accentEmerald
                                    : glass.accentAmber,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  l10n.dailyGoalProgress(
                                    progression.todayXp,
                                    dailyGoal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: dailyRatio >= 1.0
                                            ? glass.accentEmerald
                                            : glass.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.tint,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: tint.withValues(alpha: glass.isDark ? 0.18 : 0.12),
        border: Border.all(
          color: glass.borderHighlight.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: glass.textPrimary,
                ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: pill),
    );
  }
}
