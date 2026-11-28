import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_avatar_rig.dart';
import '../data/brain_game_models.dart';
import '../data/brain_stats_repository.dart';

/// Vibrant Liquid Glass Arcade Hub (`/games`) displaying:
/// - "Daily Brain Mix" Hero Banner with Barnaby the Lamb & 3-min mix launch
/// - 6 Persisted Brain Skill Meters
/// - Responsive grid of all 10 active mini-game cards
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final stats = ref.watch(brainStatsProvider);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            mobileNavScrollBottomPadding(context),
          ),
          sliver: SliverList.list(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0EA5E9), Color(0xFF8B5CF6)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0EA5E9).withValues(alpha: 0.35),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(
                      LucideIcons.gamepad2,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Games & Brain Practice',
                          style: AppTypography.uiHeading(
                            color: glass.textPrimary,
                          ),
                        ),
                        Text(
                          '10 Flame-powered Russian Scripture arenas',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: glass.textSecondary,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(GlassTokens.radiusPill),
                      color: glass.accentAmber.withValues(alpha: 0.2),
                      border: Border.all(
                        color: glass.accentAmber.withValues(alpha: 0.45),
                      ),
                    ),
                    child: AnimatedCountText(
                      value: stats.totalArcadeXp,
                      suffix: ' Arcade XP',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: glass.accentAmber,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Hero Banner: Daily Brain Mix
              _DailyBrainMixHero(
                dailyMixCount: stats.dailyMixCount,
                onPlayMix: () => context.push('/games/daily-mix'),
              ),
              const SizedBox(height: 16),

              // 6 Colorful Brain Skill Meters
              _BrainSkillMetersCard(stats: stats),
              const SizedBox(height: 18),

              Text(
                'All 10 Arcade Arenas',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 10),

              LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final cols = w >= 660 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: MiniGameType.values.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: w >= 660 ? 1.05 : 0.92,
                    ),
                    itemBuilder: (context, index) {
                      final game = MiniGameType.values[index];
                      return _MiniGameCard(
                        game: game,
                        bestScore: stats.bestScoreFor(game),
                        plays: stats.playsFor(game),
                        onTap: () => context.push('/games/${game.id}'),
                      )
                          .animate()
                          .fadeIn(delay: (index * 35).ms, duration: 220.ms)
                          .slideY(begin: 0.08, end: 0, duration: 220.ms);
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyBrainMixHero extends StatelessWidget {
  const _DailyBrainMixHero({
    required this.dailyMixCount,
    required this.onPlayMix,
  });

  final int dailyMixCount;
  final VoidCallback onPlayMix;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassContainer(
      elevated: true,
      tintColor: const Color(0xFF0EA5E9),
      tintOpacity: 0.24,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          const UserBiblicalAvatar(
            emotion: MascotEmotion.happy,
            size: 86,
            showFrame: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(GlassTokens.radiusPill),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFEC4899)],
                        ),
                      ),
                      child: const Text(
                        'DAILY BRAIN MIX',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (dailyMixCount > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '$dailyMixCount completed',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: glass.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '3 Random Brain Domains · Bonus XP',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 10),
                TactileGlassButton(
                  color: const Color(0xFF0EA5E9),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  onPressed: onPlayMix,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.play, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Play 3-Min Brain Mix',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrainSkillMetersCard extends StatelessWidget {
  const _BrainSkillMetersCard({required this.stats});

  final BrainStatsState stats;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassContainer(
      padding: const EdgeInsets.all(14),
      tintColor: const Color(0xFF8B5CF6),
      tintOpacity: 0.1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.brain, size: 17, color: glass.accentViolet),
              const SizedBox(width: 8),
              Text(
                'Brain Skill Meters',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 420;
              return Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  for (final domain in BrainDomain.values)
                    SizedBox(
                      width: twoCols
                          ? (constraints.maxWidth - 12) / 2
                          : constraints.maxWidth,
                      child: _SkillMeterBar(
                        domain: domain,
                        level: stats.skillFor(domain),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SkillMeterBar extends StatelessWidget {
  const _SkillMeterBar({required this.domain, required this.level});

  final BrainDomain domain;
  final double level;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final pct = level.round().clamp(0, 100);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                domain.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            Text(
              '$pct%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: domain.color,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (level / 100.0).clamp(0.04, 1.0),
            minHeight: 6,
            backgroundColor: glass.borderFade.withValues(alpha: 0.35),
            valueColor: AlwaysStoppedAnimation(domain.color),
          ),
        ),
      ],
    );
  }
}

class _MiniGameCard extends StatefulWidget {
  const _MiniGameCard({
    required this.game,
    required this.bestScore,
    required this.plays,
    required this.onTap,
  });

  final MiniGameType game;
  final int bestScore;
  final int plays;
  final VoidCallback onTap;

  @override
  State<_MiniGameCard> createState() => _MiniGameCardState();
}

class _MiniGameCardState extends State<_MiniGameCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final game = widget.game;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.025 : 1.0,
        duration: GlassTokens.springDuration,
        curve: Curves.easeOutCubic,
        child: GlassButton(
          tintColor: game.colorA,
          tintOpacity: _hovered ? 0.32 : 0.2,
          padding: const EdgeInsets.all(14),
          onPressed: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Hero(
                    tag: 'game_badge_${game.id}',
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [game.colorA, game.colorB],
                        ),
                      ),
                      child: Icon(game.icon, color: Colors.white, size: 20),
                    ),
                  ),
                  const Spacer(),
                  if (widget.bestScore > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: game.colorA.withValues(alpha: 0.24),
                      ),
                      child: Text(
                        'Best ${widget.bestScore}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                game.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                game.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: glass.textSecondary,
                      height: 1.25,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: game.domain.color.withValues(alpha: 0.2),
                ),
                child: Text(
                  game.domain.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: game.domain.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
