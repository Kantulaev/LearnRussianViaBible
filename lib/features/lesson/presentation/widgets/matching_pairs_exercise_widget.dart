import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../data/lesson_models.dart';

/// 4. Matching Pairs: two columns of glass cards matching key words or short
/// phrases between bridge and target translations. Matched pairs shimmer in
/// emerald glass and fade out.
class MatchingPairsExerciseWidget extends StatefulWidget {
  const MatchingPairsExerciseWidget({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.isLocked,
    required this.onComplete,
  });

  final MatchingPairsExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool isLocked;
  final void Function({required bool isCorrect, required String correctAnswer})
      onComplete;

  @override
  State<MatchingPairsExerciseWidget> createState() =>
      _MatchingPairsExerciseWidgetState();
}

class _MatchingPairsExerciseWidgetState
    extends State<MatchingPairsExerciseWidget> {
  String? _selectedBridgeId;
  String? _selectedTargetId;
  final Set<String> _matchedIds = {};
  final Set<String> _justMatchedIds = {};
  bool _showErrorFlash = false;
  bool _hadMismatch = false;

  @override
  void didUpdateWidget(covariant MatchingPairsExerciseWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _selectedBridgeId = null;
      _selectedTargetId = null;
      _matchedIds.clear();
      _justMatchedIds.clear();
      _showErrorFlash = false;
      _hadMismatch = false;
    }
  }

  void _selectBridge(String id) {
    if (widget.isLocked || _matchedIds.contains(id)) return;
    setState(() {
      _selectedBridgeId = id;
      _showErrorFlash = false;
    });
    _evaluateIfPairSelected();
  }

  void _selectTarget(MatchPairItem item) {
    if (widget.isLocked || _matchedIds.contains(item.id)) return;
    widget.audioService.speak(
      item.targetText,
      languageCode: widget.targetLanguageCode,
      speed: 1.0,
    );
    setState(() {
      _selectedTargetId = item.id;
      _showErrorFlash = false;
    });
    _evaluateIfPairSelected();
  }

  void _evaluateIfPairSelected() {
    final bId = _selectedBridgeId;
    final tId = _selectedTargetId;
    if (bId == null || tId == null) return;

    if (bId == tId) {
      setState(() {
        _justMatchedIds.add(bId);
        _selectedBridgeId = null;
        _selectedTargetId = null;
      });

      Future.delayed(const Duration(milliseconds: 340), () {
        if (!mounted) return;
        setState(() {
          _matchedIds.add(bId);
          _justMatchedIds.remove(bId);
        });

        if (_matchedIds.length >= widget.exercise.pairs.length) {
          final summary = widget.exercise.pairs
              .map((p) => '${p.bridgeText} = ${p.targetText}')
              .join(' · ');
          widget.onComplete(
            isCorrect: !_hadMismatch,
            correctAnswer: summary,
          );
        }
      });
    } else {
      setState(() {
        _hadMismatch = true;
        _showErrorFlash = true;
      });
      Future.delayed(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        setState(() {
          _selectedBridgeId = null;
          _selectedTargetId = null;
          _showErrorFlash = false;
        });
      });
    }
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
          l10n.exerciseMatchTitle,
          style: AppTypography.uiHeading(color: glass.textPrimary),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bridge column
            Expanded(
              child: Column(
                children: widget.exercise.pairs.map((item) {
                  final matched = _matchedIds.contains(item.id);
                  final justMatched = _justMatchedIds.contains(item.id);
                  final selected = _selectedBridgeId == item.id;
                  final isError = selected && _showErrorFlash;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MatchCard(
                      text: item.bridgeText,
                      isMatched: matched,
                      isShimmering: justMatched,
                      isSelected: selected,
                      isError: isError,
                      isTargetScript: false,
                      onTap: () => _selectBridge(item.id),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            // Target column
            Expanded(
              child: Column(
                children: widget.exercise.shuffledTargets.map((item) {
                  final matched = _matchedIds.contains(item.id);
                  final justMatched = _justMatchedIds.contains(item.id);
                  final selected = _selectedTargetId == item.id;
                  final isError = selected && _showErrorFlash;
                  final displayWord = widget.showStressMarks
                      ? helper.applyStressMarks(item.targetText)
                      : item.targetText;
                  final translit = widget.showTransliteration
                      ? helper.transliterate(item.targetText)
                      : null;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MatchCard(
                      text: displayWord,
                      subtitle: (translit != null &&
                              translit != item.targetText &&
                              translit.isNotEmpty)
                          ? translit
                          : null,
                      isMatched: matched,
                      isShimmering: justMatched,
                      isSelected: selected,
                      isError: isError,
                      isTargetScript: true,
                      onTap: () => _selectTarget(item),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.text,
    this.subtitle,
    required this.isMatched,
    required this.isShimmering,
    required this.isSelected,
    required this.isError,
    required this.isTargetScript,
    required this.onTap,
  });

  final String text;
  final String? subtitle;
  final bool isMatched;
  final bool isShimmering;
  final bool isSelected;
  final bool isError;
  final bool isTargetScript;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    final tint = isShimmering
        ? glass.accentEmerald
        : (isError
            ? glass.accentCoral
            : (isSelected ? glass.accentSapphire : null));

    Widget card = AnimatedOpacity(
      duration: const Duration(milliseconds: 280),
      opacity: isMatched ? 0.14 : 1.0,
      child: GlassButton(
        expand: true,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        tintColor: tint,
        tintOpacity: tint != null ? 0.34 : 0.0,
        onPressed: isMatched || isShimmering ? null : onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: isTargetScript
                  ? AppTypography.scriptureStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: glass.textPrimary,
                      height: 1.3,
                    )
                  : Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: glass.textPrimary,
                      ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: glass.textSecondary,
                      fontSize: 10,
                    ),
              ),
            ],
          ],
        ),
      ),
    );

    if (isShimmering) {
      card = card.animate().shimmer(duration: 320.ms, color: glass.accentEmerald);
    } else if (isError) {
      card = card.animate().shakeX(hz: 5, amount: 5, duration: 280.ms);
    }

    return card;
  }
}
