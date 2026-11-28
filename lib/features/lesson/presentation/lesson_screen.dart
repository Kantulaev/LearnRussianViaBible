import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/language/russian_stress_service.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';
import '../../../core/widgets/stressed_russian_text.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../progression/presentation/widgets/grace_flame_widget.dart';
import '../data/lesson_models.dart';
import '../providers/lesson_controller.dart';
import 'widgets/cloze_exercise_widget.dart';
import 'widgets/lesson_feedback_sheet.dart';
import 'widgets/lesson_finale_widgets.dart';
import 'widgets/lesson_reward_screen.dart';
import 'widgets/listening_exercise_widget.dart';
import 'widgets/matching_pairs_exercise_widget.dart';
import 'widgets/verse_intro_card.dart';
import 'widgets/word_bank_exercise_widget.dart';

/// Full-screen interactive Duolingo-style Lesson runner supporting all 5
/// dynamically generated parallel-verse exercises, TTS, Mistake Bank retries,
/// and reward celebration.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({
    super.key,
    required this.args,
  });

  final LessonLaunchArgs args;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(lessonSessionProvider.notifier).start(widget.args);
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _handleGradedSubmit({
    required bool isCorrect,
    required String correctAnswer,
  }) {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      if (isCorrect) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
    ref.read(lessonSessionProvider.notifier).submitResult(
          isCorrect: isCorrect,
          correctAnswerText: correctAnswer,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final session = ref.watch(lessonSessionProvider);
    final notifier = ref.read(lessonSessionProvider.notifier);
    final progression = ref.watch(progressionProvider);
    final audio = ref.watch(audioServiceProvider);

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        if (event.logicalKey == LogicalKeyboardKey.space &&
            session.currentExercise != null) {
          audio.speak(
            session.currentExercise!.versePair.targetText,
            languageCode: session.targetLanguageCode,
            speed: 1.0,
          );
        } else if (event.logicalKey == LogicalKeyboardKey.enter &&
            session.isFeedbackVisible) {
          notifier.continueAfterFeedback();
        }
      },
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: session.isCompleted
                  ? LessonRewardScreen(
                      xpEarned: session.xpEarned,
                      accuracy: session.accuracy,
                      streakDays: progression.currentStreak,
                      previousLevel: session.previousLevel,
                      newLevel: session.newLevel,
                      lessonTexts: session.chapterPool
                          .map((v) => v.targetText)
                          .toList(growable: false),
                      audioService: audio,
                      graceFlame: session.graceFlame,
                      onDone: () {
                        audio.stop();
                        context.pop();
                      },
                    )
                  : Column(
                      children: [
                        // Top bar with Close, Glass progress bar, Hearts
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Row(
                            children: [
                              GlassIconButton(
                                icon: LucideIcons.x,
                                size: 40,
                                iconSize: 18,
                                onPressed: () {
                                  audio.stop();
                                  context.pop();
                                },
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GlassContainer(
                                  height: 16,
                                  padding: const EdgeInsets.all(2),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(GlassTokens.radiusPill),
                                  ),
                                  showShadow: false,
                                  child: AnimatedFractionallySizedBox(
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutCubic,
                                    alignment: Alignment.centerLeft,
                                    widthFactor: session.progress,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          GlassTokens.radiusPill,
                                        ),
                                        gradient: LinearGradient(
                                          colors: [
                                            glass.accentSapphire,
                                            glass.accentEmerald,
                                            glass.accentGold,
                                          ],
                                        ),
                                      ),
                                    )
                                        .animate(
                                          onPlay: (c) => c.repeat(),
                                        )
                                        .shimmer(
                                          duration: 1800.ms,
                                          color: Colors.white
                                              .withValues(alpha: 0.35),
                                        ),
                                  ),
                                ),
                              ),
                              if (session.comboCount >= 2) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      GlassTokens.radiusPill,
                                    ),
                                    gradient: LinearGradient(
                                      colors: [
                                        glass.accentAmber,
                                        glass.accentGold,
                                      ],
                                    ),
                                  ),
                                  child: Text(
                                    '${session.comboCount}x 🔥',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black,
                                    ),
                                  ),
                                )
                                    .animate(
                                      key: ValueKey(session.comboCount),
                                    )
                                    .scale(
                                      begin: const Offset(0.7, 0.7),
                                      end: const Offset(1.0, 1.0),
                                      duration: 280.ms,
                                      curve: Curves.elasticOut,
                                    ),
                              ],
                              const SizedBox(width: 12),
                              GraceFlameWidget(
                                snapshot: session.graceFlame,
                                compact: true,
                                onTap: () {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        content: Text(
                                          'Lamp of Focus (${session.graceFlame.flameState.label}): Mistakes never lock you out — fix them at the end to rekindle +5 XP!',
                                        ),
                                      ),
                                    );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Inline learner toggles: Translit, Stress, Hint
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                if (session.isInGentleReview)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GlassContainer(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(GlassTokens.radiusPill),
                                      ),
                                      tintColor: glass.accentAmber,
                                      tintOpacity: 0.24,
                                      showShadow: false,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            LucideIcons.flame,
                                            size: 13,
                                            color: glass.accentAmber,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Gentle Review · +5 XP',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (widget.args.isMistakeReview)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GlassContainer(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(GlassTokens.radiusPill),
                                      ),
                                      tintColor: glass.accentCoral,
                                      tintOpacity: 0.2,
                                      showShadow: false,
                                      child: Text(
                                        l10n.mistakeReviewBanner,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                _ToggleChip(
                                  icon: LucideIcons.type,
                                  label: l10n.transliterationToggle,
                                  active: session.showTransliteration,
                                  activeColor: glass.accentSapphire,
                                  onTap: notifier.toggleTransliteration,
                                ),
                                const SizedBox(width: 8),
                                const StressMarkTogglePill(),
                                const SizedBox(width: 8),
                                _ToggleChip(
                                  icon: LucideIcons.lightbulb,
                                  label: l10n.hintToggle,
                                  active: session.showHint,
                                  activeColor: glass.accentAmber,
                                  onTap: notifier.toggleHint,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Main body
                        Expanded(
                          child: Stack(
                            children: [
                              _buildBody(
                                context,
                                session: session,
                                notifier: notifier,
                                audio: audio,
                              ),
                              if (session.isFeedbackVisible)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: LessonFeedbackSheet(
                                    isCorrect: session.isLastAnswerCorrect,
                                    correctAnswer: session.lastCorrectAnswer,
                                    persistenceBonusXp:
                                        session.lastPersistenceBonusXp,
                                    onContinue: notifier.continueAfterFeedback,
                                  ),
                                ),
                            ],
                          ),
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

  Widget _buildBody(
    BuildContext context, {
    required LessonSessionState session,
    required LessonSessionNotifier notifier,
    required dynamic audio,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    if (session.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: glass.accentSapphire),
            const SizedBox(height: 14),
            Text(
              l10n.loadingChapter,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: glass.textSecondary),
            ),
          ],
        ),
      );
    }

    if (session.errorMessage != null || session.exercises.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            tintColor: glass.accentCoral,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.wifiOff, color: glass.accentCoral, size: 32),
                const SizedBox(height: 12),
                Text(
                  l10n.offlineLoadError,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    GlassButton(
                      tintColor: glass.accentSapphire,
                      onPressed: () {
                        audio.stop();
                        context.go('/settings');
                      },
                      child: Text(l10n.tabSettings),
                    ),
                    GlassButton(
                      tintColor: glass.accentAmber,
                      onPressed: () => notifier.start(widget.args),
                      child: Text(l10n.retryButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final showStress = ref.watch(showStressMarksProvider);
    final exercise = session.currentExercise!;
    final companion = BiblicalCharacterId.forUnit(bookUsfm: widget.args.bookId);
    final mascotEmotion = session.isFeedbackVisible
        ? (session.isLastAnswerCorrect
            ? MascotEmotion.happy
            : MascotEmotion.encouraging)
        : MascotEmotion.thinking;
    final mascotPrompt = session.isFeedbackVisible
        ? (session.isLastAnswerCorrect
            ? 'Awesome! You nailed it!'
            : 'Almost there—give it another shot!')
        : 'Tap any Russian word to hear it aloud!';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        session.isFeedbackVisible ? 190 : 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BiblicalMascotWidget(
              character: companion,
              emotion: mascotEmotion,
              size: MediaQuery.sizeOf(context).width < 420 ? 76 : 96,
              speechBubbleText: mascotPrompt,
            ),
          ),
          if (session.showHint && exercise.hintText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassContainer(
                tintColor: glass.accentAmber,
                tintOpacity: 0.16,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                borderRadius: const BorderRadius.all(
                  Radius.circular(GlassTokens.radiusMd),
                ),
                showShadow: false,
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.lightbulb,
                      size: 16,
                      color: glass.accentAmber,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        exercise.hintText!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: glass.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: context.glass.accentAmber.withValues(alpha: 0.14),
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                  border: Border.all(
                    color: context.glass.accentAmber.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.bookOpen,
                      size: 13,
                      color: context.glass.accentAmber,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${exercise.versePair.bookId} ${exercise.versePair.chapterNumber}:${exercise.versePair.verseNumber}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: context.glass.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: AppMotion.effectiveDuration(context, AppMotion.normal),
            switchInCurve: AppMotion.easeOut,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey('${exercise.id}_${session.currentIndex}'),
              child: switch (exercise) {
                VerseDiscoveryExercise() => VerseIntroCard(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    onContinue: notifier.completeDiscovery,
                  ),
                WordBankExercise() => WordBankExerciseWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                ClozeExercise() => ClozeExerciseWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                MatchingPairsExercise() => MatchingPairsExerciseWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onComplete: _handleGradedSubmit,
                  ),
                ListeningExercise() => ListeningExerciseWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                ScrollScrambleExercise() => ScrollScrambleLessonWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                VerseDetectiveExercise() => VerseDetectiveLessonWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                TrueFalseBlitzExercise() => TrueFalseBlitzLessonWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
                VanishingEchoExercise() => VanishingEchoLessonWidget(
                    exercise: exercise,
                    targetLanguageCode: session.targetLanguageCode,
                    audioService: audio,
                    showTransliteration: session.showTransliteration,
                    showStressMarks: showStress,
                    isLocked: session.isFeedbackVisible,
                    onCheck: _handleGradedSubmit,
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassButton(
      tintColor: active ? activeColor : null,
      tintOpacity: active ? 0.24 : 0.0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusPill),
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: active ? activeColor : glass.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: active ? glass.textPrimary : glass.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
