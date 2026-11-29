import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/audio/audio_providers.dart';
import 'package:bible_game/core/audio/audio_service.dart';
import 'package:bible_game/core/l10n/generated/app_localizations.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/core/theme/app_theme.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/lesson/data/lesson_models.dart';
import 'package:bible_game/features/lesson/presentation/lesson_screen.dart';

class _TestAvailableTranslationsNotifier extends AvailableTranslationsNotifier {
  @override
  Future<List<BibleTranslation>> build() async =>
      StarterSeed.defaultTranslations;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('LessonScreen renders preloaded Genesis parallel lesson cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await AppDatabase.open(
      factoryOverride: newDatabaseFactoryMemory(),
      dbName: 'lesson_widget_test.db',
    );
    final audio = NoOpAudioService();

    const preloaded = ParallelChapterData(
      bookId: 'GEN',
      chapterNumber: 1,
      bridgeTranslationId: 'BSB',
      targetTranslationId: 'rus_syn',
      bridgeBookName: 'Genesis',
      targetBookName: 'Бытие',
      bridgeSource: BibleDataSource.offlineDownload,
      targetSource: BibleDataSource.offlineDownload,
      verses: [
        ParallelVersePair(
          verseId: 'GEN_1_1',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 1,
          bridgeText: 'In the beginning God created the heavens and the earth.',
          targetText: 'В начале сотворил Бог небо и землю.',
        ),
        ParallelVersePair(
          verseId: 'GEN_1_2',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 2,
          bridgeText: 'Now the earth was formless and void.',
          targetText: 'Земля же была безвидна и пуста.',
        ),
        ParallelVersePair(
          verseId: 'GEN_1_3',
          bookId: 'GEN',
          chapterNumber: 1,
          verseNumber: 3,
          bridgeText: 'And God said, Let there be light.',
          targetText: 'И сказал Бог: да будет свет.',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          audioServiceProvider.overrideWithValue(audio),
          availableTranslationsProvider.overrideWith(
            _TestAvailableTranslationsNotifier.new,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LessonScreen(
            args: LessonLaunchArgs(
              lessonId: 'u1_l1',
              title: 'Creation',
              bookId: 'GEN',
              chapterNumber: 1,
              baseXp: 25,
              preloadedChapter: preloaded,
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Step 1 starts on Verse Discovery
    expect(find.text('Discover the Verse'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Advance from Verse Discovery to Word Bank Builder
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Build the Translation'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await db.close();
  });
}
