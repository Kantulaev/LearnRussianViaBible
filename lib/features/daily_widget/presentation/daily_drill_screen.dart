import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../lesson/data/lesson_models.dart';
import '../../lesson/presentation/lesson_screen.dart';
import '../data/daily_verse_model.dart';
import '../data/daily_widget_service.dart';

/// Fast 60-second micro-lesson launched from the Home Screen Widget deep link
/// `/daily-drill/:verseId`.
class DailyDrillScreen extends ConsumerStatefulWidget {
  const DailyDrillScreen({
    super.key,
    required this.verseId,
  });

  final String verseId;

  @override
  ConsumerState<DailyDrillScreen> createState() => _DailyDrillScreenState();
}

class _DailyDrillScreenState extends ConsumerState<DailyDrillScreen> {
  late Future<LessonLaunchArgs> _launchFuture;

  @override
  void initState() {
    super.initState();
    _launchFuture = _prepareArgs();
  }

  Future<LessonLaunchArgs> _prepareArgs() async {
    final entries = await DailyWidgetService.loadEntries();
    DailyVerseEntry? matched;
    for (final e in entries) {
      if (e.verseId == widget.verseId) {
        matched = e;
        break;
      }
    }
    matched ??= DailyWidgetService.selectForDate(entries);

    final settings = ref.read(appSettingsProvider);
    final repo = ref.read(bibleRepositoryProvider);
    final hydrated = await DailyWidgetService.hydrateVerse(
      repository: repo,
      bridgeTranslationId: settings.bridgeTranslationId,
      targetTranslationId: settings.targetTranslationId,
      entryOverride: matched,
    );

    final preloaded = ParallelChapterData(
      bookId: matched.bookUsfm,
      chapterNumber: matched.chapter,
      bridgeTranslationId: settings.bridgeTranslationId,
      targetTranslationId: settings.targetTranslationId,
      bridgeBookName: matched.referenceEn,
      targetBookName: matched.referenceRu,
      verses: [
        ParallelVersePair(
          verseId: matched.verseId,
          bookId: matched.bookUsfm,
          chapterNumber: matched.chapter,
          verseNumber: matched.verse,
          bridgeText: hydrated.englishText,
          targetText: hydrated.russianText,
        ),
      ],
      bridgeSource: BibleDataSource.starterSeed,
      targetSource: BibleDataSource.starterSeed,
    );

    return LessonLaunchArgs(
      title: 'Daily Drill · ${matched.referenceRu}',
      bookId: matched.bookUsfm,
      chapterNumber: matched.chapter,
      startVerse: matched.verse,
      endVerse: matched.verse,
      baseXp: 10,
      preloadedChapter: preloaded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return FutureBuilder<LessonLaunchArgs>(
      future: _launchFuture,
      builder: (context, snap) {
        if (snap.hasData) {
          return LessonScreen(args: snap.data!);
        }
        if (snap.hasError) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: AmbientBackground(
              child: Center(
                child: GlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.alertCircle, color: glass.accentCoral),
                      const SizedBox(height: 12),
                      const Text('Could not open daily drill.'),
                      const SizedBox(height: 12),
                      GlassButton(
                        onPressed: () => context.go('/learn'),
                        child: const Text('Back to Home'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: AmbientBackground(
            child: Center(
              child: CircularProgressIndicator(color: glass.accentSapphire),
            ),
          ),
        );
      },
    );
  }
}
