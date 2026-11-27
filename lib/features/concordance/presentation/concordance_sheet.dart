import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/language/russian_stemmer.dart';
import '../../../core/language/russian_tokenizer.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../data/concordance_service.dart';

/// Draggable frosted glass sheet showing 4–8 parallel verses where the
/// tapped Russian word (or its stem forms) appears.
Future<void> showConcordanceSheet(
  BuildContext context, {
  required String word,
  String? excludeVerseId,
  void Function(String bookId, int chapterNumber)? onJumpToChapter,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ConcordanceDraggableSheet(
      word: word,
      excludeVerseId: excludeVerseId,
      onJumpToChapter: onJumpToChapter,
    ),
  );
}

class _ConcordanceDraggableSheet extends ConsumerStatefulWidget {
  const _ConcordanceDraggableSheet({
    required this.word,
    this.excludeVerseId,
    this.onJumpToChapter,
  });

  final String word;
  final String? excludeVerseId;
  final void Function(String bookId, int chapterNumber)? onJumpToChapter;

  @override
  ConsumerState<_ConcordanceDraggableSheet> createState() =>
      _ConcordanceDraggableSheetState();
}

class _ConcordanceDraggableSheetState
    extends ConsumerState<_ConcordanceDraggableSheet> {
  late Future<List<ConcordanceMatch>> _future;

  @override
  void initState() {
    super.initState();
    final db = ref.read(appDatabaseProvider);
    final settings = ref.read(appSettingsProvider);
    _future = ConcordanceService(db).searchWord(
      word: widget.word,
      targetTranslationId: settings.targetTranslationId,
      bridgeTranslationId: settings.bridgeTranslationId,
      excludeVerseId: widget.excludeVerseId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final audio = ref.read(audioServiceProvider);
    final stem = RussianStemmer.stem(widget.word);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassContainer(
            elevated: true,
            blurSigma: GlassTokens.blurElevated,
            tintColor: glass.accentSapphire,
            tintOpacity: 0.14,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: glass.textTertiary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      LucideIcons.search,
                      color: glass.accentSapphire,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Concordance · «${widget.word}»',
                        style: AppTypography.uiHeading(
                          fontSize: 18,
                          color: glass.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      'stem: $stem-',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: glass.accentSapphire,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<ConcordanceMatch>>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: glass.accentSapphire,
                          ),
                        );
                      }
                      final matches = snap.data ?? const <ConcordanceMatch>[];
                      if (matches.isEmpty) {
                        return Center(
                          child: Text(
                            'No other verses found in downloaded translations.\nDownload BTI in Settings to search the full Bible.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: glass.textSecondary),
                          ),
                        );
                      }

                      return ListView.separated(
                        controller: scrollController,
                        itemCount: matches.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final m = matches[i];
                          return GlassCard(
                            useBackdropFilter: false,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '${m.bookName} ${m.chapterNumber}:${m.verseNumber}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: glass.accentSapphire,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          GlassTokens.radiusPill,
                                        ),
                                        color: glass.accentAmber
                                            .withValues(alpha: 0.2),
                                      ),
                                      child: Text(
                                        m.matchedWord,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: glass.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    const Spacer(),
                                    GlassIconButton(
                                      icon: LucideIcons.volume2,
                                      size: 32,
                                      iconSize: 15,
                                      tintColor: glass.accentSapphire,
                                      onPressed: () => audio.speak(
                                        m.targetText,
                                        languageCode: 'rus',
                                        speed: 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _HighlightedVerseText(
                                  text: m.targetText,
                                  targetStem: stem,
                                ),
                                if (m.bridgeText.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    m.bridgeText,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: glass.textSecondary),
                                  ),
                                ],
                                if (widget.onJumpToChapter != null) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: GlassButton(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      tintColor: glass.accentEmerald,
                                      tintOpacity: 0.2,
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        widget.onJumpToChapter!(
                                          m.bookId,
                                          m.chapterNumber,
                                        );
                                      },
                                      child: const Text('Jump to Chapter'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HighlightedVerseText extends StatelessWidget {
  const _HighlightedVerseText({
    required this.text,
    required this.targetStem,
  });

  final String text;
  final String targetStem;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final tokens = RussianTokenizer.tokenize(text);

    return Text.rich(
      TextSpan(
        children: [
          for (final tok in tokens)
            if (tok.isWord && RussianStemmer.stem(tok.normalized) == targetStem)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: glass.accentAmber.withValues(alpha: 0.28),
                  ),
                  child: Text(
                    tok.raw,
                    style: AppTypography.scriptureStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: glass.textPrimary,
                    ),
                  ),
                ),
              )
            else
              TextSpan(
                text: tok.raw,
                style: AppTypography.scriptureStyle(
                  fontSize: 16,
                  color: glass.textPrimary,
                ),
              ),
        ],
      ),
    );
  }
}
