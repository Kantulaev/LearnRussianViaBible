import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/word_mini_pill.dart';
import '../../data/lesson_models.dart';

/// 1. Verse Discovery card: presents parallel verse (Bridge + Target) with
/// tappable words for instant TTS + breakdown popover.
class VerseIntroCard extends StatefulWidget {
  const VerseIntroCard({
    super.key,
    required this.exercise,
    required this.targetLanguageCode,
    required this.audioService,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.onContinue,
  });

  final VerseDiscoveryExercise exercise;
  final String targetLanguageCode;
  final AudioService audioService;
  final bool showTransliteration;
  final bool showStressMarks;
  final VoidCallback onContinue;

  @override
  State<VerseIntroCard> createState() => _VerseIntroCardState();
}

class _VerseIntroCardState extends State<VerseIntroCard> {
  String? _selectedWord;
  final WordMiniPillController _miniPill = WordMiniPillController();

  @override
  void dispose() {
    _miniPill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.targetLanguageCode);
    final pair = widget.exercise.versePair;

    final displayTarget = widget.showStressMarks
        ? helper.applyStressMarks(pair.targetText)
        : pair.targetText;
    final tokens = helper.tokenizePreservingLayout(displayTarget);
    final translit = helper.transliterate(pair.targetText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.exerciseDiscoveryTitle,
          style: AppTypography.uiHeading(color: glass.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.exerciseDiscoveryHint,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: glass.textSecondary),
        ),
        const SizedBox(height: 16),

        // Target verse card with tappable words
        GlassCard(
          elevated: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(GlassTokens.radiusPill),
                      color: glass.accentSapphire.withValues(alpha: 0.22),
                    ),
                    child: Text(
                      '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                    ),
                  ),
                  const Spacer(),
                  GlassIconButton(
                    icon: LucideIcons.volume2,
                    size: 38,
                    iconSize: 18,
                    tooltip: l10n.listenNormal,
                    tintColor: glass.accentSapphire,
                    onPressed: () => widget.audioService.speak(
                      pair.targetText,
                      languageCode: widget.targetLanguageCode,
                      speed: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    icon: LucideIcons.turtle,
                    size: 38,
                    iconSize: 18,
                    tooltip: l10n.listenSlow,
                    tintColor: glass.accentAmber,
                    onPressed: () => widget.audioService.speak(
                      pair.targetText,
                      languageCode: widget.targetLanguageCode,
                      speed: 0.65,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 4,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: tokens.map((token) {
                  if (!token.isWord) {
                    final trimmed = token.raw.trim();
                    if (trimmed.isEmpty) return const SizedBox.shrink();
                    return Text(
                      trimmed,
                      style: AppTypography.scriptureStyle(
                        fontSize: 22,
                        color: glass.textSecondary,
                      ),
                    );
                  }

                  final isSelected = _selectedWord == token.cleanWord;
                  return Builder(
                    builder: (wordContext) => MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedWord = token.cleanWord);
                          _miniPill.show(
                            anchorContext: wordContext,
                            word: token.cleanWord,
                            languageCode: widget.targetLanguageCode,
                            audioService: widget.audioService,
                            parallelVerseText: pair.bridgeText,
                            targetVerseText: pair.targetText,
                          );
                        },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: isSelected
                              ? glass.accentSapphire.withValues(alpha: 0.30)
                              : glass.innerSpecular.withValues(alpha: 0.10),
                          border: Border.all(
                            color: isSelected
                                ? glass.accentSapphire
                                : glass.borderFade,
                          ),
                        ),
                          child: Text(
                            token.raw,
                            style: AppTypography.scriptureStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w600,
                              color: glass.textPrimary,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (widget.showTransliteration &&
                  translit != pair.targetText) ...[
                const SizedBox(height: 14),
                Text(
                  translit,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: glass.accentSapphire,
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                      ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Parallel bridge translation card
        GlassCard(
          tintColor: glass.accentAmber,
          tintOpacity: 0.08,
          child: Text(
            pair.bridgeText,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: glass.textSecondary,
                  height: 1.5,
                ),
          ),
        ),
        const SizedBox(height: 22),
        GlassButton(
          expand: true,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.32,
          onPressed: widget.onContinue,
          child: Text(l10n.continueButton),
        ),
      ],
    );
  }
}
