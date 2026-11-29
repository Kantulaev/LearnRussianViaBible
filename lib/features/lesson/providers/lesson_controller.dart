import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/ui_sound_service.dart';
import '../../../core/audio/wav_synth_generator.dart';
import '../../../core/storage/local_bible_index.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../progression/grace_flame_controller.dart';
import '../data/exercise_generator.dart';
import '../data/lesson_models.dart';

/// Immutable snapshot of an active lesson session.
@immutable
class LessonSessionState {
  const LessonSessionState({
    this.isLoading = true,
    this.errorMessage,
    this.exercises = const [],
    this.chapterPool = const [],
    this.targetLanguageCode = 'rus',
    this.currentIndex = 0,
    this.totalAttempts = 0,
    this.correctAttempts = 0,
    this.isFeedbackVisible = false,
    this.isLastAnswerCorrect = false,
    this.lastCorrectAnswer = '',
    this.lastPersistenceBonusXp = 0,
    this.isCompleted = false,
    this.xpEarned = 0,
    this.previousLevel = 1,
    this.newLevel = 1,
    this.showTransliteration = false,
    this.showStressMarks = true,
    this.showHint = false,
    this.isMistakeReview = false,
    this.isInGentleReview = false,
    this.comboCount = 0,
    this.graceFlame = const GraceFlameSnapshot(),
  });

  final bool isLoading;
  final String? errorMessage;
  final List<LessonExercise> exercises;
  final List<ParallelVersePair> chapterPool;
  final String targetLanguageCode;
  final int currentIndex;
  final int totalAttempts;
  final int correctAttempts;
  final bool isFeedbackVisible;
  final bool isLastAnswerCorrect;
  final String lastCorrectAnswer;
  final int lastPersistenceBonusXp;
  final bool isCompleted;
  final int xpEarned;
  final int previousLevel;
  final int newLevel;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool showHint;
  final bool isMistakeReview;
  final bool isInGentleReview;
  final int comboCount;
  final GraceFlameSnapshot graceFlame;

  LessonExercise? get currentExercise =>
      currentIndex >= 0 && currentIndex < exercises.length
          ? exercises[currentIndex]
          : null;

  double get progress =>
      exercises.isEmpty ? 0.0 : ((currentIndex) / exercises.length).clamp(0.0, 1.0);

  double get accuracy =>
      totalAttempts == 0 ? 1.0 : (correctAttempts / totalAttempts).clamp(0.0, 1.0);

  LessonSessionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    List<LessonExercise>? exercises,
    List<ParallelVersePair>? chapterPool,
    String? targetLanguageCode,
    int? currentIndex,
    int? totalAttempts,
    int? correctAttempts,
    bool? isFeedbackVisible,
    bool? isLastAnswerCorrect,
    String? lastCorrectAnswer,
    int? lastPersistenceBonusXp,
    bool? isCompleted,
    int? xpEarned,
    int? previousLevel,
    int? newLevel,
    bool? showTransliteration,
    bool? showStressMarks,
    bool? showHint,
    bool? isMistakeReview,
    bool? isInGentleReview,
    int? comboCount,
    GraceFlameSnapshot? graceFlame,
  }) {
    return LessonSessionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      exercises: exercises ?? this.exercises,
      chapterPool: chapterPool ?? this.chapterPool,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      currentIndex: currentIndex ?? this.currentIndex,
      totalAttempts: totalAttempts ?? this.totalAttempts,
      correctAttempts: correctAttempts ?? this.correctAttempts,
      isFeedbackVisible: isFeedbackVisible ?? this.isFeedbackVisible,
      isLastAnswerCorrect: isLastAnswerCorrect ?? this.isLastAnswerCorrect,
      lastCorrectAnswer: lastCorrectAnswer ?? this.lastCorrectAnswer,
      lastPersistenceBonusXp:
          lastPersistenceBonusXp ?? this.lastPersistenceBonusXp,
      isCompleted: isCompleted ?? this.isCompleted,
      xpEarned: xpEarned ?? this.xpEarned,
      previousLevel: previousLevel ?? this.previousLevel,
      newLevel: newLevel ?? this.newLevel,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showStressMarks: showStressMarks ?? this.showStressMarks,
      showHint: showHint ?? this.showHint,
      isMistakeReview: isMistakeReview ?? this.isMistakeReview,
      isInGentleReview: isInGentleReview ?? this.isInGentleReview,
      comboCount: comboCount ?? this.comboCount,
      graceFlame: graceFlame ?? this.graceFlame,
    );
  }
}

class LessonSessionNotifier extends Notifier<LessonSessionState> {
  final ExerciseGenerator _generator = ExerciseGenerator();
  final GraceFlameController _graceFlameCtrl = GraceFlameController();
  LessonLaunchArgs? _currentArgs;
  final Set<String> _missedInSession = {};
  final List<LessonExercise> _quickReviewQueue = [];

  @override
  LessonSessionState build() {
    final settings = ref.read(appSettingsProvider);
    return LessonSessionState(
      showTransliteration: settings.showTransliteration,
      showStressMarks: settings.showStressMarks,
    );
  }

  Future<void> start(LessonLaunchArgs args) async {
    _currentArgs = args;
    _missedInSession.clear();
    _quickReviewQueue.clear();
    _graceFlameCtrl.reset();
    final settings = ref.read(appSettingsProvider);

    state = LessonSessionState(
      isLoading: true,
      showTransliteration: settings.showTransliteration,
      showStressMarks: settings.showStressMarks,
      isMistakeReview: args.isMistakeReview,
    );

    try {
      final translations =
          await ref.read(bibleRepositoryProvider).getAvailableTranslations();
      var targetLang = settings.targetTranslationId.split('_').first;
      for (final t in translations) {
        if (t.id == settings.targetTranslationId) {
          targetLang = t.language;
          break;
        }
      }

      if (args.isMistakeReview) {
        final mistakes =
            ref.read(progressionProvider).mistakeBank.values.toList();
        final reviewExercises = _generator.generateMistakeReview(
          mistakes: mistakes,
          targetLanguageCode: targetLang,
        );
        state = state.copyWith(
          isLoading: false,
          exercises: reviewExercises,
          chapterPool: mistakes
              .map(
                (m) => ParallelVersePair(
                  verseId: m.verseId,
                  bookId: m.bookId,
                  chapterNumber: m.chapterNumber,
                  verseNumber: m.verseNumber,
                  bridgeText: m.bridgeText,
                  targetText: m.targetText,
                ),
              )
              .toList(),
          targetLanguageCode: targetLang,
        );
        return;
      }

      // Instant < 1 ms 100% offline lookup when exact course verseRefs are supplied
      // and default Russian/English pair is active (or preloadedChapter is not set).
      final localIndex = ref.read(localBibleIndexProvider);
      if (args.preloadedChapter == null &&
          args.verseRefs.isNotEmpty &&
          settings.bridgeTranslationId == 'BSB' &&
          (settings.targetTranslationId == 'BTI' ||
              settings.targetTranslationId.startsWith('rus'))) {
        final offlinePairs = localIndex.getParallelVerses(args.verseRefs);
        if (offlinePairs.isNotEmpty) {
          final generated = _generator.generateLessonForRound(
            focusVerses: offlinePairs,
            chapterPool: offlinePairs,
            targetLanguageCode: targetLang,
            unitNumber: args.unitNumber,
            roundNumber: args.roundNumber,
            totalRounds: args.totalRounds,
          );
          state = state.copyWith(
            isLoading: false,
            exercises: generated,
            chapterPool: offlinePairs,
            targetLanguageCode: targetLang,
          );
          return;
        }
      }

      final parallelChapter = args.preloadedChapter ??
          await ref.read(bibleRepositoryProvider).getParallelChapter(
                bridgeTranslationId: settings.bridgeTranslationId,
                targetTranslationId: settings.targetTranslationId,
                bookId: args.bookId,
                chapterNumber: args.chapterNumber,
              );

      final allVerses = parallelChapter.verses;
      var focus = allVerses;
      if (args.startVerse != null && args.endVerse != null) {
        final ranged = allVerses
            .where((v) =>
                v.verseNumber >= args.startVerse! &&
                v.verseNumber <= args.endVerse!)
            .toList();
        if (ranged.isNotEmpty) {
          focus = ranged;
        }
      } else if (allVerses.length > 6) {
        focus = allVerses.take(6).toList();
      }

      final generated = args.totalRounds > 1
          ? _generator.generateLessonForRound(
              focusVerses: focus,
              chapterPool: allVerses,
              targetLanguageCode: targetLang,
              unitNumber: args.unitNumber,
              roundNumber: args.roundNumber,
              totalRounds: args.totalRounds,
            )
          : _generator.generateLesson(
              focusVerses: focus,
              chapterPool: allVerses,
              targetLanguageCode: targetLang,
              unitNumber: args.unitNumber,
              maxSteps: 6,
            );

      state = state.copyWith(
        isLoading: false,
        exercises: generated,
        chapterPool: allVerses,
        targetLanguageCode: targetLang,
      );
    } catch (e) {
      ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  void toggleTransliteration() {
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    final enabled = !state.showTransliteration;
    state = state.copyWith(showTransliteration: enabled);
    // Persist the choice so it survives app restarts and applies globally.
    ref.read(appSettingsProvider.notifier).setShowTransliteration(enabled);
  }

  void toggleStressMarks() {
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    final enabled = !state.showStressMarks;
    state = state.copyWith(showStressMarks: enabled);
    ref.read(appSettingsProvider.notifier).setShowStressMarks(enabled);
  }

  void toggleHint() {
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    state = state.copyWith(showHint: !state.showHint);
  }

  /// Records a completed Verse Discovery step and moves right along.
  Future<void> completeDiscovery() async {
    await _advanceOrFinish();
  }

  /// Evaluates a graded exercise submission.
  Future<void> submitResult({
    required bool isCorrect,
    required String correctAnswerText,
  }) async {
    final current = state.currentExercise;
    if (current == null || state.isFeedbackVisible) return;

    final nextTotal = state.totalAttempts + 1;
    final nextCorrect = isCorrect ? state.correctAttempts + 1 : state.correctAttempts;
    final nextExercises = state.exercises;
    var persistenceBonusEarnedHere = 0;

    if (!isCorrect) {
      _missedInSession.add(current.versePair.verseId);
      _graceFlameCtrl.recordMistake();

      // Queue into Mistake Bank quietly (zero hearts or lockout penalty!)
      final settings = ref.read(appSettingsProvider);
      await ref.read(progressionProvider.notifier).recordMistake(
            current.versePair,
            bridgeTranslationId: settings.bridgeTranslationId,
            targetTranslationId: settings.targetTranslationId,
          );

      // Queue compact Gentle Review step at the end after all main steps finish
      if (!current.id.startsWith('review_') &&
          !_quickReviewQueue.any((q) => q.versePair.verseId == current.versePair.verseId)) {
        _quickReviewQueue.add(
          _generator.createRetryExercise(
            current,
            chapterPool: state.chapterPool,
            targetLanguageCode: state.targetLanguageCode,
          ),
        );
      }
    } else {
      if (current.id.startsWith('review_') || state.isInGentleReview) {
        persistenceBonusEarnedHere = _graceFlameCtrl.recordGentleRecovery();
        await ref.read(progressionProvider.notifier).recordGentleRecovery(
              persistenceXp: 0, // Awarded in final session XP summary cleanly
            );
      }
      if (state.isMistakeReview) {
        await ref.read(progressionProvider.notifier).resolveMistake(
              current.versePair.verseId,
              persistenceXp: 5,
            );
      }
      if (current is VanishingEchoExercise) {
        await ref.read(progressionProvider.notifier).recordMemorizerPracticed();
      }
    }

    final nextCombo = isCorrect ? state.comboCount + 1 : 0;
    if (isCorrect) {
      ref.read(uiSoundServiceProvider).playCorrectForCombo(nextCombo);
    } else {
      ref.read(uiSoundServiceProvider).play(UiSoundEffect.wrong);
    }

    state = state.copyWith(
      exercises: nextExercises,
      totalAttempts: nextTotal,
      correctAttempts: nextCorrect,
      isFeedbackVisible: true,
      isLastAnswerCorrect: isCorrect,
      lastCorrectAnswer: correctAnswerText,
      lastPersistenceBonusXp: persistenceBonusEarnedHere,
      comboCount: nextCombo,
      graceFlame: _graceFlameCtrl.state,
    );
  }

  Future<void> continueAfterFeedback() async {
    await _advanceOrFinish();
  }

  Future<void> _advanceOrFinish() async {
    final nextIdx = state.currentIndex + 1;
    if (nextIdx < state.exercises.length) {
      state = state.copyWith(
        currentIndex: nextIdx,
        isFeedbackVisible: false,
        showHint: false,
      );
      return;
    }

    if (_quickReviewQueue.isNotEmpty) {
      final flush = List<LessonExercise>.from(_quickReviewQueue);
      _quickReviewQueue.clear();
      state = state.copyWith(
        exercises: [...state.exercises, ...flush],
        currentIndex: nextIdx,
        isFeedbackVisible: false,
        showHint: false,
        isInGentleReview: true,
      );
      return;
    }

    // Lesson finished! Persist progression, XP, level-up, streak, stars.
    final practiced = state.exercises.map((e) => e.versePair.verseId).toSet();
    final result = await ref.read(progressionProvider.notifier).completeLesson(
          lessonId: _currentArgs?.lessonId,
          baseXp: _currentArgs?.baseXp ?? 15,
          accuracy: state.accuracy,
          practicedVerseIds: practiced,
          totalRounds: _currentArgs?.totalRounds ?? 1,
          isMistakeReview: state.isMistakeReview,
          radiantFinishOverride:
              !state.isMistakeReview && _graceFlameCtrl.isRadiantFinish,
          persistenceXpEarned: _graceFlameCtrl.persistenceBonusXpEarned,
        );

    await ref.read(firebaseTelemetryProvider).logLessonCompleted(
          bookId: _currentArgs?.bookId ?? 'GEN',
          chapter: _currentArgs?.chapterNumber ?? 1,
          xpEarned: result.xpAwarded,
          accuracyPct: (state.accuracy * 100).round(),
        );

    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    state = state.copyWith(
      isFeedbackVisible: false,
      isCompleted: true,
      xpEarned: result.xpAwarded,
      previousLevel: result.previousLevel,
      newLevel: result.newLevel,
    );
  }
}

final lessonSessionProvider =
    NotifierProvider<LessonSessionNotifier, LessonSessionState>(
  LessonSessionNotifier.new,
);
