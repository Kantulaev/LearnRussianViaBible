import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/features/bible_api/data/bible_repository.dart';
import 'package:bible_game/features/bible_api/data/hello_ao_api_client.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';

class _CountingStubAdapter implements HttpClientAdapter {
  _CountingStubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  int requestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requestCount++;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object data) {
  final bytes = utf8.encode(jsonEncode(data));
  return ResponseBody.fromBytes(
    bytes,
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      Headers.contentLengthHeader: ['${bytes.length}'],
    },
  );
}

void main() {
  group('BibleRepository Cache, Offline Download & Starter Seed', () {
    late AppDatabase db;

    setUp(() async {
      db = await AppDatabase.open(
        factoryOverride: newDatabaseFactoryMemory(),
        dbName: 'repo_test_${DateTime.now().microsecondsSinceEpoch}.db',
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('streams chapter once, caches locally, and clears cache cleanly',
        () async {
      final adapter = _CountingStubAdapter((options) async {
        if (options.path == '/BSB/JHN/1.simple.json') {
          return _jsonResponse({
            'book': {'name': 'John'},
            'chapter': {
              'number': 1,
              'content': [
                {
                  'type': 'verse',
                  'number': 1,
                  'text': 'In the beginning was the Word.',
                },
              ],
            },
          });
        }
        throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
      });

      final dio = Dio(BaseOptions(baseUrl: HelloAoBibleApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: HelloAoBibleApiClient(dio: dio),
        database: db,
      );

      final first = await repo.getChapter(
        translationId: 'BSB',
        bookId: 'JHN',
        chapterNumber: 1,
      );
      expect(first.source, BibleDataSource.networkStream);
      expect(adapter.requestCount, 1);

      final second = await repo.getChapter(
        translationId: 'BSB',
        bookId: 'JHN',
        chapterNumber: 1,
      );
      expect(second.source, BibleDataSource.cachedStream);
      expect(adapter.requestCount, 1);
      expect(await repo.getStreamCacheSizeBytes(), greaterThan(0));
      expect(await repo.getStreamCacheChapterCount(), 1);

      await repo.clearStreamCache();
      expect(await repo.getStreamCacheSizeBytes(), 0);
      expect(await repo.getStreamCacheChapterCount(), 0);
    });

    test('downloads complete translation offline, aligns verses, and deletes copy',
        () async {
      final adapter = _CountingStubAdapter((options) async {
        if (options.path == '/BSB/complete.simple.json') {
          return _jsonResponse({
            'books': [
              {
                'id': 'PSA',
                'name': 'Psalms',
                'commonName': 'Psalms',
                'shortName': 'Psa',
                'order': 19,
                'numberOfChapters': 150,
                'chapters': [
                  {
                    'chapter': {
                      'number': 23,
                      'content': [
                        {
                          'type': 'verse',
                          'number': 1,
                          'text': 'The LORD is my shepherd; I shall not want.',
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          });
        }
        if (options.path == '/rus_syn/PSA/23.simple.json') {
          return _jsonResponse({
            'book': {'name': 'Псалтирь'},
            'chapter': {
              'number': 23,
              'content': [
                {
                  'type': 'verse',
                  'number': 1,
                  'text': 'Господь — Пастырь мой; я ни в чем не буду нуждаться.',
                },
              ],
            },
          });
        }
        throw DioException(requestOptions: options);
      });

      final dio = Dio(BaseOptions(baseUrl: HelloAoBibleApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: HelloAoBibleApiClient(dio: dio),
        database: db,
      );

      final bsbMeta = StarterSeed.defaultTranslations.first;
      final info = await repo.downloadTranslationOffline(bsbMeta);
      expect(info.translationId, 'BSB');
      expect(info.chapterCount, 1);
      expect(info.sizeBytes, greaterThan(0));

      final offlineList = await repo.getOfflineTranslations();
      expect(offlineList.length, 1);

      final parallel = await repo.getParallelChapter(
        bridgeTranslationId: 'BSB',
        targetTranslationId: 'rus_syn',
        bookId: 'PSA',
        chapterNumber: 23,
      );
      expect(parallel.bridgeSource, BibleDataSource.offlineDownload);
      expect(parallel.targetSource, BibleDataSource.networkStream);
      expect(parallel.verses.single.verseId, 'PSA_23_01');

      await repo.deleteOfflineTranslation('BSB');
      expect(await repo.getOfflineTranslations(), isEmpty);
    });

    test('falls back to tiny Genesis 1:1-5 starter seed when network is unavailable',
        () async {
      final adapter = _CountingStubAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });
      final dio = Dio(BaseOptions(baseUrl: HelloAoBibleApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: HelloAoBibleApiClient(dio: dio),
        database: db,
      );

      final parallel = await repo.getParallelChapter(
        bridgeTranslationId: 'BSB',
        targetTranslationId: 'rus_syn',
        bookId: 'GEN',
        chapterNumber: 1,
      );

      expect(parallel.bridgeSource, BibleDataSource.starterSeed);
      expect(parallel.targetSource, BibleDataSource.starterSeed);
      expect(parallel.verses.length, 5);
      expect(parallel.verses.first.verseId, 'GEN_01_01');
      expect(parallel.verses.first.targetText, contains('В начале'));
    });
  });
}
