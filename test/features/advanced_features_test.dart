import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/language/russian_stemmer.dart';
import 'package:bible_game/core/language/russian_tokenizer.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/biblical_bridge/data/biblical_terms_matcher.dart';
import 'package:bible_game/features/concordance/data/concordance_service.dart';
import 'package:bible_game/features/daily_widget/data/daily_widget_service.dart';
import 'package:bible_game/features/grammar_xray/data/grammar_analyzer_service.dart';
import 'package:bible_game/features/grammar_xray/data/grammar_models.dart';
import 'package:bible_game/features/memorizer/data/memorized_verse.dart';
import 'package:bible_game/features/memorizer/data/srs_scheduler.dart';
import 'package:bible_game/features/memorizer/data/vanishing_text_engine.dart';
import 'package:bible_game/features/pronunciation/data/pronunciation_evaluator.dart';
import 'package:bible_game/features/root_explorer/data/root_explorer_service.dart';
import 'package:bible_game/features/study_tracks/data/chapter_difficulty_scorer.dart';
import 'package:bible_game/features/study_tracks/data/study_track_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Core Language Engine (Tokenizer & Stemmer)', () {
    test('RussianTokenizer preserves punctuation and folds ё -> е', () {
      final tokens = RussianTokenizer.tokenize('В нача́ле, Пётр!');
      final words = tokens.where((t) => t.isWord).toList();
      expect(words.length, 3);
      expect(words[1].cleanWord, 'начале');
      expect(words[2].normalized, 'петр');
    });

    test('RussianStemmer strips common inflections while preserving short roots', () {
      expect(RussianStemmer.stem('Бог'), 'бог');
      expect(RussianStemmer.stem('светом'), 'свет');
      expect(RussianStemmer.stem('света'), 'свет');
      expect(RussianStemmer.stem('сотворил'), 'сотвор');
    });
  });

  group('Feature 1: SrsScheduler & VanishingTextEngine', () {
    test('SrsScheduler updates stage, easeFactor, and intervals per rating', () {
      final now = DateTime.utc(2026, 1, 1);
      final initial = MemorizedVerse(
        verseId: 'GEN_01_01',
        reference: 'Бытие 1:1',
        targetText: 'В начале сотворил Бог небо и землю.',
        bridgeText: 'In the beginning God created the heavens and the earth.',
        nextReviewAt: now,
      );

      final good1 = SrsScheduler.schedule(initial, SrsRating.good, now: now);
      expect(good1.stage, 1);
      expect(good1.intervalDays, 1);

      final easy2 = SrsScheduler.schedule(good1, SrsRating.easy, now: now);
      expect(easy2.stage, 2);
      expect(easy2.intervalDays, greaterThanOrEqualTo(3));

      final again = SrsScheduler.schedule(easy2, SrsRating.again, now: now);
      expect(again.stage, 1);
      expect(again.intervalDays, 0);
    });

    test('VanishingTextEngine masks deterministically across stages 0..4', () {
      const text = 'В начале сотворил Бог небо и землю.';
      final s0 = VanishingTextEngine.maskVerse(
        verseId: 'GEN_01_01',
        text: text,
        stage: 0,
      );
      expect(s0.where((s) => s.isHidden), isEmpty);

      final s1a = VanishingTextEngine.maskVerse(
        verseId: 'GEN_01_01',
        text: text,
        stage: 1,
      );
      final s1b = VanishingTextEngine.maskVerse(
        verseId: 'GEN_01_01',
        text: text,
        stage: 1,
      );
      expect(
        s1a.map((s) => s.isHidden).toList(),
        equals(s1b.map((s) => s.isHidden).toList()),
      );

      final s4 = VanishingTextEngine.maskVerse(
        verseId: 'GEN_01_01',
        text: text,
        stage: 4,
      );
      expect(s4.where((s) => s.token.isWord).every((s) => s.isHidden), isTrue);
    });
  });

  group('Feature 2: GrammarAnalyzerService', () {
    test('detects prepositional case and perfective verbs', () {
      const analyzer = GrammarAnalyzerService();
      final tags = analyzer.analyzeVerse('В начале сотворил Бог небо.');
      // 'В' (0), 'начале' (1), 'сотворил' (2)
      expect(tags[1]?.russianCase, RussianCase.prepositional);
      expect(tags[2]?.verbAspect, VerbAspect.perfective);
    });
  });

  group('Feature 3: ConcordanceService', () {
    test('finds other verses sharing the same Russian stem', () async {
      final db = await AppDatabase.open(
        factoryOverride: newDatabaseFactoryMemory(),
        dbName: 'conc_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      await db.saveOfflineTranslation(
        info: const DownloadedTranslationInfo(
          translationId: 'BTI',
          name: 'BTI',
          languageName: 'Russian',
          sizeBytes: 100,
          bookCount: 1,
          chapterCount: 1,
          downloadedAtIso: '2026-01-01T00:00:00Z',
        ),
        books: const [],
        chapters: [
          BibleChapter(
            translationId: 'BTI',
            bookId: 'GEN',
            bookName: 'Бытие',
            chapterNumber: 1,
            source: BibleDataSource.offlineDownload,
            verses: const [
              BibleVerse(
                bookId: 'GEN',
                chapterNumber: 1,
                number: 3,
                text: 'И сказал Бог: да будет свет.',
              ),
              BibleVerse(
                bookId: 'GEN',
                chapterNumber: 1,
                number: 4,
                text: 'Увидел Бог свет, что он хорош.',
              ),
            ],
          ),
        ],
      );

      final service = ConcordanceService(db);
      final matches = await service.searchWord(
        word: 'свет',
        targetTranslationId: 'BTI',
        bridgeTranslationId: 'BSB',
        excludeVerseId: 'GEN_01_03',
      );

      expect(matches.length, 1);
      expect(matches.single.verseId, 'GEN_01_04');
      await db.close();
    });
  });

  group('Feature 7: PronunciationEvaluator', () {
    test('scores exact, close, and missed words with ё -> е folding', () {
      final res = PronunciationEvaluator.evaluate(
        expectedText: 'Пётр сказал слово',
        recognizedText: 'петр сказал',
        isFinal: true,
      );
      expect(res.words[0].quality, WordMatchQuality.exact);
      expect(res.words[1].quality, WordMatchQuality.exact);
      expect(res.words[2].quality, WordMatchQuality.missed);
      expect(res.accuracyPercent, inInclusiveRange(60, 75));
    });
  });

  group('Feature 8 & Bundled JSON Assets', () {
    test('ChapterDifficultyScorer distinguishes A1 vs B2 prose', () {
      final simple = ChapterDifficultyScorer.scoreChapter(const [
        'И сказал Бог: да будет свет.',
        'И стал свет.',
      ]);
      final complex = ChapterDifficultyScorer.scoreChapter(const [
        'Возлюбленные, будем любить друг друга, потому что любовь от Бога, и всякий любящий рожден от Бога и знает Бога.',
        'Кто не любит, тот не познал Бога, потому что Бог есть любовь, и совершенная любовь изгоняет всякий страх.',
      ]);
      expect(simple, 'A1');
      expect(complex, anyOf('B1', 'B2'));
    });

    test('loads all 4 pre-populated JSON assets cleanly', () async {
      final terms = await BiblicalTermsMatcher.load();
      expect(terms.entries, isNotEmpty);
      expect(terms.matchWord('Иакова')?.englishEquivalent, contains('Jacob'));

      final roots = await RootExplorerService.load();
      expect(roots.roots, isNotEmpty);
      expect(roots.matchWord('светильник')?.rootId, 'svet');

      final tracks = await StudyTrackService.load();
      expect(tracks.tracks.length, 4);

      final daily = await DailyWidgetService.loadEntries();
      expect(daily.length, greaterThanOrEqualTo(100));
    });
  });
}
