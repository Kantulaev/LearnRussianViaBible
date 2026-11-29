import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/language/russian_stress_service.dart';
import '../../../core/language/russian_tokenizer.dart';
import '../../../core/language/script_helper.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/storage/preferences_service.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/stressed_russian_text.dart';
import '../../../core/widgets/word_mini_pill.dart';
import '../../audio_loop/providers/audio_loop_controller.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../biblical_bridge/data/biblical_terms_matcher.dart';
import '../../biblical_bridge/presentation/biblical_glossary_screen.dart';
import '../../grammar_xray/data/grammar_analyzer_service.dart';
import '../../grammar_xray/data/grammar_models.dart';
import '../../grammar_xray/presentation/xray_legend_bar.dart';
import '../../lesson/data/lesson_models.dart';
import '../../memorizer/providers/memorizer_provider.dart';
import '../../pronunciation/presentation/pronunciation_coach_sheet.dart';
import '../../share_cards/presentation/share_card_studio_sheet.dart';
import '../../study_tracks/data/chapter_difficulty_scorer.dart';
import '../providers/bible_reader_provider.dart';

/// Parallel Bible Reader supporting side-by-side and stacked verse browsing,
/// on-demand chapter streaming + caching, tappable word TTS & transliteration,
/// and instant one-tap lesson generation from the active chapter.
class BibleReaderScreen extends ConsumerWidget {
  const BibleReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final selection = ref.watch(bibleReaderSelectionProvider);
    final selNotifier = ref.read(bibleReaderSelectionProvider.notifier);
    final settings = ref.watch(appSettingsProvider);
    final booksAsync = ref.watch(readerBooksProvider);
    final chapterAsync = ref.watch(parallelReaderChapterProvider);
    final translations =
        ref.watch(availableTranslationsProvider).asData?.value ?? const [];
    final audio = ref.watch(audioServiceProvider);

    final books = booksAsync.asData?.value ?? const <BibleBook>[];
    BibleBook? activeBook;
    for (final b in books) {
      if (b.id == selection.bookId) {
        activeBook = b;
        break;
      }
    }
    final maxChapters = activeBook?.numberOfChapters ?? 50;

    var targetLangCode = settings.targetTranslationId.split('_').first;
    for (final t in translations) {
      if (t.id == settings.targetTranslationId) {
        targetLangCode = t.language;
        break;
      }
    }
    final helper = ScriptHelperRegistry.forLanguage(targetLangCode);

    return CustomScrollView(
      slivers: [
        // Reader Control Header
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          sliver: SliverToBoxAdapter(
            child: GlassContainer(
              elevated: true,
              blurSigma: GlassTokens.blurElevated,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.bookOpen,
                          color: glass.accentSapphire, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.readerTitle,
                          style:
                              AppTypography.uiHeading(color: glass.textPrimary),
                        ),
                      ),
                      if (chapterAsync.asData?.value case final ch?) ...[
                        _CefrPill(
                          level: ChapterDifficultyScorer.scoreChapter(
                            ch.verses.map((v) => v.targetText).toList(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _SourcePill(
                          source: ch.targetSource,
                          l10n: l10n,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Book & Chapter selectors
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          tintColor: glass.accentSapphire,
                          tintOpacity: 0.16,
                          onPressed: books.isEmpty
                              ? null
                              : () => _showBookPicker(
                                    context,
                                    books: books,
                                    currentBookId: selection.bookId,
                                    onSelect: selNotifier.selectBook,
                                  ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  activeBook?.name ?? selection.bookId,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(LucideIcons.chevronDown, size: 16),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: LucideIcons.chevronLeft,
                        size: 40,
                        iconSize: 18,
                        onPressed: selection.chapterNumber > 1
                            ? () => selNotifier
                                .selectChapter(selection.chapterNumber - 1)
                            : null,
                      ),
                      const SizedBox(width: 6),
                      GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        tintColor: glass.accentViolet,
                        tintOpacity: 0.16,
                        onPressed: () => _showChapterPicker(
                          context,
                          totalChapters: maxChapters,
                          currentChapter: selection.chapterNumber,
                          onSelect: selNotifier.selectChapter,
                        ),
                        child: Text(l10n.chapterNumber(selection.chapterNumber)),
                      ),
                      const SizedBox(width: 6),
                      GlassIconButton(
                        icon: LucideIcons.chevronRight,
                        size: 40,
                        iconSize: 18,
                        onPressed: selection.chapterNumber < maxChapters
                            ? () => selNotifier
                                .selectChapter(selection.chapterNumber + 1)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // View & Learner Toggles
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: glass.accentSapphire,
                          tintOpacity: 0.16,
                          onPressed: selNotifier.toggleLayoutMode,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.layers, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                selection.sideBySide
                                    ? l10n.sideBySideMode
                                    : l10n.stackedMode,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const StressMarkTogglePill(showLabel: true),
                        const SizedBox(width: 8),
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: glass.accentSapphire,
                          tintOpacity: 0.16,
                          onPressed: () => _showReaderFontSheet(context, ref),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(LucideIcons.type, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                'Шрифт / Aa',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: selection.xrayEnabled
                              ? glass.accentAmber
                              : null,
                          tintOpacity: selection.xrayEnabled ? 0.28 : 0.0,
                          onPressed: selNotifier.toggleXRay,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(LucideIcons.eye, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                'X-Ray',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: glass.accentAmber,
                          tintOpacity: 0.14,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => BiblicalGlossaryScreen(
                                  audioService: audio,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(LucideIcons.bookMarked, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                'Glossary',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selection.xrayEnabled) ...[
                    const SizedBox(height: 10),
                    XRayLegendBar(
                      selectedCase: selection.selectedXRayCase,
                      onSelectCase: selNotifier.selectXRayCase,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Instant Lesson Generator + Commute Mode CTA
        if (chapterAsync.asData?.value case final ch?)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      expand: true,
                      tintColor: glass.accentEmerald,
                      tintOpacity: 0.30,
                      onPressed: ch.verses.isEmpty
                          ? null
                          : () {
                              context.push(
                                '/lesson',
                                extra: LessonLaunchArgs(
                                  title:
                                      '${ch.targetBookName} ${ch.chapterNumber}',
                                  bookId: ch.bookId,
                                  chapterNumber: ch.chapterNumber,
                                  baseXp: 30,
                                  preloadedChapter: ch,
                                ),
                              );
                            },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.sparkles, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              l10n.playLessonFromChapter,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    icon: LucideIcons.headphones,
                    size: 46,
                    iconSize: 20,
                    tooltip: 'Listen in Commute Mode',
                    tintColor: glass.accentViolet,
                    onPressed: ch.verses.isEmpty
                        ? null
                        : () {
                            ref.read(audioLoopProvider.notifier).loadVerses(
                                  verses: ch.verses,
                                  title:
                                      '${ch.targetBookName} ${ch.chapterNumber}',
                                );
                            context.push('/commute');
                          },
                  ),
                ],
              ),
            ),
          ),

        // Body: Loading / Error / Parallel Verses
        chapterAsync.when(
          loading: () => SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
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
              ),
            ),
          ),
          error: (err, _) => SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassCard(
                  tintColor: glass.accentCoral,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.wifiOff,
                          color: glass.accentCoral, size: 32),
                      const SizedBox(height: 12),
                      Text(
                        l10n.offlineLoadError,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GlassButton(
                            tintColor: glass.accentSapphire,
                            onPressed: () =>
                                ref.invalidate(parallelReaderChapterProvider),
                            child: Text(l10n.retryButton),
                          ),
                          const SizedBox(width: 10),
                          GlassButton(
                            onPressed: () => context.go('/settings'),
                            child: Text(l10n.tabSettings),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          data: (chapter) => SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              mobileNavScrollBottomPadding(context),
            ),
            sliver: SliverList.separated(
              itemCount: chapter.verses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pair = chapter.verses[index];
                return RepaintBoundary(
                  child: _ParallelVerseCard(
                    pair: pair,
                    targetLanguageCode: targetLangCode,
                    helper: helper,
                    audioService: audio,
                    sideBySide: selection.sideBySide,
                    showTransliteration: selection.showTransliteration,
                    showStressMarks: selection.showStressMarks,
                    xrayEnabled: selection.xrayEnabled,
                    selectedXRayCase: selection.selectedXRayCase,
                    onJumpToChapter: selNotifier.jumpTo,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _showBookPicker(
    BuildContext context, {
    required List<BibleBook> books,
    required String currentBookId,
    required ValueChanged<String> onSelect,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    var query = '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = query.trim().isEmpty
              ? books
              : books
                  .where(
                    (b) =>
                        b.name.toLowerCase().contains(query.toLowerCase()) ||
                        b.id.toLowerCase().contains(query.toLowerCase()),
                  )
                  .toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            maxChildSize: 0.9,
            minChildSize: 0.45,
            builder: (ctx, scrollController) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GlassContainer(
                elevated: true,
                blurSigma: GlassTokens.blurElevated,
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      l10n.selectBook,
                      style: AppTypography.uiHeading(color: glass.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: InputDecoration(
                        hintText: l10n.selectBook,
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        filled: true,
                        fillColor: glass.innerSpecular.withValues(alpha: 0.14),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(GlassTokens.radiusMd),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: filtered.length,
                        itemBuilder: (ctx, idx) {
                          final b = filtered[idx];
                          final selected = b.id == currentBookId;
                          return Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              selected: selected,
                              selectedTileColor:
                                  glass.accentSapphire.withValues(alpha: 0.2),
                              title: Text(
                                b.name,
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              subtitle: Text('${b.id} · ${b.numberOfChapters}'),
                              onTap: () {
                                Navigator.of(ctx).pop();
                                onSelect(b.id);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showChapterPicker(
    BuildContext context, {
    required int totalChapters,
    required int currentChapter,
    required ValueChanged<int> onSelect,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: GlassContainer(
          elevated: true,
          blurSigma: GlassTokens.blurElevated,
          padding: const EdgeInsets.all(18),
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Text(
                  l10n.selectChapter,
                  style: AppTypography.uiHeading(color: glass.textPrimary),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 64,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: totalChapters,
                    itemBuilder: (ctx, index) {
                      final ch = index + 1;
                      final selected = ch == currentChapter;
                      return GlassButton(
                        padding: EdgeInsets.zero,
                        tintColor: selected ? glass.accentSapphire : null,
                        tintOpacity: selected ? 0.34 : 0.0,
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onSelect(ch);
                        },
                        child: Text('$ch'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CefrPill extends StatelessWidget {
  const _CefrPill({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final color = switch (level) {
      'A1' => glass.accentEmerald,
      'A2' => glass.accentSapphire,
      'B1' => glass.accentAmber,
      _ => glass.accentViolet,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: color.withValues(alpha: 0.22),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        level,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: glass.textPrimary,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  const _SourcePill({required this.source, required this.l10n});

  final BibleDataSource source;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final (label, color) = switch (source) {
      BibleDataSource.offlineDownload => (l10n.offlineBadge, glass.accentEmerald),
      BibleDataSource.cachedStream => (l10n.cachedBadge, glass.accentSapphire),
      BibleDataSource.networkStream => (l10n.streamedBadge, glass.accentViolet),
      BibleDataSource.starterSeed => (l10n.starterSeedBadge, glass.accentAmber),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _ParallelVerseCard extends ConsumerStatefulWidget {
  const _ParallelVerseCard({
    required this.pair,
    required this.targetLanguageCode,
    required this.helper,
    required this.audioService,
    required this.sideBySide,
    required this.showTransliteration,
    required this.showStressMarks,
    required this.xrayEnabled,
    required this.selectedXRayCase,
    required this.onJumpToChapter,
  });

  final ParallelVersePair pair;
  final String targetLanguageCode;
  final ScriptHelper helper;
  final AudioService audioService;
  final bool sideBySide;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool xrayEnabled;
  final RussianCase? selectedXRayCase;
  final void Function(String bookId, int chapterNumber) onJumpToChapter;

  @override
  ConsumerState<_ParallelVerseCard> createState() => _ParallelVerseCardState();
}

class _ParallelVerseCardState extends ConsumerState<_ParallelVerseCard> {
  static const _grammarAnalyzer = GrammarAnalyzerService();
  final WordMiniPillController _miniPill = WordMiniPillController();
  BiblicalTermsMatcher? _matcher;
  String? _selectedWord;

  @override
  void initState() {
    super.initState();
    BiblicalTermsMatcher.load().then((m) {
      if (mounted) setState(() => _matcher = m);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _miniPill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final brightness = Theme.of(context).brightness;
    final pair = widget.pair;
    final settings = ref.watch(appSettingsProvider);
    final showStress = ref.watch(showStressMarksProvider);
    final stressService = ref.watch(russianStressServiceProvider);
    final displayTarget = showStress
        ? stressService.addStressToText(pair.targetText)
        : RussianStressService.stripStress(pair.targetText);
    final tokens = RussianTokenizer.tokenize(displayTarget);
    final grammarTags = widget.xrayEnabled
        ? _grammarAnalyzer.analyzeVerse(pair.targetText)
        : const <int, WordGrammarTag>{};

    final targetColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 3,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: tokens.map((token) {
            if (!token.isWord) {
              final trimmed = token.raw.trim();
              if (trimmed.isEmpty) return const SizedBox.shrink();
              return Text(
                trimmed,
                style: AppTypography.readerFontStyle(
                  settings.russianFontFamily,
                  fontSize: settings.russianFontSize,
                  color: glass.textSecondary,
                ),
              );
            }

            final tag = grammarTags[token.wordIndex];
            final caseColor = tag?.russianCase?.colorForBrightness(brightness);
            final isDimmed = widget.xrayEnabled &&
                widget.selectedXRayCase != null &&
                tag?.russianCase != widget.selectedXRayCase;
            final isBiblicalTerm = _matcher?.matchWord(token.cleanWord) != null;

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
                      wordIndex: token.wordIndex,
                    );
                  },
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: isDimmed ? 0.35 : 1.0,
                    child: Container(
                      decoration: _selectedWord == token.cleanWord
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: glass.accentSapphire.withValues(alpha: 0.22),
                            )
                          : null,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.xrayEnabled && tag?.verbAspect != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: glass.accentViolet.withValues(alpha: 0.25),
                            ),
                            child: Text(
                              tag!.verbAspect!.badge,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: glass.textPrimary,
                              ),
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            border: caseColor != null
                                ? Border(
                                    bottom: BorderSide(
                                      color: caseColor,
                                      width: 2.2,
                                    ),
                                  )
                                : (isBiblicalTerm
                                    ? Border(
                                        bottom: BorderSide(
                                          color: glass.accentAmber
                                              .withValues(alpha: 0.75),
                                          width: 1.5,
                                        ),
                                      )
                                    : null),
                          ),
                          child: Text(
                            token.raw,
                            style: AppTypography.readerFontStyle(
                              settings.russianFontFamily,
                              fontSize: settings.russianFontSize,
                              fontWeight: FontWeight.w600,
                              color: glass.textPrimary,
                              height: 1.48,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ),
            );
          }).toList(),
        ),
      ],
    );

    final translations =
        ref.watch(availableTranslationsProvider).asData?.value ?? const [];
    var bridgeLangCode = 'eng';
    for (final t in translations) {
      if (t.id == settings.bridgeTranslationId) {
        bridgeLangCode = t.language;
        break;
      }
    }
    final resolvedBridgeFont = ReaderFontRegistry.resolveFontFamily(
      savedFamily: settings.bridgeFontFamily,
      languageCode: bridgeLangCode,
      translationId: settings.bridgeTranslationId,
    );

    final bridgeColumn = Text(
      pair.bridgeText,
      style: AppTypography.readerFontStyle(
        resolvedBridgeFont,
        fontSize: settings.bridgeFontSize,
        color: glass.textPrimary.withValues(alpha: 0.90),
        height: 1.5,
      ),
    );

    return GlassCard(
      useBackdropFilter: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: glass.accentSapphire.withValues(alpha: 0.2),
                ),
                child: Text(
                  '${pair.verseNumber}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: glass.accentSapphire,
                      ),
                ),
              ),
              const Spacer(),
              Consumer(
                builder: (context, ref, _) {
                  final deck = ref.watch(memorizerDeckProvider);
                  final isSaved = deck.any((c) => c.verseId == pair.verseId);
                  return GlassIconButton(
                    icon: LucideIcons.brain,
                    size: 34,
                    iconSize: 16,
                    tooltip: isSaved ? 'In Memory Deck' : 'Add to Memory Deck',
                    tintColor:
                        isSaved ? glass.accentViolet : glass.textSecondary,
                    onPressed: () {
                      ref.read(memorizerDeckProvider.notifier).toggleVerse(
                            verseId: pair.verseId,
                            reference:
                                '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
                            targetText: pair.targetText,
                            bridgeText: pair.bridgeText,
                          );
                    },
                  );
                },
              ),
              const SizedBox(width: 6),
              GlassIconButton(
                icon: LucideIcons.share2,
                size: 34,
                iconSize: 16,
                tooltip: 'Share Card',
                tintColor: glass.accentAmber,
                onPressed: () => showShareCardStudioSheet(
                  context,
                  reference:
                      '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
                  russianText: pair.targetText,
                  bridgeText: pair.bridgeText,
                ),
              ),
              const SizedBox(width: 6),
              GlassIconButton(
                icon: LucideIcons.mic,
                size: 34,
                iconSize: 16,
                tooltip: 'Speak This Verse',
                tintColor: glass.accentEmerald,
                onPressed: () => showPronunciationCoachSheet(
                  context,
                  russianText: pair.targetText,
                  reference:
                      '${pair.bookId} ${pair.chapterNumber}:${pair.verseNumber}',
                ),
              ),
              const SizedBox(width: 6),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 34,
                iconSize: 16,
                tooltip: '1x / 0.65x',
                onPressed: () => widget.audioService.speakAutoSpeed(
                  pair.targetText,
                  languageCode: widget.targetLanguageCode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final useSideBySide =
                  widget.sideBySide && constraints.maxWidth >= 460;
              if (useSideBySide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: targetColumn),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: glass.borderMid,
                      ),
                      Expanded(child: bridgeColumn),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  targetColumn,
                  const SizedBox(height: 10),
                  Divider(height: 1, color: glass.borderFade),
                  const SizedBox(height: 10),
                  bridgeColumn,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

void _showReaderFontSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => Consumer(
      builder: (ctx, sheetRef, _) {
        final glass = ctx.glass;
        final settings = sheetRef.watch(appSettingsProvider);
        final notifier = sheetRef.read(appSettingsProvider.notifier);
        final translations =
            sheetRef.watch(availableTranslationsProvider).asData?.value ??
                const <BibleTranslation>[];
        var bridgeLangCode = 'eng';
        var bridgeLangName = settings.bridgeTranslationId;
        for (final t in translations) {
          if (t.id == settings.bridgeTranslationId) {
            bridgeLangCode = t.language;
            bridgeLangName = t.languageName.isNotEmpty
                ? '${t.languageName} (${t.id})'
                : t.id;
            break;
          }
        }
        final bridgeFonts = ReaderFontRegistry.fontsFor(
          languageCode: bridgeLangCode,
          translationId: settings.bridgeTranslationId,
        );
        final activeBridgeFont = ReaderFontRegistry.resolveFontFamily(
          savedFamily: settings.bridgeFontFamily,
          languageCode: bridgeLangCode,
          translationId: settings.bridgeTranslationId,
        );

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: GlassContainer(
            elevated: true,
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.type, color: glass.accentSapphire),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Шрифты и размер текста',
                          style: AppTypography.uiHeading(
                            fontSize: 18,
                            color: glass.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 1. Russian Font & Size
                  Text(
                    'Русский (${settings.targetTranslationId}) · ${settings.russianFontSize.round()} pt',
                    style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: glass.accentSapphire,
                        ),
                  ),
                  Slider(
                    value: settings.russianFontSize,
                    min: 14,
                    max: 32,
                    divisions: 18,
                    activeColor: glass.accentSapphire,
                    onChanged: notifier.setRussianFontSize,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in ReaderFontRegistry.cyrillicAndLatin)
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          tintColor: settings.russianFontFamily == f.id
                              ? glass.accentSapphire
                              : null,
                          tintOpacity:
                              settings.russianFontFamily == f.id ? 0.30 : 0.0,
                          onPressed: () => notifier.setRussianFontFamily(f.id),
                          child: Text(
                            f.label,
                            style: AppTypography.readerFontStyle(
                              f.id,
                              fontSize: 13,
                              color: glass.textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 2. Active Second Language Script-Specific Font & Size
                  Text(
                    'Второй язык ($bridgeLangName) · ${settings.bridgeFontSize.round()} pt',
                    style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: glass.accentAmber,
                        ),
                  ),
                  Slider(
                    value: settings.bridgeFontSize,
                    min: 12,
                    max: 28,
                    divisions: 16,
                    activeColor: glass.accentAmber,
                    onChanged: notifier.setBridgeFontSize,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in bridgeFonts)
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          tintColor: activeBridgeFont == f.id
                              ? glass.accentAmber
                              : null,
                          tintOpacity: activeBridgeFont == f.id ? 0.30 : 0.0,
                          onPressed: () => notifier.setBridgeFontFamily(f.id),
                          child: Text(
                            f.label,
                            style: AppTypography.readerFontStyle(
                              f.id,
                              fontSize: 13,
                              color: glass.textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
