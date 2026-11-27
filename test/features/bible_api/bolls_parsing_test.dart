import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/features/bible_api/data/bolls_api_client.dart';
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

ResponseBody _zipJsonResponse(String fileName, Object data) {
  final jsonBytes = utf8.encode(jsonEncode(data));
  final archive = Archive()
    ..addFile(ArchiveFile(fileName, jsonBytes.length, jsonBytes));
  final zipBytes = ZipEncoder().encode(archive);
  return ResponseBody.fromBytes(
    zipBytes,
    200,
    headers: {
      Headers.contentTypeHeader: ['application/zip'],
      Headers.contentLengthHeader: ['${zipBytes.length}'],
    },
  );
}

void main() {
  group('BollsApiClient & Canonical Alignment', () {
    test('maps Bolls book numbers 1..66 to USFM IDs and cleans HTML tags', () {
      expect(BollsApiClient.usfmForBookNumber(1), 'GEN');
      expect(BollsApiClient.usfmForBookNumber(19), 'PSA');
      expect(BollsApiClient.usfmForBookNumber(43), 'JHN');
      expect(BollsApiClient.bookNumberForUsfm('JHN'), 43);

      expect(
        BollsApiClient.cleanVerseText('In the beginning<S>7225</S><br/>God'),
        'In the beginning God',
      );
      expect(BibleVerse.formatVerseId('gen', 1, 1), 'GEN_01_01');
    });

    test('fetches 1 best modern translation per language from languages.json',
        () async {
      final dio = Dio(BaseOptions(baseUrl: BollsApiClient.baseUrl));
      dio.httpClientAdapter = _StubAdapter((options) async {
        if (options.path == '/static/bolls/app/views/languages.json') {
          return _jsonResponse([
            {
              'language': 'English',
              'translations': [
                {'short_name': 'KJV', 'full_name': 'King James', 'updated': 100},
                {'short_name': 'BSB', 'full_name': 'Berean Standard Bible', 'updated': 50},
              ],
            },
            {
              'language': 'Русский',
              'translations': [
                {'short_name': 'SYNOD', 'full_name': 'Синодальный', 'updated': 100},
                {'short_name': 'BTI', 'full_name': 'Новый перевод (BTI)', 'updated': 90},
              ],
            },
          ]);
        }
        return ResponseBody.fromString('Not Found', 404);
      });

      final client = BollsApiClient(dio: dio);
      final list = await client.fetchBestTranslationsPerLanguage();
      expect(list.map((e) => e.id), containsAll(['BSB', 'BTI']));
    });

    test('downloads .zip bundle and falls back to .json when .zip returns 404',
        () async {
      final dio = Dio(BaseOptions(baseUrl: BollsApiClient.baseUrl));
      dio.httpClientAdapter = _StubAdapter((options) async {
        if (options.path == '/static/translations/BSB.zip') {
          return _zipJsonResponse('BSB.json', [
            {
              'pk': 1,
              'translation': 'BSB',
              'book': 1,
              'chapter': 1,
              'verse': 1,
              'text': 'In the beginning God created the heavens and the earth.',
            },
          ]);
        }
        if (options.path == '/static/translations/BTK.zip') {
          return ResponseBody.fromString('Not Found', 404);
        }
        if (options.path == '/static/translations/BTK.json') {
          return _jsonResponse([
            {
              'pk': 2,
              'translation': 'BTK',
              'book': 1,
              'chapter': 1,
              'verse': 1,
              'text': 'В начале сотворил Бог небо и землю.',
            },
          ]);
        }
        return ResponseBody.fromString('Not Found', 404);
      });

      final client = BollsApiClient(dio: dio);
      final bsb = await client.downloadTranslationBundle(translationId: 'BSB');
      expect(bsb.books.single.id, 'GEN');
      expect(bsb.chapters.single.verses.single.verseId, 'GEN_01_01');

      final btk = await client.downloadTranslationBundle(translationId: 'BTK');
      expect(btk.books.single.name, 'Бытие');
      expect(btk.chapters.single.verses.single.text,
          'В начале сотворил Бог небо и землю.');
    });
  });
}
