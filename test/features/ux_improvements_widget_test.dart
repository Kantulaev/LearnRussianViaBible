import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bible_game/core/audio/audio_service.dart';
import 'package:bible_game/core/l10n/generated/app_localizations.dart';
import 'package:bible_game/core/theme/liquid_glass.dart';
import 'package:bible_game/core/widgets/word_mini_pill.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/lesson/data/lesson_models.dart';
import 'package:bible_game/features/lesson/presentation/widgets/verse_intro_card.dart';
import 'package:bible_game/features/share_cards/presentation/share_card_studio_sheet.dart';
import 'package:bible_game/features/study_tracks/data/study_track_models.dart';
import 'package:bible_game/features/study_tracks/presentation/study_track_switcher.dart';
import 'package:bible_game/features/study_tracks/providers/study_tracks_provider.dart';

void main() {
  testWidgets(
      'Tapping a Russian word speaks the word without showing WordMiniPill or modal sheet',
      (tester) async {
    final audio = NoOpAudioService();
    const exercise = VerseDiscoveryExercise(
      id: 'disc_1',
      versePair: ParallelVersePair(
        verseId: 'GEN_01_01',
        bookId: 'GEN',
        chapterNumber: 1,
        verseNumber: 1,
        bridgeText: 'In the beginning God created the heavens and the earth.',
        targetText: 'В начале сотворил Бог небо и землю.',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VerseIntroCard(
                exercise: exercise,
                targetLanguageCode: 'rus',
                audioService: audio,
                showTransliteration: true,
                showStressMarks: false,
                onContinue: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('начале'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(WordMiniPill), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(audio.spokenLog.last.text, 'начале');

    // Clean up 3.5s auto-dismiss timer before test ends
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
      'StudyTrackSwitcher omits All Units and legacy IDs migrate to track_a1',
      (tester) async {
    expect(ActiveStudyTrackNotifier.normalizeTrackId(null), 'track_a1');
    expect(ActiveStudyTrackNotifier.normalizeTrackId('all_units'), 'track_a1');
    expect(ActiveStudyTrackNotifier.normalizeTrackId('unknown_id'), 'track_a1');
    expect(ActiveStudyTrackNotifier.normalizeTrackId('track_b1'), 'track_b1');

    const tracks = [
      StudyTrack(
        id: 'track_a1',
        cefrLevel: 'A1',
        title: 'Foundations & Simple Actions',
        subtitle: 'Short sentences',
        description: '',
        accentColorHex: '#38BDF8',
        estimatedHours: 6,
        units: [],
      ),
      StudyTrack(
        id: 'track_a2',
        cefrLevel: 'A2',
        title: 'Everyday Dialogues',
        subtitle: 'Conversations',
        description: '',
        accentColorHex: '#8B5CF6',
        estimatedHours: 8,
        units: [],
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: StudyTrackSwitcher(
            tracks: tracks,
            activeTrackId: 'track_a1',
            completedLessonIds: const {},
            onSelectTrack: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('All Units'), findsNothing);
    expect(find.text('A1'), findsOneWidget);
    expect(find.text('A2'), findsOneWidget);
  });

  testWidgets(
      '420-char verse renders in 1:1 & 9:16 ShareableVerseArtwork on 360x640 with zero overflow',
      (tester) async {
    const longRu =
        'И благословил их Бог, говоря: плодитесь и размножайтесь, и наполняйте воды в морях, и птицы да размножаются на земле, и сотворил Бог человека по образу Своему, по образу Божию сотворил его; мужчину и женщину сотворил их и благословил их Бог, и сказал им Бог.';
    const longEn =
        'And God blessed them, saying, Be fruitful and multiply and fill the waters in the seas, and let birds multiply on the earth. So God created man in his own image, in the image of God he created him; male and female he created them and blessed them.';

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final ratio in [1.0, 9 / 16]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ratio == 1.0 ? 320 : 260),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: const ShareableVerseArtwork(
                    reference: 'Бытие 1:22–28',
                    russianText: longRu,
                    bridgeText: longEn,
                    transliteration: 'I blagoslovil ikh Bog...',
                    preset: ShareCardThemePreset.sapphireNight,
                    streak: 5,
                    level: 3,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
