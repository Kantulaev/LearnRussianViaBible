import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/language/script_helper.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../lesson/data/lesson_models.dart';
import '../../lesson/presentation/widgets/word_breakdown_sheet.dart';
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
                      if (chapterAsync.asData?.value case final ch?)
                        _SourcePill(
                          source: ch.targetSource,
                          l10n: l10n,
                        ),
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
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: selection.showTransliteration
                              ? glass.accentSapphire
                              : null,
                          tintOpacity:
                              selection.showTransliteration ? 0.24 : 0.0,
                          onPressed: selNotifier.toggleTransliteration,
                          child: Text(
                            l10n.transliterationToggle,
                            style: Theme.of(context).textTheme.labelSmall,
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
                          tintColor: selection.showStressMarks
                              ? glass.accentViolet
                              : null,
                          tintOpacity: selection.showStressMarks ? 0.24 : 0.0,
                          onPressed: selNotifier.toggleStressMarks,
                          child: Text(
                            l10n.stressMarksToggle,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Instant Lesson Generator CTA
        if (chapterAsync.asData?.value case final ch?)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            sliver: SliverToBoxAdapter(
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
                            title: '${ch.targetBookName} ${ch.chapterNumber}',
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 112),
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

class _ParallelVerseCard extends StatelessWidget {
  const _ParallelVerseCard({
    required this.pair,
    required this.targetLanguageCode,
    required this.helper,
    required this.audioService,
    required this.sideBySide,
    required this.showTransliteration,
    required this.showStressMarks,
  });

  final ParallelVersePair pair;
  final String targetLanguageCode;
  final ScriptHelper helper;
  final AudioService audioService;
  final bool sideBySide;
  final bool showTransliteration;
  final bool showStressMarks;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final displayTarget = showStressMarks
        ? helper.applyStressMarks(pair.targetText)
        : pair.targetText;
    final tokens = helper.tokenizePreservingLayout(displayTarget);
    final translit = helper.transliterate(pair.targetText);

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
                style: AppTypography.scriptureStyle(
                  fontSize: 18,
                  color: glass.textSecondary,
                ),
              );
            }
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => showWordBreakdownSheet(
                  context,
                  word: token.cleanWord,
                  languageCode: targetLanguageCode,
                  audioService: audioService,
                  verseContextBridge: pair.bridgeText,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                  child: Text(
                    token.raw,
                    style: AppTypography.scriptureStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: glass.textPrimary,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (showTransliteration && translit != pair.targetText) ...[
          const SizedBox(height: 6),
          Text(
            translit,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: glass.accentSapphire,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ],
    );

    final bridgeColumn = Text(
      pair.bridgeText,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: glass.textSecondary,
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
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 34,
                iconSize: 16,
                onPressed: () => audioService.speak(
                  pair.targetText,
                  languageCode: targetLanguageCode,
                  speed: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              GlassIconButton(
                icon: LucideIcons.turtle,
                size: 34,
                iconSize: 16,
                onPressed: () => audioService.speak(
                  pair.targetText,
                  languageCode: targetLanguageCode,
                  speed: 0.65,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final useSideBySide = sideBySide && constraints.maxWidth >= 460;
              if (useSideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: targetColumn),
                    Container(
                      width: 1,
                      height: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: glass.borderMid,
                    ),
                    Expanded(child: bridgeColumn),
                  ],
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
