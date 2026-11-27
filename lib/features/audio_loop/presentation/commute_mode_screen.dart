import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../data/audio_loop_state.dart';
import '../providers/audio_loop_controller.dart';

/// Distraction-free full-screen Liquid Glass Driving/Walking Commute Mode UI.
class CommuteModeScreen extends ConsumerWidget {
  const CommuteModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final loop = ref.watch(audioLoopProvider);
    final controller = ref.read(audioLoopProvider.notifier);
    final verse = loop.currentVerse;

    final phaseColor = switch (loop.phase) {
      LoopPhase.idle => glass.textSecondary,
      LoopPhase.bridge => glass.accentSapphire,
      LoopPhase.gap => glass.textSecondary,
      LoopPhase.slowTarget => glass.accentAmber,
      LoopPhase.shadowSilence => glass.accentEmerald,
      LoopPhase.naturalTarget => glass.accentViolet,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassIconButton(
                          icon: LucideIcons.arrowLeft,
                          size: 42,
                          iconSize: 20,
                          onPressed: () {
                            controller.stop();
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            loop.title,
                            style: AppTypography.uiHeading(
                              color: glass.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          loop.verses.isEmpty
                              ? '0/0'
                              : '${loop.currentIndex + 1}/${loop.verses.length}',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                color: glass.textSecondary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Animated Phase Ring
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(GlassTokens.radiusPill),
                        color: phaseColor.withValues(alpha: 0.2),
                        border: Border.all(
                          color: phaseColor.withValues(alpha: 0.7),
                          width: 2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.headphones,
                              size: 18, color: phaseColor),
                          const SizedBox(width: 8),
                          Text(
                            loop.phase.label,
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
                    ),
                    const SizedBox(height: 20),

                    // High-contrast Current Verse Card
                    Expanded(
                      child: Center(
                        child: GlassCard(
                          elevated: true,
                          padding: const EdgeInsets.all(24),
                          child: verse == null
                              ? const Text('No verses loaded.')
                              : SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${verse.bookId} ${verse.chapterNumber}:${verse.verseNumber}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              color: glass.accentSapphire,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        verse.targetText,
                                        textAlign: TextAlign.center,
                                        style: AppTypography.scriptureStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          color: glass.textPrimary,
                                          height: 1.45,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        verse.bridgeText,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              color: glass.textSecondary,
                                              height: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Loop Options (Bridge toggle, Silence duration, Sleep timer)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          GlassButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            tintColor:
                                loop.includeBridge ? glass.accentSapphire : null,
                            tintOpacity: loop.includeBridge ? 0.26 : 0.0,
                            onPressed: controller.toggleIncludeBridge,
                            child: Text(
                              loop.includeBridge ? 'Bridge: ON' : 'Bridge: OFF',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          for (final sec in [2, 3, 5]) ...[
                            GlassButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              tintColor: loop.silenceSeconds == sec
                                  ? glass.accentEmerald
                                  : null,
                              tintOpacity:
                                  loop.silenceSeconds == sec ? 0.26 : 0.0,
                              onPressed: () =>
                                  controller.setSilenceSeconds(sec),
                              child: Text(
                                '${sec}s pause',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          for (final opt in SleepTimerOption.values) ...[
                            GlassButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              tintColor: loop.sleepTimer == opt
                                  ? glass.accentViolet
                                  : null,
                              tintOpacity: loop.sleepTimer == opt ? 0.26 : 0.0,
                              onPressed: () => controller.setSleepTimer(opt),
                              child: Text(
                                'Sleep: ${opt.label}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Extra-large Transport Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GlassIconButton(
                          icon: LucideIcons.skipBack,
                          size: 56,
                          iconSize: 24,
                          onPressed: controller.previousVerse,
                        ),
                        const SizedBox(width: 18),
                        GlassIconButton(
                          icon: loop.isPlaying
                              ? LucideIcons.pause
                              : LucideIcons.play,
                          size: 76,
                          iconSize: 32,
                          tintColor: glass.accentSapphire,
                          onPressed: controller.togglePlayPause,
                        ),
                        const SizedBox(width: 18),
                        GlassIconButton(
                          icon: LucideIcons.skipForward,
                          size: 56,
                          iconSize: 24,
                          onPressed: controller.nextVerse,
                        ),
                        const SizedBox(width: 12),
                        GlassIconButton(
                          icon: LucideIcons.repeat,
                          size: 48,
                          iconSize: 20,
                          tintColor: glass.accentAmber,
                          onPressed: controller.repeatCurrentVerse,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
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
