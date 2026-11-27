import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';

/// 3. Fill in the Blank (Cloze): masks a key target-language word alongside
/// the bridge translation and asks the learner to select from 4 chapter words.
class ClozeExerciseWidget extends StatefulWidget {
  const ClozeExerciseWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final ClozeExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<ClozeExerciseWidget> createState() => _ClozeExerciseWidgetState();
}

class _ClozeExerciseWidgetState extends State<ClozeExerciseWidget> {
  String? _selectedChoice;

  @override
  void didUpdateWidget(covariant ClozeExerciseWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selectedChoice = null;
    }
  }

  void _pick(String choice) {
    if (widget.isLocked) return;
    widget.audioService.speak(
      choice,
      languageCode: widget.targetLanguageCode,
      speed: 1.0,
    );
    setState(() => _selectedChoice = choice);
  }

  void _submit() {
    if (_selectedChoice == null || widget.isLocked) return;
    final cleanPick = _selectedChoice!.replaceAll('\u0301', '').toLowerCase();
    final cleanExpected =
        widget.exercise.missingWord.replaceAll('\u0301', '').toLowerCase();
    widget.onCheck(
      isCorrect: cleanPick == cleanExpected,
      correctAnswer: widget.exercise.missingWord,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);

    final filledText = _selectedChoice != null
        ? widget.exercise.maskedTargetText.replaceFirst(
            '_____',
            '[${widget.showStressMarks ? helper.applyStressMarks(_selectedChoice!) : _selectedChoice!}]',
          )
        : widget.exercise.maskedTargetText;

    final displayTarget = widget.showStressMarks
        ? helper.applyStressMarks(filledText)
        : filledText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.exerciseClozeTitle,
          style: AppTypography.uiHeading(color: glass.textPrimary),
        ),
        const SizedBox(height: 14),

        // Bridge meaning card
        GlassCard(
          tintColor: glass.accentAmber,
          tintOpacity: 0.10,
          child: Text(
            widget.exercise.versePair.bridgeText,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: glass.textSecondary,
                  height: 1.45,
                ),
          ),
        ),
        const SizedBox(height: 14),

        // Masked Target sentence card
        GlassCard(
          elevated: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.12,
          child: Text(
            displayTarget,
            style: AppTypography.scriptureStyle(
              fontSize: 21,
              color: glass.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 4 choices grid
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: widget.exercise.choices.map((choice) {
                final isSelected = _selectedChoice == choice;
                final displayWord = widget.showStressMarks
                    ? helper.applyStressMarks(choice)
                    : choice;
                final translit = helper.transliterate(choice);

                return SizedBox(
                  width: tileWidth,
                  child: GlassButton(
                    tintColor: isSelected ? glass.accentSapphire : null,
                    tintOpacity: isSelected ? 0.34 : 0.0,
                    onPressed: widget.isLocked ? null : () => _pick(choice),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          displayWord,
                          textAlign: TextAlign.center,
                          style: AppTypography.scriptureStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: glass.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        if (widget.showTransliteration &&
                            translit != choice &&
                            translit.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            translit,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: glass.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 22),

        GlassButton(
          expand: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.34,
          onPressed: (_selectedChoice != null && !widget.isLocked) ? _submit : null,
          child: Text(l10n.checkButton),
        ),
      ],
    );
  }
}
