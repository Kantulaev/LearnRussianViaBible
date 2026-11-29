import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/audio/audio_providers.dart';
import 'package:bible_game/core/audio/audio_service.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/core/theme/glass_nav_bar.dart';
import 'package:bible_game/features/auth/data/auth_models.dart';
import 'package:bible_game/features/auth/data/auth_service.dart';
import 'package:bible_game/features/auth/providers/auth_provider.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/bible_reader/providers/bible_reader_provider.dart';
import 'package:bible_game/features/social/data/cloud_sync_service.dart';
import 'package:bible_game/features/social/providers/social_providers.dart';
import 'package:bible_game/main.dart';

class _TestAvailableTranslationsNotifier extends AvailableTranslationsNotifier {
  @override
  Future<List<BibleTranslation>> build() async =>
      StarterSeed.defaultTranslations;
}

Future<AppDatabase> _openMemoryDb(String name) => AppDatabase.open(
      factoryOverride: newDatabaseFactoryMemory(),
      dbName: name,
    );

ParallelChapterData _starterParallelChapter() {
  return const ParallelChapterData(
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
}

const _signedInUser = AuthUser(
  uid: 'google-uid-1',
  displayName: 'David Learner',
  email: 'david@gmail.com',
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Google-only AuthGate blocks signed-out access and enters app on sign in',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _openMemoryDb('auth_gate_test.db');
    final auth = FakeAuthService(initialUser: null);
    final sync = InMemoryCloudSyncService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          audioServiceProvider.overrideWithValue(NoOpAudioService()),
          authServiceProvider.overrideWithValue(auth),
          cloudSyncServiceProvider.overrideWithValue(sync),
          availableTranslationsProvider.overrideWith(
            _TestAvailableTranslationsNotifier.new,
          ),
        ],
        child: const ScriptureLingoApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(GlassBottomNavBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));

    auth.dispose();
    await db.close();
  });

  testWidgets('Mobile viewport renders 5-tab floating GlassBottomNavBar cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _openMemoryDb('mobile_layout_test.db');
    final auth = FakeAuthService(initialUser: _signedInUser);
    final sync = InMemoryCloudSyncService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          audioServiceProvider.overrideWithValue(NoOpAudioService()),
          authServiceProvider.overrideWithValue(auth),
          cloudSyncServiceProvider.overrideWithValue(sync),
          availableTranslationsProvider.overrideWith(
            _TestAvailableTranslationsNotifier.new,
          ),
          readerBooksProvider.overrideWith(
            (ref) async => StarterSeed.defaultBooksFor('rus_syn'),
          ),
          parallelReaderChapterProvider.overrideWith(
            (ref) async => _starterParallelChapter(),
          ),
        ],
        child: const ScriptureLingoApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GlassBottomNavBar), findsOneWidget);
    expect(find.byType(GlassNavigationRail), findsNothing);
    expect(find.text('Friends'), findsOneWidget);
    expect(tester.takeException(), isNull);

    auth.dispose();
    await db.close();
  });

  testWidgets('Desktop/Web viewport renders GlassNavigationRail and all 5 tabs cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _openMemoryDb('desktop_layout_test.db');
    final auth = FakeAuthService(initialUser: _signedInUser);
    final sync = InMemoryCloudSyncService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          audioServiceProvider.overrideWithValue(NoOpAudioService()),
          authServiceProvider.overrideWithValue(auth),
          cloudSyncServiceProvider.overrideWithValue(sync),
          availableTranslationsProvider.overrideWith(
            _TestAvailableTranslationsNotifier.new,
          ),
          readerBooksProvider.overrideWith(
            (ref) async => StarterSeed.defaultBooksFor('rus_syn'),
          ),
          parallelReaderChapterProvider.overrideWith(
            (ref) async => _starterParallelChapter(),
          ),
        ],
        child: const ScriptureLingoApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GlassNavigationRail), findsOneWidget);
    expect(find.byType(GlassBottomNavBar), findsNothing);

    // Navigate to Reader tab
    await tester.tap(find.text('Reader'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Parallel Reader'), findsOneWidget);
    expect(find.text('Play Lesson from This Chapter'), findsOneWidget);

    // Navigate to Friends tab
    await tester.tap(find.text('Friends'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Friends & Leaderboard'), findsOneWidget);

    // Navigate to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('David Learner'), findsOneWidget);

    // Navigate to Settings tab and scroll to translation catalog
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Settings & Translations'), findsOneWidget);

    await tester.dragFrom(const Offset(760, 500), const Offset(0, -600));
    await tester.pump();
    await tester.dragFrom(const Offset(760, 500), const Offset(0, -600));
    await tester.pump();
    expect(find.text('Новый перевод (BTI)'), findsOneWidget);
    expect(find.text('BSB · Berean Standard Bible'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 300));
    auth.dispose();
    await db.close();
  });
}
