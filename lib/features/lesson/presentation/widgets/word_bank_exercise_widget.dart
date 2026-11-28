import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/language/russian_tokenizer.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';
import '../../domain/flexible_answer_validator.dart';

/// 2. Word Bank Builder: shows bridge verse above and scrambled target glass
/// word chips below (+ distractors). Tapping chips animates them into the answer
/// tray and speaks each word.
class WordBankExerciseWidget extends StatefulWidget {
  const WordBankExerciseWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final WordBankExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<WordBankExerciseWidget> createState() => _WordBankExerciseWidgetState();
}

class _WordBankExerciseWidgetState extends State<WordBankExerciseWidget> {
  final List<int> _selectedBankIndices = [];

  @override
  void didUpdateWidget(covariant WordBankExerciseWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selectedBankIndices.clear();
    }
  }

  void _selectChip(int bankIndex) {
    if (widget.isLocked || _selectedBankIndices.contains(bankIndex)) return;
    final word = widget.exercise.bankChips[bankIndex];
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.chipPick);
    } catch (_) {}
    widget.audioService.speak(
      PunctuationAwareTokenizer.cleanForLookup(word),
      languageCode: widget.targetLanguageCode,
      speed: 1.0,
    );
    setState(() => _selectedBankIndices.add(bankIndex));
  }

  void _removeSelectedAt(int trayPos) {
    if (widget.isLocked) return;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.chipReturn);
    } catch (_) {}
    setState(() => _selectedBankIndices.removeAt(trayPos));
  }

  void _submit() {
    if (_selectedBankIndices.isEmpty || widget.isLocked) return;
    final builtWords = _selectedBankIndices
        .map((idx) => widget.exercise.bankChips[idx])
        .toList();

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
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.exerciseWordBankTitle,
          style: AppTypography.uiHeading(color: glass.textPrimary),
        ),
        const SizedBox(height: 14),

        // Bridge language prompt card
        GlassCard(
          tintColor: glass.accentViolet,
          tintOpacity: 0.12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.languages, color: glass.accentViolet, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.exercise.bridgePrompt,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: glass.textPrimary,
                        height: 1.45,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Answer Tray
        GlassContainer(
          padding: const EdgeInsets.all(14),
          borderRadius: const BorderRadius.all(
            Radius.circular(GlassTokens.radiusMd),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: _selectedBankIndices.isEmpty
                ? Center(
                    child: Text(
                      'Tap words below to assemble...',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: glass.textTertiary),
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(_selectedBankIndices.length, (pos) {
                      final bankIdx = _selectedBankIndices[pos];
                      final rawWord = widget.exercise.bankChips[bankIdx];
                      final word = widget.showStressMarks
                          ? helper.applyStressMarks(rawWord)
                          : rawWord;
                      return _WordChip(
                        word: word,
                        translit: widget.showTransliteration
                            ? helper.transliterate(rawWord)
                            : null,
                        selected: true,
                        onTap: () => _removeSelectedAt(pos),
                      ).animate().scale(
                            begin: const Offset(0.88, 0.88),
                            end: const Offset(1.0, 1.0),
                            duration: 180.ms,
                            curve: Curves.easeOutBack,
                          );
                    }),
                  ),
          ),
        ),
        const SizedBox(height: 18),

        // Scrambled Word Bank
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: List.generate(widget.exercise.bankChips.length, (idx) {
            final isUsed = _selectedBankIndices.contains(idx);
            final rawWord = widget.exercise.bankChips[idx];
            final word = widget.showStressMarks
                ? helper.applyStressMarks(rawWord)
                : rawWord;

            return Opacity(
              opacity: isUsed ? 0.25 : 1.0,
              child: _WordChip(
                word: word,
                translit: widget.showTransliteration
                    ? helper.transliterate(rawWord)
                    : null,
                selected: false,
                onTap: isUsed ? null : () => _selectChip(idx),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),

        GlassButton(
          expand: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.34,
          onPressed:
              (_selectedBankIndices.isNotEmpty && !widget.isLocked) ? _submit : null,
          child: Text(l10n.checkButton),
        ),
      ],
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({
    required this.word,
    this.translit,
    required this.selected,
    required this.onTap,
  });

  final String word;
  final String? translit;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final showTranslit = translit != null && translit != word && translit!.isNotEmpty;

    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: GlassContainer(
          useBackdropFilter: false,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          borderRadius: const BorderRadius.all(
            Radius.circular(GlassTokens.radiusSm),
          ),
          blurSigma: GlassTokens.blurSubtle,
          tintColor: selected ? glass.accentSapphire : null,
          tintOpacity: selected ? 0.24 : 0.0,
          showShadow: onTap != null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word,
                style: AppTypography.scriptureStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: glass.textPrimary,
                  height: 1.25,
                ),
              ),
              if (showTranslit)
                Text(
                  translit!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: glass.textSecondary,
                        fontSize: 10,
                      ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
