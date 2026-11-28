import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';
import '../../domain/flexible_answer_validator.dart';

/// 5. Listening Practice: plays target-language verse/clause via TTS at normal
/// (`1.0x`) and slow ("turtle", `0.65x`) speeds, then lets user assemble chips or
/// pick the matching translation.
class ListeningExerciseWidget extends StatefulWidget {
  const ListeningExerciseWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onCheck,
  });

  final ListeningExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onCheck;

  @override
  State<ListeningExerciseWidget> createState() =>
      _ListeningExerciseWidgetState();
}

class _ListeningExerciseWidgetState extends State<ListeningExerciseWidget> {
  final List<int> _selectedChipIndices = [];
  String? _selectedBridgeOption;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _play(1.0));
  }

  @override
  void didUpdateWidget(covariant ListeningExerciseWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selectedChipIndices.clear();
      _selectedBridgeOption = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _play(1.0));
    }
  }

  void _play(double speed) {
    widget.audioService.speak(
      widget.exercise.audioText,
      languageCode: widget.targetLanguageCode,
      speed: speed,
    );
  }

  void _submit() {
    if (widget.isLocked) return;
    if (widget.exercise.useChipAssembly) {
      if (_selectedChipIndices.isEmpty) return;
      final builtWords = _selectedChipIndices
          .map((i) => widget.exercise.wordBankChips[i])
          .toList();
      final res = FlexibleAnswerValidator.validateWordBank(
        userWords: builtWords,
        expectedWords: widget.exercise.expectedTargetWords,
        canonicalAnswer: widget.exercise.audioText,
      );
      widget.onCheck(
        isCorrect: res.isCorrect,
        correctAnswer: res.feedbackNote ?? res.canonicalAnswer,
      );
    } else {
      if (_selectedBridgeOption == null) return;
      widget.onCheck(
        isCorrect: _selectedBridgeOption == widget.exercise.expectedBridgeText,
        correctAnswer: widget.exercise.expectedBridgeText,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);
    final ex = widget.exercise;

    final canCheck = !widget.isLocked &&
        (ex.useChipAssembly
            ? _selectedChipIndices.isNotEmpty
            : _selectedBridgeOption != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ex.hideEnglishUntilAnswered
              ? 'Round 5 Audio-Only Mastery Check'
              : (ex.useChipAssembly
                  ? l10n.exerciseListenTitle
                  : l10n.exerciseListenSelectTitle),
          style: AppTypography.uiHeading(color: glass.textPrimary),
        ),
        if (ex.hideEnglishUntilAnswered && !widget.isLocked) ...[
          const SizedBox(height: 6),
          Text(
            'Listen to the Russian verse and assemble what you hear — English reveals after checking.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
        const SizedBox(height: 16),

        // Audio controls card
        GlassCard(
          elevated: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GlassButton(
                tintColor: glass.accentSapphire,
                tintOpacity: 0.34,
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                borderRadius: const BorderRadius.all(
                  Radius.circular(GlassTokens.radiusPill),
                ),
                onPressed: () => _play(1.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.volume2, size: 22),
                    const SizedBox(width: 8),
                    Text(l10n.listenNormal),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GlassButton(
                tintColor: glass.accentAmber,
                tintOpacity: 0.28,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                borderRadius: const BorderRadius.all(
                  Radius.circular(GlassTokens.radiusPill),
                ),
                onPressed: () => _play(0.65),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.turtle, size: 20),
                    const SizedBox(width: 8),
                    Text(l10n.listenSlow),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (ex.hideEnglishUntilAnswered && widget.isLocked) ...[
          GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            tintColor: glass.accentEmerald,
            tintOpacity: 0.16,
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusMd),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.sparkles,
                  size: 16,
                  color: glass.accentEmerald,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ex.expectedBridgeText,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: glass.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        if (ex.useChipAssembly) ...[
          GlassContainer(
            padding: const EdgeInsets.all(14),
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusMd),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: _selectedChipIndices.isEmpty
                  ? Center(
                      child: Text(
                        l10n.exerciseListenTitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: glass.textTertiary),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          List.generate(_selectedChipIndices.length, (pos) {
                        final idx = _selectedChipIndices[pos];
                        final raw = ex.wordBankChips[idx];
                        final label = widget.showStressMarks
                            ? helper.applyStressMarks(raw)
                            : raw;
                        return GlassButton(
                          tintColor: glass.accentSapphire,
                          tintOpacity: 0.28,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          onPressed: widget.isLocked
                              ? null
                              : () => setState(
                                  () => _selectedChipIndices.removeAt(pos),
                                ),
                          child: Text(
                            label,
                            style: AppTypography.scriptureStyle(
                              fontSize: 16,
                              color: glass.textPrimary,
                              height: 1.25,
                            ),
                          ),
                        );
                      }),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: List.generate(ex.wordBankChips.length, (idx) {
              final used = _selectedChipIndices.contains(idx);
              final raw = ex.wordBankChips[idx];
              final label = widget.showStressMarks
                  ? helper.applyStressMarks(raw)
                  : raw;
              return Opacity(
                opacity: used ? 0.25 : 1.0,
                child: GlassButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  onPressed: used || widget.isLocked
                      ? null
                      : () {
                          widget.audioService.speak(
                            raw,
                            languageCode: widget.targetLanguageCode,
                          );
                          setState(() => _selectedChipIndices.add(idx));
                        },
                  child: Text(
                    label,
                    style: AppTypography.scriptureStyle(
                      fontSize: 16,
                      color: glass.textPrimary,
                      height: 1.25,
                    ),
                  ),
                ),
              );
            }),
          ),
        ] else ...[
          for (final opt in ex.bridgeOptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassButton(
                expand: true,
                tintColor:
                    _selectedBridgeOption == opt ? glass.accentSapphire : null,
                tintOpacity: _selectedBridgeOption == opt ? 0.34 : 0.0,
                onPressed: widget.isLocked
                    ? null
                    : () => setState(() => _selectedBridgeOption = opt),
                child: Text(
                  opt,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 22),

        GlassButton(
          expand: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.34,
          onPressed: canCheck ? _submit : null,
          child: Text(l10n.checkButton),
        ),
      ],
    );
  }
}
