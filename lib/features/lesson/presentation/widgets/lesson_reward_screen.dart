import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_avatar_rig.dart';
import '../../../progression/grace_flame_controller.dart';
import '../../../root_explorer/data/root_explorer_service.dart';
import '../../../root_explorer/data/root_models.dart';
import '../../../root_explorer/presentation/post_lesson_root_card.dart';

/// Celebratory lesson completion screen with Confetti, customized Hero Avatar,
/// XP gain, Radiant/Persistence Flame bonus, accuracy, streak & Level-Up badge.
class LessonRewardScreen extends StatefulWidget {
  const LessonRewardScreen({
    super.key,
    required this.xpEarned,
    required this.accuracy,
    required this.streakDays,
    required this.previousLevel,
    required this.newLevel,
    required this.onDone,
    this.lessonTexts = const [],
    this.audioService,
    this.graceFlame,
  });

  final int xpEarned;
  final double accuracy;
  final int streakDays;
  final int previousLevel;
  final int newLevel;
  final VoidCallback onDone;
  final List<String> lessonTexts;
  final AudioService? audioService;
  final GraceFlameSnapshot? graceFlame;

  @override
  State<LessonRewardScreen> createState() => _LessonRewardScreenState();
}

class _LessonRewardScreenState extends State<LessonRewardScreen> {
  late final ConfettiController _confettiController;
  RussianRootEntry? _discoveredRoot;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    )..play();
    _loadRootInsight();
  }

  Future<void> _loadRootInsight() async {
    if (widget.audioService == null) return;
    try {
      final service = await RootExplorerService.load();
      final root = service.findFirstInTexts(widget.lessonTexts);
      if (mounted && root != null) {
        setState(() => _discoveredRoot = root);
      }
    } catch (_) {}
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const UserBiblicalAvatar(
                        emotion: MascotEmotion.celebrating,
                        size: 92,
                        showFrame: true,
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 96,
                        height: 96,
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
                          size: 44,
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
                    ],
                  ),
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
                  if (widget.graceFlame != null &&
                      (widget.graceFlame!.isRadiantFinish ||
                          widget.graceFlame!.persistenceBonusXpEarned > 0)) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(GlassTokens.radiusPill),
                        ),
                        color: glass.accentAmber.withValues(alpha: 0.18),
                        border: Border.all(
                          color: glass.accentAmber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.flame,
                            size: 16,
                            color: glass.accentAmber,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.graceFlame!.isRadiantFinish
                                ? 'Radiant Finish · +10 Bonus XP'
                                : 'Gentle Review Rekindled · +${widget.graceFlame!.persistenceBonusXpEarned} Persistence XP',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: glass.textPrimary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                        child: TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: widget.xpEarned),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, xpVal, _) => _RewardStatCard(
                            icon: LucideIcons.zap,
                            color: glass.accentGold,
                            value: '+$xpVal',
                            label: l10n.earnedXpLabel,
                          ),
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
                  if (_discoveredRoot != null && widget.audioService != null) ...[
                    const SizedBox(height: 18),
                    PostLessonRootCard(
                      root: _discoveredRoot!,
                      audioService: widget.audioService!,
                    ),
                  ],
                  const SizedBox(height: 24),
                  TactileGlassButton(
                    expand: true,
                    color: glass.accentEmerald,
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
