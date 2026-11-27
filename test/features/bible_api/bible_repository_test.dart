import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/features/bible_api/data/bible_repository.dart';
import 'package:bible_game/features/bible_api/data/bolls_api_client.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';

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

ResponseBody _zipResponse(String name, Object data) {
  final jsonBytes = utf8.encode(jsonEncode(data));
  final archive = Archive()
    ..addFile(ArchiveFile(name, jsonBytes.length, jsonBytes));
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
  group('BibleRepository with Bolls 1-File Offline Bundles', () {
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

    test('throws BibleApiException for non-downloaded chapter outside starter seed',
        () async {
      final adapter = _CountingStubAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });

      final dio = Dio(BaseOptions(baseUrl: BollsApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: BollsApiClient(dio: dio),
        database: db,
      );

      expect(
        () => repo.getChapter(
          translationId: 'BSB',
          bookId: 'JHN',
          chapterNumber: 1,
        ),
        throwsA(isA<BibleApiException>()),
      );
      // Must NOT make any per-chapter network requests.
      expect(adapter.requestCount, 0);
    });

    test('downloads 1-file ZIP offline for both languages, aligns verses, and deletes copy',
        () async {
      final adapter = _CountingStubAdapter((options) async {
        if (options.path == '/static/translations/BSB.zip') {
          return _zipResponse('BSB.json', [
            {
              'pk': 1,
              'translation': 'BSB',
              'book': 19,
              'chapter': 23,
              'verse': 1,
              'text': 'The LORD is my shepherd; I shall not want.',
            },
          ]);
        }
        if (options.path == '/static/translations/BTI.zip') {
          return _zipResponse('BTI.json', [
            {
              'pk': 2,
              'translation': 'BTI',
              'book': 19,
              'chapter': 23,
              'verse': 1,
              'text': 'Господь — Пастырь мой; я ни в чём не буду нуждаться.',
            },
          ]);
        }
        throw DioException(requestOptions: options);
      });

      final dio = Dio(BaseOptions(baseUrl: BollsApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: BollsApiClient(dio: dio),
        database: db,
      );

      final bsbMeta = StarterSeed.defaultTranslations.first;
      final btiMeta = StarterSeed.defaultTranslations.last;
      final info = await repo.downloadTranslationOffline(bsbMeta);
      await repo.downloadTranslationOffline(btiMeta);
      expect(info.translationId, 'BSB');
      expect(info.chapterCount, 1);

      final parallel = await repo.getParallelChapter(
        bridgeTranslationId: 'BSB',
        targetTranslationId: 'BTI',
        bookId: 'PSA',
        chapterNumber: 23,
      );
      expect(parallel.bridgeSource, BibleDataSource.offlineDownload);
      expect(parallel.targetSource, BibleDataSource.offlineDownload);
      expect(parallel.verses.single.verseId, 'PSA_23_01');

      await repo.deleteOfflineTranslation('BSB');
      await repo.deleteOfflineTranslation('BTI');
      expect(await repo.getOfflineTranslations(), isEmpty);
    });

    test('falls back to Genesis 1:1-5 starter seed when offline', () async {
      final adapter = _CountingStubAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });
      final dio = Dio(BaseOptions(baseUrl: BollsApiClient.baseUrl))
        ..httpClientAdapter = adapter;
      final repo = BibleRepository(
        apiClient: BollsApiClient(dio: dio),
        database: db,
      );

      final parallel = await repo.getParallelChapter(
        bridgeTranslationId: 'BSB',
        targetTranslationId: 'BTK',
        bookId: 'GEN',
        chapterNumber: 1,
      );

      expect(parallel.bridgeSource, BibleDataSource.starterSeed);
      expect(parallel.targetSource, BibleDataSource.starterSeed);
      expect(parallel.verses.length, 5);
    });
  });
}
