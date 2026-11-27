import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/language/word_analysis_result.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../biblical_bridge/data/biblical_term_models.dart';
import '../../../biblical_bridge/data/biblical_terms_matcher.dart';
import '../../../concordance/presentation/concordance_sheet.dart';
import '../../../root_explorer/data/root_explorer_service.dart';
import '../../../root_explorer/data/root_models.dart';
import '../../../root_explorer/presentation/root_explorer_sheet.dart';

/// Shared interactive Word Breakdown Glass Bottom Sheet used by both
/// Verse Discovery and Parallel Bible Reader.
Future<void> showWordBreakdownSheet(
  BuildContext context, {
  required String word,
  required String languageCode,
  required AudioService audioService,
  String? verseContextBridge,
  String? verseId,
  WordGrammarInsight? grammarInsight,
  void Function(String bookId, int chapterNumber)? onJumpToChapter,
}) {
  // Immediately speak tapped word at normal clarity
  audioService.speak(word, languageCode: languageCode, speed: 1.0);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _WordBreakdownSheetContent(
      word: word,
      languageCode: languageCode,
      audioService: audioService,
      verseContextBridge: verseContextBridge,
      verseId: verseId,
      grammarInsight: grammarInsight,
      onJumpToChapter: onJumpToChapter,
    ),
  );
}

class _WordBreakdownSheetContent extends StatefulWidget {
  const _WordBreakdownSheetContent({
    required this.word,
    required this.languageCode,
    required this.audioService,
    this.verseContextBridge,
    this.verseId,
    this.grammarInsight,
    this.onJumpToChapter,
  });

  final String word;
  final String languageCode;
  final AudioService audioService;
  final String? verseContextBridge;
  final String? verseId;
  final WordGrammarInsight? grammarInsight;
  final void Function(String bookId, int chapterNumber)? onJumpToChapter;

  @override
  State<_WordBreakdownSheetContent> createState() =>
      _WordBreakdownSheetContentState();
}

class _WordBreakdownSheetContentState
    extends State<_WordBreakdownSheetContent> {
  BiblicalTermEntry? _biblicalTerm;
  RussianRootEntry? _rootEntry;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    try {
      final matcher = await BiblicalTermsMatcher.load();
      final roots = await RootExplorerService.load();
      if (!mounted) return;
      setState(() {
        _biblicalTerm = matcher.matchWord(widget.word);
        _rootEntry = roots.matchWord(widget.word);
      });
    } catch (_) {
      // Gracefully ignore asset loading errors in isolated widget tests.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final helper = ScriptHelperRegistry.forLanguage(widget.languageCode);
    final stressed = helper.applyStressMarks(widget.word);
    final translit = helper.transliterate(widget.word);
    final gloss = helper.quickGloss(widget.word);
    final isRussian = widget.languageCode.toLowerCase().startsWith('ru');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: GlassContainer(
        elevated: true,
        blurSigma: GlassTokens.blurElevated,
        tintColor: _biblicalTerm != null
            ? glass.accentAmber
            : glass.accentSapphire,
        tintOpacity: 0.16,
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.wordBreakdownTitle,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: glass.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stressed,
                          style: AppTypography.scriptureStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: glass.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: LucideIcons.volume2,
                    tooltip: l10n.listenNormal,
                    tintColor: glass.accentSapphire,
                    onPressed: () => widget.audioService.speak(
                      widget.word,
                      languageCode: widget.languageCode,
                      speed: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    icon: LucideIcons.turtle,
                    tooltip: l10n.listenSlow,
                    tintColor: glass.accentAmber,
                    onPressed: () => widget.audioService.speak(
                      widget.word,
                      languageCode: widget.languageCode,
                      speed: 0.65,
                    ),
                  ),
                ],
              ),
              if (translit != widget.word && translit.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.innerSpecular.withValues(alpha: 0.12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${l10n.transliterationLabel}: ',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: glass.textSecondary,
                            ),
                      ),
                      Text(
                        translit,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: glass.accentSapphire,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              if (gloss != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.accentEmerald.withValues(alpha: 0.16),
                  ),
                  child: Text(
                    gloss,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: glass.textPrimary,
                        ),
                  ),
                ),
              ],
              // Grammar X-Ray Insight
              if (widget.grammarInsight != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.accentViolet.withValues(alpha: 0.14),
                    border: Border.all(
                      color: glass.accentViolet.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: glass.accentViolet.withValues(alpha: 0.3),
                            ),
                            child: Text(
                              widget.grammarInsight!.shortCode,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: glass.textPrimary,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.grammarInsight!.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: glass.textPrimary,
                                  ),
                            ),
                          ),
                          if (widget.grammarInsight!.lemma != null)
                            Text(
                              'stem: ${widget.grammarInsight!.lemma}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: glass.textSecondary),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.grammarInsight!.explanation,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: glass.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              // Gold-Tinted Biblical Bridge Card
              if (_biblicalTerm != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.accentAmber.withValues(alpha: 0.18),
                    border: Border.all(
                      color: glass.accentAmber.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.sparkles,
                            size: 16,
                            color: glass.accentAmber,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${_biblicalTerm!.russianStressed} ↔ ${_biblicalTerm!.englishEquivalent}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: glass.textPrimary,
                                  ),
                            ),
                          ),
                          Text(
                            _biblicalTerm!.category.name.toUpperCase(),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: glass.accentAmber,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _biblicalTerm!.shortNote,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: glass.textSecondary,
                              height: 1.35,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.verseContextBridge != null &&
                  widget.verseContextBridge!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  widget.verseContextBridge!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: glass.textSecondary,
                        height: 1.45,
                      ),
                ),
              ],
              if (isRussian) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GlassButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      tintColor: glass.accentSapphire,
                      tintOpacity: 0.2,
                      onPressed: () {
                        Navigator.of(context).pop();
                        showConcordanceSheet(
                          context,
                          word: widget.word,
                          excludeVerseId: widget.verseId,
                          onJumpToChapter: widget.onJumpToChapter,
                        );
                      },
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.search, size: 15),
                          SizedBox(width: 6),
                          Text('See in other verses'),
                        ],
                      ),
                    ),
                    if (_rootEntry != null)
                      GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        tintColor: glass.accentViolet,
                        tintOpacity: 0.22,
                        onPressed: () {
                          final root = _rootEntry!;
                          Navigator.of(context).pop();
                          showRootExplorerSheet(
                            context,
                            root: root,
                            audioService: widget.audioService,
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.gitBranch, size: 15),
                            const SizedBox(width: 6),
                            Text('Root ${_rootEntry!.rootDisplay}'),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              GlassButton(
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.closeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
