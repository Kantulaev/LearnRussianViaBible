import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/language/russian_tokenizer.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';
import '../../domain/flexible_answer_validator.dart';

/// Step 6 Finale for Units 1–2: assemble Cyrillic letters for a short word.
class ScrollScrambleLessonWidget extends StatefulWidget {
  const ScrollScrambleLessonWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.isLocked,
    required this.onCheck,
  });

  final ScrollScrambleExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<ScrollScrambleLessonWidget> createState() =>
      _ScrollScrambleLessonWidgetState();
}

class _ScrollScrambleLessonWidgetState
    extends State<ScrollScrambleLessonWidget> {
  final List<int> _pickedIndices = [];

  static String _fold(String s) => s.toLowerCase().replaceAll('ё', 'е');

  @override
  void didUpdateWidget(covariant ScrollScrambleLessonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _pickedIndices.clear();
    }
  }

  void _tapPool(int idx) {
    if (widget.isLocked || _pickedIndices.contains(idx)) return;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.chipPick);
    } catch (_) {}
    setState(() => _pickedIndices.add(idx));
  }

  void _removeAt(int pos) {
    if (widget.isLocked) return;
    setState(() => _pickedIndices.removeAt(pos));
  }

  void _submit() {
    final user =
        _pickedIndices.map((i) => widget.exercise.scrambledLetters[i]).join();
    final ok = _fold(user) == _fold(widget.exercise.targetWord);
    widget.onCheck(isCorrect: ok, correctAnswer: widget.exercise.targetWord);
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final letters = widget.exercise.scrambledLetters;

    return GlassCard(
      tintColor: glass.accentViolet,
      tintOpacity: 0.14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.wandSparkles, size: 18, color: glass.accentViolet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Spell the Russian word:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 36,
                iconSize: 16,
                onPressed: () => widget.audioService.speak(
                  widget.exercise.targetWord,
                  languageCode: widget.targetLanguageCode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.exercise.englishHint,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(letters.length, (i) {
              final hasLetter = i < _pickedIndices.length;
              return GestureDetector(
                onTap: hasLetter ? () => _removeAt(i) : null,
                child: Container(
                  width: 42,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: hasLetter
                        ? glass.accentAmber.withValues(alpha: 0.28)
                        : glass.innerSpecular.withValues(alpha: 0.14),
                    border: Border.all(
                      color: hasLetter ? glass.accentAmber : glass.borderMid,
                    ),
                  ),
                  child: Text(
                    hasLetter ? letters[_pickedIndices[i]].toUpperCase() : '',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(letters.length, (i) {
              final used = _pickedIndices.contains(i);
              return Opacity(
                opacity: used ? 0.25 : 1.0,
                child: GlassButton(
                  tintColor: glass.accentSapphire,
                  tintOpacity: 0.2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  onPressed: used ? null : () => _tapPool(i),
                  child: Text(
                    letters[i].toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          GlassButton(
            expand: true,
            tintColor: glass.accentViolet,
            tintOpacity: 0.34,
            onPressed: _pickedIndices.length == letters.length && !widget.isLocked
                ? _submit
                : null,
            child: const Text(
              'Check Spelling',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms);
  }
}

/// Step 6 Finale for Units 3–7: spot the imposter word and restore the verse.
class VerseDetectiveLessonWidget extends StatefulWidget {
  const VerseDetectiveLessonWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.isLocked,
    required this.onCheck,
  });

  final VerseDetectiveExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<VerseDetectiveLessonWidget> createState() =>
      _VerseDetectiveLessonWidgetState();
}

class _VerseDetectiveLessonWidgetState
    extends State<VerseDetectiveLessonWidget> {
  bool _spotted = false;

  @override
  void didUpdateWidget(covariant VerseDetectiveLessonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _spotted = false;
    }
  }

  void _tapWord(int idx) {
    if (widget.isLocked || _spotted) return;
    if (idx == widget.exercise.imposterIndex) {
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(uiSoundServiceProvider)
            .play(UiSoundEffect.correct);
      } catch (_) {}
      setState(() => _spotted = true);
    } else {
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(uiSoundServiceProvider)
            .play(UiSoundEffect.wrong);
      } catch (_) {}
    }
  }

  void _pickRepair(String choice) {
    if (widget.isLocked) return;
    final ok = choice.toLowerCase() == widget.exercise.correctWord.toLowerCase();
    widget.audioService.speak(
      widget.exercise.versePair.targetText,
      languageCode: widget.targetLanguageCode,
    );
    widget.onCheck(
      isCorrect: ok,
      correctAnswer: widget.exercise.correctWord,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassCard(
      tintColor: glass.accentAmber,
      tintOpacity: 0.14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.searchCheck, size: 18, color: glass.accentAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _spotted
                      ? 'Pick the true Russian word:'
                      : 'Tap the swapped imposter word:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.exercise.englishVerse,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: List.generate(widget.exercise.tokens.length, (i) {
              final isTarget = _spotted && i == widget.exercise.imposterIndex;
              return GlassButton(
                tintColor: isTarget ? glass.accentCoral : glass.accentSapphire,
                tintOpacity: isTarget ? 0.36 : 0.12,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                onPressed: _spotted ? null : () => _tapWord(i),
                child: Text(
                  widget.exercise.tokens[i],
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              );
            }),
          ),
          if (_spotted) ...[
            const SizedBox(height: 16),
            for (final opt in widget.exercise.repairOptions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassButton(
                  expand: true,
                  tintColor: glass.accentEmerald,
                  tintOpacity: 0.24,
                  onPressed: widget.isLocked ? null : () => _pickRepair(opt),
                  child: Text(
                    opt,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 220.ms);
  }
}

/// Round 1 Blitz: rapidly confirm whether the proposed English matches the Russian verse.
class TrueFalseBlitzLessonWidget extends StatefulWidget {
  const TrueFalseBlitzLessonWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final TrueFalseBlitzExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<TrueFalseBlitzLessonWidget> createState() =>
      _TrueFalseBlitzLessonWidgetState();
}

class _TrueFalseBlitzLessonWidgetState
    extends State<TrueFalseBlitzLessonWidget> {
  bool? _pickedTruth;

  @override
  void didUpdateWidget(covariant TrueFalseBlitzLessonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _pickedTruth = null;
    }
  }

  void _answer(bool userSaysTrue) {
    if (widget.isLocked) return;
    setState(() => _pickedTruth = userSaysTrue);
    final isOk = userSaysTrue == widget.exercise.isTrueMatch;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(isOk ? UiSoundEffect.correct : UiSoundEffect.wrong);
    } catch (_) {}
    widget.audioService.speak(
      widget.exercise.versePair.targetText,
      languageCode: widget.targetLanguageCode,
      speed: 1.0,
    );
    widget.onCheck(
      isCorrect: isOk,
      correctAnswer:
          '${widget.exercise.versePair.targetText} — "${widget.exercise.versePair.bridgeText}"',
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);
    final targetDisplay = widget.showStressMarks
        ? helper.applyStressMarks(widget.exercise.versePair.targetText)
        : widget.exercise.versePair.targetText;
    final translit = widget.showTransliteration
        ? helper.transliterate(widget.exercise.versePair.targetText)
        : null;

    return GlassCard(
      tintColor: glass.accentAmber,
      tintOpacity: 0.14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.zap, size: 18, color: glass.accentAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Quick Check: Does this English match?',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 36,
                iconSize: 16,
                onPressed: () => widget.audioService.speak(
                  widget.exercise.versePair.targetText,
                  languageCode: widget.targetLanguageCode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GlassContainer(
            padding: const EdgeInsets.all(14),
            tintColor: glass.accentSapphire,
            tintOpacity: 0.12,
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  targetDisplay,
                  style: AppTypography.scriptureStyle(
                    fontSize: 20,
                    color: glass.textPrimary,
                    height: 1.35,
                  ),
                ),
                if (translit != null && translit.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SelectableText(
                    translit,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: glass.textTertiary,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Proposed English meaning:',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          GlassContainer(
            padding: const EdgeInsets.all(14),
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusMd),
            ),
            child: SelectableText(
              '“${widget.exercise.shownEnglishText}”',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  tintColor: glass.accentEmerald,
                  tintOpacity: _pickedTruth == true ? 0.42 : 0.24,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: widget.isLocked ? null : () => _answer(true),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.check, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'True',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton(
                  tintColor: glass.accentCoral,
                  tintOpacity: _pickedTruth == false ? 0.42 : 0.24,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: widget.isLocked ? null : () => _answer(false),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.x, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'False',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms);
  }
}

/// Round 4–5 Active Recall: study the verse briefly before it fades, then rebuild from memory.
class VanishingEchoLessonWidget extends StatefulWidget {
  const VanishingEchoLessonWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final VanishingEchoExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<VanishingEchoLessonWidget> createState() =>
      _VanishingEchoLessonWidgetState();
}

class _VanishingEchoLessonWidgetState extends State<VanishingEchoLessonWidget> {
  final List<int> _selectedIndices = [];
  bool _isPeeking = true;
  Timer? _fadeTimer;
  Timer? _peekBackTimer;

  @override
  void initState() {
    super.initState();
    _armFadeTimer(const Duration(seconds: 4));
  }

  @override
  void didUpdateWidget(covariant VanishingEchoLessonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selectedIndices.clear();
      _isPeeking = true;
      _armFadeTimer(const Duration(seconds: 4));
    }
  }

  void _armFadeTimer(Duration delay) {
    _fadeTimer?.cancel();
    _peekBackTimer?.cancel();
    _fadeTimer = Timer(delay, () {
      if (mounted) {
        setState(() => _isPeeking = false);
      }
    });
  }

  void _quickPeek() {
    if (widget.isLocked || _isPeeking) return;
    setState(() => _isPeeking = true);
    _peekBackTimer?.cancel();
    _peekBackTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _isPeeking = false);
      }
    });
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _peekBackTimer?.cancel();
    super.dispose();
  }

  void _pickChip(int idx) {
    if (widget.isLocked || _selectedIndices.contains(idx)) return;
    final raw = widget.exercise.bankChips[idx];
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.chipPick);
    } catch (_) {}
    widget.audioService.speak(
      PunctuationAwareTokenizer.cleanForLookup(raw),
      languageCode: widget.targetLanguageCode,
      speed: 1.0,
    );
    setState(() {
      _isPeeking = false;
      _selectedIndices.add(idx);
    });
  }

  void _removeAt(int trayPos) {
    if (widget.isLocked) return;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.chipReturn);
    } catch (_) {}
    setState(() => _selectedIndices.removeAt(trayPos));
  }

  void _submit() {
    if (widget.isLocked || _selectedIndices.isEmpty) return;
    final builtWords =
        _selectedIndices.map((i) => widget.exercise.bankChips[i]).toList();
    final res = FlexibleAnswerValidator.validateWordBank(
      userWords: builtWords,
      expectedWords: widget.exercise.expectedTargetWords,
      canonicalAnswer: widget.exercise.expectedTargetText,
    );
    widget.onCheck(
      isCorrect: res.isCorrect,
      correctAnswer: res.feedbackNote ?? res.canonicalAnswer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);
    final ex = widget.exercise;
    final visibleText = widget.showStressMarks
        ? helper.applyStressMarks(ex.expectedTargetText)
        : ex.expectedTargetText;

    return GlassCard(
      tintColor: glass.accentViolet,
      tintOpacity: 0.14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.eyeOff, size: 18, color: glass.accentViolet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isPeeking
                      ? 'Memorize the Russian verse...'
                      : 'Rebuild from memory:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 36,
                iconSize: 16,
                onPressed: () => widget.audioService.speak(
                  ex.expectedTargetText,
                  languageCode: widget.targetLanguageCode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 280),
            crossFadeState: _isPeeking
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: GlassContainer(
              padding: const EdgeInsets.all(14),
              tintColor: glass.accentViolet,
              tintOpacity: 0.16,
              borderRadius: const BorderRadius.all(
                Radius.circular(GlassTokens.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    visibleText,
                    style: AppTypography.scriptureStyle(
                      fontSize: 19,
                      color: glass.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      _fadeTimer?.cancel();
                      setState(() => _isPeeking = false);
                    },
                    child: const Text('I remember — build now'),
                  ),
                ],
              ),
            ),
            secondChild: GlassContainer(
              padding: const EdgeInsets.all(14),
              tintColor: glass.accentAmber,
              tintOpacity: 0.10,
              borderRadius: const BorderRadius.all(
                Radius.circular(GlassTokens.radiusMd),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      ex.versePair.bridgeText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: glass.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    onPressed: widget.isLocked ? null : _quickPeek,
                    child: const Text(
                      'Peek',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          GlassContainer(
            padding: const EdgeInsets.all(12),
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusMd),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 68),
              child: _selectedIndices.isEmpty
                  ? Center(
                      child: Text(
                        'Tap Russian words below to rebuild from memory',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: glass.textTertiary,
                            ),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(_selectedIndices.length, (pos) {
                        final idx = _selectedIndices[pos];
                        final raw = ex.bankChips[idx];
                        final label = widget.showStressMarks
                            ? helper.applyStressMarks(raw)
                            : raw;
                        return GlassButton(
                          tintColor: glass.accentViolet,
                          tintOpacity: 0.28,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          onPressed:
                              widget.isLocked ? null : () => _removeAt(pos),
                          child: Text(
                            label,
                            style: AppTypography.scriptureStyle(
                              fontSize: 15,
                              color: glass.textPrimary,
                              height: 1.25,
                            ),
                          ),
                        );
                      }),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: List.generate(ex.bankChips.length, (idx) {
              final used = _selectedIndices.contains(idx);
              final raw = ex.bankChips[idx];
              final label = widget.showStressMarks
                  ? helper.applyStressMarks(raw)
                  : raw;
              return Opacity(
                opacity: used ? 0.25 : 1.0,
                child: GlassButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  onPressed:
                      used || widget.isLocked ? null : () => _pickChip(idx),
                  child: Text(
                    label,
                    style: AppTypography.scriptureStyle(
                      fontSize: 15,
                      color: glass.textPrimary,
                      height: 1.25,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          GlassButton(
            expand: true,
            tintColor: glass.accentViolet,
            tintOpacity: 0.34,
            onPressed: _selectedIndices.isNotEmpty && !widget.isLocked
                ? _submit
                : null,
            child: const Text(
              'Check Recall',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms);
  }
}

/// 10. Odd Word Out mini-game inside Lesson flow: pick the word that doesn't belong.
class OddWordOutLessonWidget extends ConsumerStatefulWidget {
  const OddWordOutLessonWidget({
    super.key,
    required this.exercise,
    required this.audioService,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final OddWordOutExercise exercise;
  final AudioService audioService;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  ConsumerState<OddWordOutLessonWidget> createState() =>
      _OddWordOutLessonWidgetState();
}

class _OddWordOutLessonWidgetState extends ConsumerState<OddWordOutLessonWidget> {
  String? _selected;

  @override
  void didUpdateWidget(covariant OddWordOutLessonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final ex = widget.exercise;

    return GlassCard(
      tintColor: glass.accentAmber,
      tintOpacity: 0.14,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 18, color: glass.accentAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Найди лишнее слово (не из этого стиха):',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 36,
                iconSize: 16,
                onPressed: () => widget.audioService.speakAutoSpeed(
                  ex.versePair.targetText,
                  languageCode: 'rus',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ex.versePair.bridgeText,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: glass.textSecondary,
                ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final opt in ex.options)
                GlassButton(
                  tintColor: _selected == opt ? glass.accentAmber : glass.accentSapphire,
                  tintOpacity: _selected == opt ? 0.34 : 0.12,
                  onPressed: widget.isLocked
                      ? null
                      : () {
                          setState(() => _selected = opt);
                          widget.onCheck(
                            isCorrect: opt == ex.intruderWord,
                            correctAnswer: ex.intruderWord,
                          );
                        },
                  child: Text(
                    opt,
                    style: AppTypography.scriptureStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: glass.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}
