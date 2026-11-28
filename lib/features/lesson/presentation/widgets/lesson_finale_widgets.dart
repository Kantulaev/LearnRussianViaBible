import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';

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
