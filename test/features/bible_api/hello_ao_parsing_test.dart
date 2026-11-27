import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/features/bible_api/data/hello_ao_api_client.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object data, {int statusCode = 200}) {
  final bytes = utf8.encode(jsonEncode(data));
  return ResponseBody.fromBytes(
    bytes,
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      Headers.contentLengthHeader: ['${bytes.length}'],
    },
  );
}

void main() {
  group('HelloAO Models & Canonical Verse Alignment', () {
    test('formats canonical BOOK_CH_VS verseId', () {
      expect(BibleVerse.formatVerseId('gen', 1, 1), 'GEN_01_01');
      expect(BibleVerse.formatVerseId('JHN', 3, 16), 'JHN_03_16');
      expect(BibleVerse.formatVerseId('PSA', 119, 105), 'PSA_119_105');
    });

    test('parses available_translations item with optional licenseNotice', () {
      final t = BibleTranslation.fromJson({
        'id': 'rus_syn',
        'name': 'Синодальный перевод',
        'englishName': 'Russian Synodal Bible',
        'shortName': 'SYN',
        'language': 'rus',
        'languageName': 'Русский',
        'languageEnglishName': 'Russian',
        'textDirection': 'ltr',
        'numberOfBooks': 66,
        'totalNumberOfChapters': 1189,
        'totalNumberOfVerses': 31102,
        'licenseNotice': 'Public Domain',
        'licenseUrl': 'https://ebible.org/Scriptures/details.php?id=russyn',
        'simpleCompleteTranslationApiLink': '/api/rus_syn/complete.simple.json',
      });

      expect(t.id, 'rus_syn');
      expect(t.shortName, 'SYN');
      expect(t.language, 'rus');
      expect(t.numberOfBooks, 66);
      expect(t.licenseNotice, 'Public Domain');
      expect(t.isRtl, isFalse);
    });

    test('parses simplified .simple.json chapter filtering only type == verse',
        () {
      final chapter = BibleChapter.fromSimpleJson(
        {
          'book': {'id': 'GEN', 'name': 'Genesis'},
          'chapter': {
            'number': 1,
            'content': [
              {'type': 'heading', 'text': 'The Creation'},
              {'type': 'line_break', 'paragraph': 'p'},
              {
                'type': 'verse',
                'number': 1,
                'text': 'In the beginning God created the heavens and the earth.',
              },
              {
                'type': 'verse',
                'number': 2,
                'text': 'Now the earth was formless and void.',
              },
            ],
          },
        },
        translationId: 'BSB',
        bookId: 'GEN',
      );

      expect(chapter.bookId, 'GEN');
      expect(chapter.bookName, 'Genesis');
      expect(chapter.chapterNumber, 1);
      expect(chapter.verses.length, 2);
      expect(chapter.verses[0].verseId, 'GEN_01_01');
      expect(chapter.verses[1].number, 2);
    });
  });

  group('HelloAoBibleApiClient', () {
    test('fetches translations, books, chapter, and complete bundle', () async {
      final dio = Dio(BaseOptions(baseUrl: HelloAoBibleApiClient.baseUrl));
      dio.httpClientAdapter = _StubAdapter((options) async {
        if (options.path == '/available_translations.json') {
          return _jsonResponse({
            'translations': [
              {
                'id': 'BSB',
                'name': 'Berean Standard Bible',
                'englishName': 'Berean Standard Bible',
                'shortName': 'BSB',
                'language': 'eng',
                'languageName': 'English',
                'numberOfBooks': 66,
              },
            ],
          });
        }
        if (options.path == '/BSB/books.json') {
          return _jsonResponse({
            'books': [
              {
                'id': 'GEN',
                'name': 'Genesis',
                'commonName': 'Genesis',
                'shortName': 'Gen',
                'order': 1,
                'numberOfChapters': 50,
              },
            ],
          });
        }
        if (options.path == '/BSB/GEN/1.simple.json') {
          return _jsonResponse({
            'book': {'name': 'Genesis'},
            'chapter': {
              'number': 1,
              'content': [
                {
                  'type': 'verse',
                  'number': 1,
                  'text': 'In the beginning God created the heavens and the earth.',
                },
              ],
            },
          });
        }
        if (options.path == '/BSB/complete.simple.json') {
          return _jsonResponse({
            'books': [
              {
                'id': 'GEN',
                'name': 'Genesis',
                'commonName': 'Genesis',
                'shortName': 'Gen',
                'order': 1,
                'numberOfChapters': 1,
                'chapters': [
                  {
                    'chapter': {
                      'number': 1,
                      'content': [
                        {
                          'type': 'verse',
                          'number': 1,
                          'text': 'In the beginning...',
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          });
        }
        return ResponseBody.fromString('<!doctype html>', 404);
      });

      final client = HelloAoBibleApiClient(dio: dio);

      final translations = await client.fetchAvailableTranslations();
      expect(translations.single.id, 'BSB');

      final books = await client.fetchBooks('BSB');
      expect(books.single.id, 'GEN');

      final chapter = await client.fetchChapter(
        translationId: 'BSB',
        bookId: 'GEN',
        chapterNumber: 1,
      );
      expect(chapter.verses.single.verseId, 'GEN_01_01');

      final progressEvents = <int>[];
      final bundle = await client.downloadCompleteTranslation(
        translationId: 'BSB',
        onReceiveProgress: (received, _) => progressEvents.add(received),
      );
      expect(bundle.books.length, 1);
      expect(bundle.chapters.length, 1);
      expect(bundle.chapters.first.verses.first.text, 'In the beginning...');
      expect(bundle.rawByteSize, greaterThan(0));
      expect(progressEvents, isNotEmpty);
    });

    test('handles HTML non-JSON complete bundle cleanly with BibleApiException',
        () async {
      final dio = Dio(BaseOptions(baseUrl: HelloAoBibleApiClient.baseUrl));
      dio.httpClientAdapter = _StubAdapter((_) async {
        return ResponseBody.fromString('<!doctype html><html>404</html>', 200);
      });

      final client = HelloAoBibleApiClient(dio: dio);
      await expectLater(
        client.downloadCompleteTranslation(translationId: 'rus_fbd'),
        throwsA(isA<BibleApiException>()),
      );
    });
  });
}
