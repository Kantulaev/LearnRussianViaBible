import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_avatar_rig.dart';
import '../../data/progression_models.dart';

/// Warm top HUD bar showing the user's animated Biblical Avatar (`Hero`),
/// Biblical Rank, Daily Streak, Sabbath Grace Shields (never punitive hearts),
/// active language pair, and shimmering XP bar.
class GlassHudBar extends StatelessWidget {
  const GlassHudBar({
    super.key,
    required this.progression,
    required this.dailyGoal,
    required this.bridgeShortName,
    required this.targetShortName,
    this.onTapLanguagePair,
    this.onTapShields,
    this.onTapAvatar,
  });

  final UserProgressionState progression;
  final int dailyGoal;
  final String bridgeShortName;
  final String targetShortName;
  final VoidCallback? onTapLanguagePair;
  final VoidCallback? onTapShields;
  final VoidCallback? onTapAvatar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final dailyRatio =
        dailyGoal > 0 ? (progression.todayXp / dailyGoal).clamp(0.0, 1.0) : 0.0;
    final rank = progression.rank;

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
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onTapAvatar,
                  child: const UserBiblicalAvatar(
                    size: 40,
                    showFrame: true,
                    heroTag: 'user_biblical_avatar',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Streak pill
              _HudPill(
                icon: LucideIcons.flame,
                iconColor: glass.accentAmber,
                labelWidget: AnimatedCountText(
                  value: progression.currentStreak,
                  suffix: 'd',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: glass.textPrimary,
                      ),
                ),
                tint: glass.accentAmber,
              ),
              const SizedBox(width: 6),
              // Sabbath Grace Shields pill (replaces old punitive Hearts)
              _HudPill(
                icon: LucideIcons.shieldCheck,
                iconColor: const Color(0xFF2F8F6B),
                label: '${progression.graceShields}',
                tint: glass.accentEmerald,
                onTap: onTapShields,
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
                  color: rank.accentColor.withValues(alpha: 0.14),
                  border: Border.all(
                    color: rank.accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lv ${progression.level}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: rank.accentColor,
                          ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      rank.title,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: glass.textPrimary,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmeringXpBar(
                      progress: progression.levelProgress,
                      height: 8,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: AnimatedCountText(
                            value: progression.xpIntoCurrentLevel,
                            suffix: '/${progression.currentLevelXpSpan} XP',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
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
    this.label,
    this.labelWidget,
    required this.tint,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String? label;
  final Widget? labelWidget;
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
          labelWidget ??
              Text(
                label ?? '',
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
