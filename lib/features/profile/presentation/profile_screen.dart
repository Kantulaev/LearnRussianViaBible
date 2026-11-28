import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../learning_path/data/progression_models.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../lesson/data/lesson_models.dart';
import '../../social/data/social_models.dart';

/// Profile & Achievements screen displaying level, XP, streaks, 7-day activity
/// chart, Liquid Glass achievement badges, and Mistake Bank review trigger.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final progression = ref.watch(progressionProvider);
    final settings = ref.watch(appSettingsProvider);
    final authUser = ref.watch(authStateProvider).asData?.value;
    final activity = progression.last7DaysActivity();

    final achievements = _buildAchievements(progression, l10n);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        mobileNavScrollBottomPadding(context),
      ),
      children: [
        // Google Account & Cloud Sync Card
        if (authUser != null) ...[
          GlassCard(
            useBackdropFilter: false,
            tintColor: glass.accentEmerald,
            tintOpacity: 0.12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [glass.accentSapphire, glass.accentViolet],
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: authUser.photoUrl != null &&
                              authUser.photoUrl!.startsWith('http')
                          ? Image.network(
                              authUser.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: Text(
                                  authUser.displayName[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                authUser.displayName[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authUser.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            authUser.email ??
                                FriendCodeHelper.fromUid(authUser.uid),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: glass.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(GlassTokens.radiusPill),
                        color: glass.accentEmerald.withValues(alpha: 0.2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.cloudCheck,
                            size: 14,
                            color: glass.accentEmerald,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            l10n.cloudSyncBadge,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        tintColor: glass.accentSapphire,
                        tintOpacity: 0.22,
                        onPressed: () async {
                          await ref
                              .read(progressionProvider.notifier)
                              .syncWithCloud();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.syncCompleteMessage),
                              ),
                            );
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.refreshCw, size: 14),
                            const SizedBox(width: 6),
                            Text(l10n.cloudSyncNowButton),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GlassButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      tintColor: glass.accentCoral,
                      tintOpacity: 0.2,
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.logOut, size: 14),
                          const SizedBox(width: 6),
                          Text(l10n.signOutButton),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Hero Level & XP card
        GlassCard(
          elevated: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          glass.accentSapphire,
                          glass.accentViolet,
                        ],
                      ),
                      border: Border.all(
                        color: glass.borderHighlight.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${progression.level}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.profileTitle,
                          style:
                              AppTypography.uiHeading(color: glass.textPrimary),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${l10n.levelLabel(progression.level)} · ${l10n.xpLabel(progression.totalXp)}',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: glass.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                child: Stack(
                  children: [
                    Container(
                      height: 10,
                      color: glass.innerSpecular.withValues(alpha: 0.14),
                    ),
                    FractionallySizedBox(
                      widthFactor: progression.levelProgress,
                      child: Container(
                        height: 10,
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
              const SizedBox(height: 6),
              Text(
                '${progression.xpIntoCurrentLevel} / ${progression.currentLevelXpSpan} XP',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: glass.textSecondary),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 280.ms),
        const SizedBox(height: 14),

        // Key stats grid
        LayoutBuilder(
          builder: (context, constraints) {
            final twoPerRow = constraints.maxWidth < 520;
            final cardWidth = twoPerRow
                ? (constraints.maxWidth - 12) / 2
                : (constraints.maxWidth - 36) / 4;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatGlassTile(
                  width: cardWidth,
                  icon: LucideIcons.flame,
                  color: glass.accentAmber,
                  value: l10n.streakDays(progression.currentStreak),
                  label: l10n.currentStreakLabel,
                ),
                _StatGlassTile(
                  width: cardWidth,
                  icon: LucideIcons.trophy,
                  color: glass.accentGold,
                  value: l10n.streakDays(progression.longestStreak),
                  label: l10n.longestStreakLabel,
                ),
                _StatGlassTile(
                  width: cardWidth,
                  icon: LucideIcons.bookOpen,
                  color: glass.accentSapphire,
                  value: '${progression.versesPracticed.length}',
                  label: l10n.versesPracticedLabel,
                ),
                _StatGlassTile(
                  width: cardWidth,
                  icon: LucideIcons.zap,
                  color: glass.accentViolet,
                  value: '${progression.totalXp}',
                  label: l10n.totalXpLabel,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // 7-day XP activity chart
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.sparkles,
                      size: 18, color: glass.accentSapphire),
                  const SizedBox(width: 8),
                  Text(
                    l10n.weeklyActivityTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _WeeklyXpChart(
                days: activity,
                dailyGoal: settings.dailyXpGoal,
                localeCode: settings.uiLocaleCode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Mistake Bank Card
        GlassCard(
          tintColor: progression.mistakeBank.isNotEmpty
              ? glass.accentCoral
              : glass.accentEmerald,
          tintOpacity: 0.14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    progression.mistakeBank.isNotEmpty
                        ? LucideIcons.rotateCcw
                        : LucideIcons.circleCheck,
                    color: progression.mistakeBank.isNotEmpty
                        ? glass.accentCoral
                        : glass.accentEmerald,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.mistakeBankTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(GlassTokens.radiusPill),
                      color: (progression.mistakeBank.isNotEmpty
                              ? glass.accentCoral
                              : glass.accentEmerald)
                          .withValues(alpha: 0.2),
                    ),
                    child: Text(
                      '${progression.mistakeBank.length}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.mistakeBankCount(progression.mistakeBank.length),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: glass.textSecondary),
              ),
              if (progression.mistakeBank.isNotEmpty) ...[
                const SizedBox(height: 14),
                GlassButton(
                  expand: true,
                  tintColor: glass.accentCoral,
                  tintOpacity: 0.28,
                  onPressed: () {
                    context.push(
                      '/lesson',
                      extra: LessonLaunchArgs(
                        title: l10n.mistakeReviewBanner,
                        bookId: 'GEN',
                        chapterNumber: 1,
                        baseXp: 20,
                        isMistakeReview: true,
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.heart, size: 17),
                      const SizedBox(width: 8),
                      Text(l10n.reviewMistakesButton),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Achievements Grid
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.award, size: 20, color: glass.accentGold),
                  const SizedBox(width: 8),
                  Text(
                    l10n.achievementsTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 520 ? 3 : 2;
                  final tileWidth =
                      (constraints.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: achievements
                        .map((badge) => _AchievementTile(
                              width: tileWidth,
                              badge: badge,
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<_AchievementBadgeData> _buildAchievements(
    UserProgressionState p,
    AppLocalizations l10n,
  ) {
    final isRu = l10n.localeName.startsWith('ru');
    final hasPerfect =
        p.completedLessons.values.any((r) => r.bestAccuracy >= 0.99);

    return [
      _AchievementBadgeData(
        title: isRu ? 'Первый шаг' : 'First Steps',
        subtitle: isRu ? 'Пройдите 1 урок' : 'Complete 1 lesson',
        icon: LucideIcons.sparkles,
        unlocked: p.completedLessons.isNotEmpty,
      ),
      _AchievementBadgeData(
        title: isRu ? 'Исследователь Слова' : 'Word Scholar',
        subtitle: isRu ? 'Изучите 20+ стихов' : 'Practice 20+ verses',
        icon: LucideIcons.bookOpen,
        unlocked: p.versesPracticed.length >= 20,
      ),
      _AchievementBadgeData(
        title: isRu ? 'Хранитель огня' : 'Flame Keeper',
        subtitle: isRu ? 'Серия 3+ дня' : 'Reach a 3-day streak',
        icon: LucideIcons.flame,
        unlocked: p.longestStreak >= 3,
      ),
      _AchievementBadgeData(
        title: isRu ? 'Мастер точности' : 'Perfectionist',
        subtitle: isRu ? 'Урок на 100%' : 'Finish a lesson at 100%',
        icon: LucideIcons.crown,
        unlocked: hasPerfect,
      ),
      _AchievementBadgeData(
        title: isRu ? 'Полиглот' : 'Polyglot',
        subtitle: isRu ? 'Наберите 250+ XP' : 'Earn 250+ total XP',
        icon: LucideIcons.graduationCap,
        unlocked: p.totalXp >= 250,
      ),
      _AchievementBadgeData(
        title: isRu ? 'Работа над собой' : 'Redemption',
        subtitle: isRu ? 'Исправьте ошибки' : 'Clear saved mistakes',
        icon: LucideIcons.shieldCheck,
        unlocked: p.mistakesClearedCount >= 1,
      ),
    ];
  }
}

class _StatGlassTile extends StatelessWidget {
  const _StatGlassTile({
    required this.width,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final double width;
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return SizedBox(
      width: width,
      child: GlassContainer(
        useBackdropFilter: false,
        tintColor: color,
        tintOpacity: 0.12,
        padding: const EdgeInsets.all(14),
        borderRadius: const BorderRadius.all(
          Radius.circular(GlassTokens.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: glass.textPrimary,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyXpChart extends StatelessWidget {
  const _WeeklyXpChart({
    required this.days,
    required this.dailyGoal,
    required this.localeCode,
  });

  final List<({DateTime date, int xp, bool isToday})> days;
  final int dailyGoal;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final maxVal = math.max(
      dailyGoal.toDouble(),
      days.fold<double>(10, (m, d) => math.max(m, d.xp.toDouble())),
    );
    const double maxBarHeight = 96;

    return SizedBox(
      height: 146,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((entry) {
          final ratio = (entry.xp / maxVal).clamp(0.0, 1.0);
          final barHeight = math.max(8.0, ratio * maxBarHeight);
          final weekday = DateFormat.E(localeCode).format(entry.date);
          final hitGoal = entry.xp >= dailyGoal;

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  entry.xp > 0 ? '${entry.xp}' : '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: entry.isToday
                            ? glass.accentAmber
                            : glass.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  width: 24,
                  height: barHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: entry.xp == 0
                          ? [
                              glass.innerSpecular.withValues(alpha: 0.16),
                              glass.innerSpecular.withValues(alpha: 0.06),
                            ]
                          : hitGoal
                              ? [glass.accentEmerald, glass.accentSapphire]
                              : entry.isToday
                                  ? [glass.accentAmber, glass.accentViolet]
                                  : [glass.accentSapphire, glass.accentViolet],
                    ),
                    border: Border.all(
                      color: entry.isToday
                          ? glass.borderHighlight.withValues(alpha: 0.7)
                          : glass.borderFade,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  weekday,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: entry.isToday
                            ? glass.textPrimary
                            : glass.textSecondary,
                        fontWeight:
                            entry.isToday ? FontWeight.w800 : FontWeight.w500,
                      ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AchievementBadgeData {
  const _AchievementBadgeData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.unlocked,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool unlocked;
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.width,
    required this.badge,
  });

  final double width;
  final _AchievementBadgeData badge;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final tint = badge.unlocked ? glass.accentGold : null;

    return SizedBox(
      width: width,
      child: Opacity(
        opacity: badge.unlocked ? 1.0 : 0.56,
        child: GlassContainer(
          useBackdropFilter: false,
          tintColor: tint,
          tintOpacity: badge.unlocked ? 0.16 : 0.0,
          padding: const EdgeInsets.all(12),
          borderRadius: const BorderRadius.all(
            Radius.circular(GlassTokens.radiusMd),
          ),
          showShadow: badge.unlocked,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (badge.unlocked ? glass.accentGold : glass.textTertiary)
                      .withValues(alpha: 0.2),
                ),
                child: Icon(
                  badge.icon,
                  size: 18,
                  color:
                      badge.unlocked ? glass.accentGold : glass.textTertiary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                badge.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: glass.textPrimary,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                badge.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: glass.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
