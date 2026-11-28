import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_avatar_rig.dart';
import '../../data/brain_game_models.dart';

/// Shared warm arcade arena wrapper with HUD (**Focus Sparks** in single runs,
/// timer/combo/score with [AnimatedCountText], `Hero` icon transition), live
/// customized Biblical Hero reaction, and instant zero-cooldown Play Again.
class MiniGameScaffold extends StatelessWidget {
  const MiniGameScaffold({
    super.key,
    required this.gameType,
    required this.score,
    required this.combo,
    required this.mascotEmotion,
    required this.child,
    this.mascotCharacter = BiblicalCharacterId.lamb,
    this.focusSparks,
    this.maxFocusSparks = 3,
    this.timeRemainingSeconds,
    this.progressFraction,
    this.isFinished = false,
    this.accuracy = 1.0,
    this.xpAwarded = 0,
    this.isNewRecord = false,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    this.onRestart,
    this.onNextMixGame,
    this.onClose,
  });

  final MiniGameType gameType;
  final int score;
  final int combo;
  final MascotEmotion mascotEmotion;
  final BiblicalCharacterId mascotCharacter;
  final Widget child;

  /// Run-scoped Focus Sparks (never locks users out of playing again).
  final int? focusSparks;
  final int maxFocusSparks;
  final int? timeRemainingSeconds;
  final double? progressFraction;

  final bool isFinished;
  final double accuracy;
  final int xpAwarded;
  final bool isNewRecord;
  final bool isDailyMix;
  final int? dailyMixStep;
  final int? dailyMixTotal;

  final VoidCallback? onRestart;
  final VoidCallback? onNextMixGame;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final isFever = combo >= 5;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 1.2,
              colors: [
                gameType.colorA.withValues(alpha: isFever ? 0.24 : 0.14),
                Colors.transparent,
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: GlassContainer(
                        elevated: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        tintColor: isFever ? glass.accentAmber : gameType.colorA,
                        tintOpacity: isFever ? 0.22 : 0.12,
                        child: Row(
                          children: [
                            GlassIconButton(
                              icon: LucideIcons.x,
                              size: 36,
                              iconSize: 18,
                              onPressed: onClose ??
                                  () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(width: 8),
                            Hero(
                              tag: 'game_badge_${gameType.id}',
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: LinearGradient(
                                    colors: [gameType.colorA, gameType.colorB],
                                  ),
                                ),
                                child: Icon(
                                  gameType.icon,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            UserBiblicalAvatar(
                              emotion: isFever
                                  ? MascotEmotion.celebrating
                                  : mascotEmotion,
                              size: 40,
                              showFrame: false,
                              syncWithTts: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          gameType.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      if (isDailyMix &&
                                          dailyMixStep != null &&
                                          dailyMixTotal != null) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(99),
                                            color: gameType.colorA
                                                .withValues(alpha: 0.25),
                                          ),
                                          child: Text(
                                            'Mix $dailyMixStep/$dailyMixTotal',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (progressFraction != null) ...[
                                    const SizedBox(height: 5),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(
                                        value: progressFraction!.clamp(0.0, 1.0),
                                        minHeight: 5,
                                        backgroundColor:
                                            glass.borderFade.withValues(alpha: 0.35),
                                        valueColor: AlwaysStoppedAnimation(
                                          gameType.colorA,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (focusSparks != null) ...[
                              _FocusSparksPill(
                                sparks: focusSparks!,
                                maxSparks: maxFocusSparks,
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (timeRemainingSeconds != null) ...[
                              _TimerPill(seconds: timeRemainingSeconds!),
                              const SizedBox(width: 8),
                            ],
                            if (combo >= 2) ...[
                              _ComboPill(combo: combo, isFever: isFever),
                              const SizedBox(width: 8),
                            ],
                            _ScorePill(score: score, accent: gameType.colorA),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: isFinished
                          ? _GameResultView(
                              gameType: gameType,
                              mascotCharacter: mascotCharacter,
                              score: score,
                              accuracy: accuracy,
                              xpAwarded: xpAwarded,
                              isNewRecord: isNewRecord,
                              isDailyMix: isDailyMix,
                              dailyMixStep: dailyMixStep,
                              dailyMixTotal: dailyMixTotal,
                              onRestart: onRestart,
                              onNextMixGame: onNextMixGame,
                              onClose: onClose ??
                                  () => Navigator.of(context).maybePop(),
                            )
                          : child,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusSparksPill extends StatelessWidget {
  const _FocusSparksPill({required this.sparks, required this.maxSparks});

  final int sparks;
  final int maxSparks;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Tooltip(
      message: 'Focus Sparks (for this single run — replay anytime!)',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxSparks, (i) {
          final lit = i < sparks;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Icon(
              LucideIcons.sparkles,
              size: 16,
              color: lit
                  ? const Color(0xFFF59E0B)
                  : glass.textSecondary.withValues(alpha: 0.32),
            ),
          );
        }),
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final urgent = seconds <= 10;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: (urgent ? glass.accentCoral : glass.accentSapphire)
            .withValues(alpha: 0.22),
        border: Border.all(
          color: (urgent ? glass.accentCoral : glass.borderMid)
              .withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.timer,
            size: 14,
            color: urgent ? glass.accentCoral : glass.textPrimary,
          ),
          const SizedBox(width: 4),
          Text(
            '${seconds}s',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: urgent ? glass.accentCoral : glass.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComboPill extends StatelessWidget {
  const _ComboPill({required this.combo, required this.isFever});

  final int combo;
  final bool isFever;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        gradient: LinearGradient(
          colors: isFever
              ? const [Color(0xFFF59E0B), Color(0xFFEC4899)]
              : [glass.accentAmber, glass.accentViolet],
        ),
      ),
      child: Text(
        isFever ? 'FEVER x$combo' : 'x$combo',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score, required this.accent});

  final int score;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: accent.withValues(alpha: 0.24),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: AnimatedCountText(
        value: score,
        duration: AppMotion.fast,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _GameResultView extends StatelessWidget {
  const _GameResultView({
    required this.gameType,
    required this.mascotCharacter,
    required this.score,
    required this.accuracy,
    required this.xpAwarded,
    required this.isNewRecord,
    required this.isDailyMix,
    required this.dailyMixStep,
    required this.dailyMixTotal,
    required this.onRestart,
    required this.onNextMixGame,
    required this.onClose,
  });

  final MiniGameType gameType;
  final BiblicalCharacterId mascotCharacter;
  final int score;
  final double accuracy;
  final int xpAwarded;
  final bool isNewRecord;
  final bool isDailyMix;
  final int? dailyMixStep;
  final int? dailyMixTotal;
  final VoidCallback? onRestart;
  final VoidCallback? onNextMixGame;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final pct = (accuracy * 100).round().clamp(0, 100);
    final stars = pct >= 90 ? 3 : (pct >= 65 ? 2 : 1);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: GlassContainer(
          elevated: true,
          tintColor: gameType.colorA,
          tintOpacity: 0.16,
          padding: const EdgeInsets.all(26),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BiblicalMascotWidget(
                  character: mascotCharacter,
                  emotion: MascotEmotion.celebrating,
                  size: 108,
                  speechBubbleText: isNewRecord
                      ? 'New High Score! Baa-rilliant!'
                      : 'Sharp brain! +$xpAwarded XP!',
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final lit = i < stars;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        LucideIcons.star,
                        size: 28,
                        color: lit
                            ? const Color(0xFFFBBF24)
                            : glass.textSecondary.withValues(alpha: 0.3),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text(
                  isNewRecord ? 'New Record!' : '${gameType.title} Complete',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricBox(
                        label: 'Score',
                        value: '$score',
                        color: gameType.colorA,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricBox(
                        label: 'Accuracy',
                        value: '$pct%',
                        color: glass.accentEmerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricBox(
                        label: 'Arcade XP',
                        value: '+$xpAwarded',
                        color: glass.accentAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                    color: gameType.domain.color.withValues(alpha: 0.2),
                  ),
                  child: Text(
                    'Trained: ${gameType.domain.label}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: gameType.domain.color,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (isDailyMix && onNextMixGame != null)
                  SizedBox(
                    width: double.infinity,
                    child: GlassButton(
                      tintColor: gameType.colorA,
                      tintOpacity: 0.35,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onPressed: onNextMixGame,
                      child: Center(
                        child: Text(
                          (dailyMixStep ?? 1) < (dailyMixTotal ?? 3)
                              ? 'Next Brain Mix Game (${(dailyMixStep ?? 1) + 1}/${dailyMixTotal ?? 3})'
                              : 'Claim Daily Mix Bonus!',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      if (onRestart != null)
                        Expanded(
                          child: GlassButton(
                            tintColor: gameType.colorA,
                            tintOpacity: 0.32,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            onPressed: onRestart,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(LucideIcons.rotateCcw, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'Play Again',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (onRestart != null) const SizedBox(width: 10),
                      Expanded(
                        child: GlassButton(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onPressed: onClose,
                          child: const Center(
                            child: Text(
                              'Games Hub',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 240.ms).scale(
              begin: const Offset(0.94, 0.94),
              end: const Offset(1, 1),
              curve: Curves.easeOutBack,
            ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusMd),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
