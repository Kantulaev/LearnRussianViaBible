import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_avatar_rig.dart';
import '../../learning_path/data/progression_models.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../progression/data/biblical_ranks.dart';
import '../providers/avatar_provider.dart';

enum _StudioTab {
  heroes('Heroes', LucideIcons.users),
  tunics('Tunics', LucideIcons.shirt),
  props('Props', LucideIcons.sparkles),
  frames('Frames', LucideIcons.sun),
  titles('Titles', LucideIcons.award);

  const _StudioTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Interactive Biblical Avatar Studio (`/profile/avatar-studio`) where users
/// customize their signature Biblical character across 5 free unlockable layers.
class AvatarStudioScreen extends ConsumerStatefulWidget {
  const AvatarStudioScreen({super.key});

  @override
  ConsumerState<AvatarStudioScreen> createState() => _AvatarStudioScreenState();
}

class _AvatarStudioScreenState extends ConsumerState<AvatarStudioScreen> {
  _StudioTab _tab = _StudioTab.heroes;
  late final ConfettiController _sparkleCtrl;
  int _inspireSpinTick = 0;

  @override
  void initState() {
    super.initState();
    _sparkleCtrl = ConfettiController(
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _sparkleCtrl.dispose();
    super.dispose();
  }

  void _celebrateSparkle() {
    if (!AppMotion.respectReducedMotion(context)) {
      _sparkleCtrl.play();
    }
  }

  Future<void> _onInspire() async {
    _celebrateSparkle();
    setState(() => _inspireSpinTick++);
    await ref.read(avatarConfigProvider.notifier).inspireCompanion();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final config = ref.watch(avatarConfigProvider);
    final prog = ref.watch(progressionProvider);
    final avatarNotifier = ref.read(avatarConfigProvider.notifier);
    final activeRank = config.effectiveRank(prog.level);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: Stack(
                children: [
                  Column(
                    children: [
                      // Header Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            GlassIconButton(
                              icon: LucideIcons.arrowLeft,
                              size: 40,
                              iconSize: 18,
                              onPressed: () => context.pop(),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Biblical Character Studio',
                                style: AppTypography.uiHeading(
                                  fontSize: 20,
                                  color: glass.textPrimary,
                                ),
                              ),
                            ),
                            GlassButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              tintColor: glass.accentAmber,
                              tintOpacity: 0.24,
                              onPressed: _onInspire,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.wandSparkles, size: 15),
                                  SizedBox(width: 6),
                                  Text(
                                    'Inspire',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Top Live Stage
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: GlassCard(
                          elevated: true,
                          tintColor: config.frame.secondary,
                          tintOpacity: 0.14,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Builder(
                                builder: (ctx) {
                                  Widget stageAvatar = UserBiblicalAvatar(
                                    size: 132,
                                    showFrame: true,
                                    emotion: MascotEmotion.happy,
                                    heroTag: 'user_biblical_avatar',
                                    speechBubbleText: config.hero.boopPhrases.first,
                                    onTapOverride: _celebrateSparkle,
                                  );
                                  if (_inspireSpinTick > 0) {
                                    stageAvatar = stageAvatar
                                        .animate(
                                          key: ValueKey('sp_$_inspireSpinTick'),
                                        )
                                        .rotate(
                                          begin: -0.05,
                                          end: 0,
                                          duration: 380.ms,
                                          curve: AppMotion.springCurve,
                                        )
                                        .scale(
                                          begin: const Offset(0.86, 0.86),
                                          end: const Offset(1.0, 1.0),
                                          duration: 400.ms,
                                          curve: AppMotion.springCurve,
                                        );
                                  }
                                  return stageAvatar;
                                },
                              ),
                              const SizedBox(height: 10),
                              Text(
                                config.hero.displayName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: activeRank.accentColor
                                          .withValues(alpha: 0.16),
                                    ),
                                    child: Text(
                                      '${activeRank.title} · Lv ${prog.level}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: activeRank.accentColor,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: glass.accentAmber
                                          .withValues(alpha: 0.16),
                                    ),
                                    child: Text(
                                      config.prop.label,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: glass.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Segmented Category Tabs
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final tab in _StudioTab.values) ...[
                                GlassButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  tintColor: _tab == tab
                                      ? glass.accentAmber
                                      : glass.textTertiary,
                                  tintOpacity: _tab == tab ? 0.28 : 0.06,
                                  onPressed: () => setState(() => _tab = tab),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(tab.icon, size: 15),
                                      const SizedBox(width: 6),
                                      Text(
                                        tab.label,
                                        style: TextStyle(
                                          fontWeight: _tab == tab
                                              ? FontWeight.w900
                                              : FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Grid / List Content
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: AppMotion.effectiveDuration(
                            context,
                            AppMotion.fast,
                          ),
                          child: ListView(
                            key: ValueKey(_tab),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                            children: _buildTabItems(
                              context,
                              config: config,
                              prog: prog,
                              notifier: avatarNotifier,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: IgnorePointer(
                      child: ConfettiWidget(
                        confettiController: _sparkleCtrl,
                        blastDirectionality: BlastDirectionality.explosive,
                        numberOfParticles: 16,
                        emissionFrequency: 0.08,
                        colors: const [
                          Color(0xFFD99B26),
                          Color(0xFF2F8F6B),
                          Color(0xFF3A82A8),
                          Color(0xFFFDE047),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTabItems(
    BuildContext context, {
    required UserAvatarConfig config,
    required UserProgressionState prog,
    required AvatarConfigNotifier notifier,
  }) {
    switch (_tab) {
      case _StudioTab.heroes:
        return [
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 520 ? 3 : 2;
              final tileW = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final hero in BiblicalHeroId.values)
                    SizedBox(
                      width: tileW,
                      child: _StudioOptionCard(
                        title: hero.displayName,
                        subtitle: hero.role,
                        unlockLabel: hero.unlockLabel,
                        unlocked: UserAvatarConfig.isHeroUnlocked(hero, prog),
                        selected: config.hero == hero,
                        accent: const Color(0xFFD9822B),
                        preview: BiblicalAvatarRig(
                          config: config.copyWith(hero: hero),
                          size: 62,
                          showFrame: false,
                          syncWithTts: false,
                        ),
                        onSelect: () {
                          _celebrateSparkle();
                          notifier.setHero(hero);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ];

      case _StudioTab.tunics:
        return [
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 520 ? 3 : 2;
              final tileW = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final dye in AvatarTunicDye.values)
                    SizedBox(
                      width: tileW,
                      child: _StudioOptionCard(
                        title: dye.label,
                        subtitle: 'Biblical Tunic Palette',
                        unlockLabel: dye.unlockLabel,
                        unlocked: UserAvatarConfig.isTunicUnlocked(dye, prog),
                        selected: config.tunic == dye,
                        accent: dye.primary,
                        preview: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dye.primary,
                            border: Border.all(color: dye.trim, width: 4),
                          ),
                        ),
                        onSelect: () {
                          _celebrateSparkle();
                          notifier.setTunic(dye);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ];

      case _StudioTab.props:
        return [
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 520 ? 3 : 2;
              final tileW = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final prop in AvatarProp.values)
                    SizedBox(
                      width: tileW,
                      child: _StudioOptionCard(
                        title: prop.label,
                        subtitle: 'Animated Prop',
                        unlockLabel: prop.unlockLabel,
                        unlocked: UserAvatarConfig.isPropUnlocked(prop, prog),
                        selected: config.prop == prop,
                        accent: const Color(0xFF2F8F6B),
                        preview: BiblicalAvatarRig(
                          config: config.copyWith(prop: prop),
                          size: 60,
                          showFrame: false,
                          syncWithTts: false,
                        ),
                        onSelect: () {
                          _celebrateSparkle();
                          notifier.setProp(prop);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ];

      case _StudioTab.frames:
        return [
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 520 ? 3 : 2;
              final tileW = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final frame in AvatarFrame.values)
                    SizedBox(
                      width: tileW,
                      child: _StudioOptionCard(
                        title: frame.label,
                        subtitle: 'Living Medallion Aura',
                        unlockLabel: frame.unlockLabel,
                        unlocked: UserAvatarConfig.isFrameUnlocked(frame, prog),
                        selected: config.frame == frame,
                        accent: frame.secondary,
                        preview: BiblicalAvatarRig(
                          config: config.copyWith(frame: frame),
                          size: 62,
                          showFrame: true,
                          syncWithTts: false,
                        ),
                        onSelect: () {
                          _celebrateSparkle();
                          notifier.setFrame(frame);
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ];

      case _StudioTab.titles:
        return [
          for (final rank in BiblicalRanks.tiers) ...[
            Builder(
              builder: (ctx) {
                final unlocked = prog.level >= rank.minLevel;
                final selected = config.selectedRankId == rank.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassContainer(
                    tintColor: selected ? rank.accentColor : null,
                    tintOpacity: selected ? 0.20 : 0.04,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: InkWell(
                      onTap: unlocked
                          ? () => notifier.setRankTitle(rank.id)
                          : null,
                      child: Row(
                        children: [
                          Icon(
                            unlocked
                                ? (selected
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.award)
                                : LucideIcons.lock,
                            size: 20,
                            color: unlocked
                                ? rank.accentColor
                                : const Color(0xFF9E9384),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rank.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  unlocked
                                      ? rank.verseMotto
                                      : 'Unlocks at Level ${rank.minLevel}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: unlocked
                                            ? rank.accentColor
                                            : const Color(0xFF8C7E6C),
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Lv ${rank.minLevel}+',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: rank.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ];
    }
  }
}

class _StudioOptionCard extends StatelessWidget {
  const _StudioOptionCard({
    required this.title,
    required this.subtitle,
    required this.unlockLabel,
    required this.unlocked,
    required this.selected,
    required this.accent,
    required this.preview,
    required this.onSelect,
  });

  final String title;
  final String subtitle;
  final String unlockLabel;
  final bool unlocked;
  final bool selected;
  final Color accent;
  final Widget preview;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Opacity(
      opacity: unlocked ? 1.0 : 0.72,
      child: GlassCard(
        elevated: selected,
        tintColor: selected
            ? accent
            : (unlocked ? glass.accentAmber : const Color(0xFFD6CBB8)),
        tintOpacity: selected ? 0.24 : 0.08,
        padding: const EdgeInsets.all(14),
        onTap: unlocked
            ? onSelect
            : () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('$title · $unlockLabel'),
                    ),
                  );
              },
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (selected)
                  Icon(LucideIcons.circleCheck, size: 17, color: accent)
                else if (!unlocked)
                  const Icon(
                    LucideIcons.lock,
                    size: 16,
                    color: Color(0xFFD99B26),
                  ),
              ],
            ),
            preview,
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              unlocked ? subtitle : unlockLabel,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: unlocked
                        ? glass.textSecondary
                        : const Color(0xFFB47812),
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
