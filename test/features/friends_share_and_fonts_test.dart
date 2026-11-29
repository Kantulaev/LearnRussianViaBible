import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/audio/audio_providers.dart';
import 'package:bible_game/core/audio/audio_service.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/core/storage/preferences_service.dart';
import 'package:bible_game/core/theme/liquid_glass.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/features/learning_path/data/curriculum.dart';
import 'package:bible_game/features/share_cards/presentation/friends_verse_share_studio.dart';

class _TestTranslationsNotifier extends AvailableTranslationsNotifier {
  @override
  Future<List<BibleTranslation>> build() async =>
      StarterSeed.defaultTranslations;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('Curriculum includes A0-C1 levels, 365 verses, and Isaiah 46:4 in C1', () {
    final units = LearningCurriculum.units;
    expect(units.length, 6);
    expect(units.map((u) => u.cefrLabel.split(' ').first).toList(), [
      'A0',
      'A1',
      'A2',
      'B1',
      'B2',
      'C1',
    ]);

    final allVerses = units
        .expand((u) => u.lessons)
        .expand((l) => l.verseRefs)
        .toList();
    expect(allVerses.length, 365);

    final c1Verses = units.last.lessons.expand((l) => l.verseRefs);
    expect(
      c1Verses.any((v) => v.bookUsfm == 'ISA' && v.chapter == 46 && v.verse == 4),
      isTrue,
    );
  });

  test('ReaderFontRegistry filters script-specific fonts per selected language', () {
    final zhIds = ReaderFontRegistry.fontsFor(
      languageCode: 'cmn',
      translationId: 'CUNPS',
    ).map((f) => f.id).toList();
    expect(zhIds, contains('Noto Sans SC'));
    expect(zhIds, isNot(contains('Rubik')));
    expect(zhIds, isNot(contains('Noto Sans JP')));

    final jaIds = ReaderFontRegistry.fontsFor(
      languageCode: 'jpn',
      translationId: 'JLB',
    ).map((f) => f.id).toList();
    expect(jaIds, contains('Noto Sans JP'));
    expect(jaIds, isNot(contains('Noto Sans SC')));

    final enIds = ReaderFontRegistry.fontsFor(
      languageCode: 'eng',
      translationId: 'BSB',
    ).map((f) => f.id).toList();
    expect(enIds, containsAll(['Rubik', 'Lora']));
    expect(enIds, isNot(contains('Noto Sans SC')));
  });

  testWidgets(
      'FriendsVerseShareStudio toggles Russian-only, stresses, commas, wallpapers & formats cleanly',
      (tester) async {
    final db = await AppDatabase.open(
      factoryOverride: newDatabaseFactoryMemory(),
      dbName: 'friends_studio_test.db',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          audioServiceProvider.overrideWithValue(NoOpAudioService()),
          availableTranslationsProvider.overrideWith(
            _TestTranslationsNotifier.new,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: FriendsVerseShareStudio(autoRollOnMount: false),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Открытка со стихом'), findsOneWidget);
    expect(find.textContaining('darkness'), findsOneWidget);
    expect(find.textContaining('\u0301'), findsWidgets);

    // Toggle Russian only -> bridge translation disappears
    await tester.tap(find.text('Только русский'));
    await tester.pump();
    expect(find.textContaining('darkness'), findsNothing);

    // Turn back translation, disable stress marks, and remove commas
    await tester.tap(find.text('Русский + перевод'));
    await tester.pump();
    expect(find.textContaining('darkness'), findsOneWidget);

    await tester.tap(find.text('Ударения (А\u0301)'));
    await tester.pump();
    expect(
      find.text('И свет во тьме светит, и тьма не объяла его.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Запятые: Вкл'));
    await tester.pump();
    expect(find.text('Без запятых'), findsOneWidget);
    expect(
      find.text('И свет во тьме светит и тьма не объяла его.'),
      findsOneWidget,
    );

    // Switch to Обои and Формат/Шрифт tabs
    await tester.tap(find.text('Обои'));
    await tester.pump();
    await tester.tap(find.text('Пергамент'));
    await tester.pump();

    await tester.tap(find.text('Шрифт'));
    await tester.pump();
    await tester.tap(find.text('9:16'));
    await tester.pump();
    await tester.tap(find.text('16:9'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await db.close();
  });
}
