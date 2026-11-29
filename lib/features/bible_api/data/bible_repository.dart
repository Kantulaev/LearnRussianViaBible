import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../../../core/storage/app_database.dart';
import 'bolls_api_client.dart';
import 'models/bible_models.dart';
import 'starter_seed.dart';

/// Repository coordinating bundled local JSON Bibles (`assets/bible/BTI.zip` &
/// `assets/bible/BSB.zip`), downloaded offline translations, and live chapter
/// streaming + caching with zero hardcoded fallback verses.
class BibleRepository {
  BibleRepository({
    required BollsApiClient apiClient,
    required AppDatabase database,
  }) : this._internal(apiClient, database);

  BibleRepository._internal(this._apiClient, this._db);

  final BollsApiClient _apiClient;
  final AppDatabase _db;

  static const Duration _catalogTtl = Duration(days: 7);
  static const Map<String, String> _bundledAssetByTranslationId = {
    'BTI': 'assets/bible/BTI.zip',
    'BSB': 'assets/bible/BSB.zip',
  };

  final Map<String, CompleteTranslationBundle> _bundledBundles = {};
  final Map<String, Future<CompleteTranslationBundle?>> _bundleLoads = {};
  final Map<String, BibleChapter> _memoryChapters = {};
  final math.Random _random = math.Random();

  Future<CompleteTranslationBundle?> _ensureBundledLoaded(
    String translationId,
  ) async {
    final upper = translationId.toUpperCase();
    final assetPath = _bundledAssetByTranslationId[upper];
    if (assetPath == null) return null;

    final existing = _bundledBundles[upper];
    if (existing != null) return existing;

    final inflight = _bundleLoads[upper];
    if (inflight != null) return inflight;

    final future = () async {
      try {
        final data = await rootBundle.load(assetPath);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final bundle = await BollsApiClient.parseTranslationBytes(
          translationId: translationId,
          bytes: bytes,
          isZip: true,
        );
        _bundledBundles[upper] = bundle;
        for (final ch in bundle.chapters) {
          _memoryChapters[AppDatabase.chapterKey(
            translationId,
            ch.bookId,
            ch.chapterNumber,
          )] = ch;
        }
        return bundle;
      } catch (_) {
        return null;
      } finally {
        _bundleLoads.remove(upper);
      }
    }();

    _bundleLoads[upper] = future;
    return future;
  }

  Future<List<BibleTranslation>> getAvailableTranslations({
    bool forceRefresh = false,
    CancelToken? cancelToken,
  }) async {
    final cached = await _db.getCatalogTranslations();
    final isFresh = cached != null &&
        cached.translations.isNotEmpty &&
        cached.cachedAt != null &&
        DateTime.now().toUtc().difference(cached.cachedAt!) < _catalogTtl;

    if (!forceRefresh && isFresh) {
      return cached.translations;
    }

    try {
      final fetched = await _apiClient.fetchBestTranslationsPerLanguage(
        cancelToken: cancelToken,
      );
      if (fetched.isNotEmpty) {
        await _db.saveCatalogTranslations(fetched);
        return fetched;
      }
    } catch (_) {
      if (cached != null && cached.translations.isNotEmpty) {
        return cached.translations;
      }
    }

    return cached?.translations.isNotEmpty == true
        ? cached!.translations
        : StarterSeed.defaultTranslations;
  }

  Future<List<BibleBook>> getBooks(
    String translationId, {
    bool forceRefresh = false,
    CancelToken? cancelToken,
  }) async {
    final bundled = await _ensureBundledLoaded(translationId);
    if (bundled != null && bundled.books.isNotEmpty) {
      return bundled.books;
    }

    final cached = await _db.getBooks(translationId);
    if (cached != null && cached.length >= 60) {
      return cached;
    }
    return StarterSeed.defaultBooksFor(translationId);
  }

  /// Resolves a chapter strictly from local bundled/offline JSON or live Bolls
  /// chapter JSON streaming (zero hardcoded fallback verses):
  /// 1. In-memory bundled/session cache
  /// 2. Bundled `assets/bible/BTI.zip` / `BSB.zip`
  /// 3. Downloaded full offline translation store
  /// 4. Streamed chapter cache -> live Bolls `/get-text/` JSON API
  Future<BibleChapter> getChapter({
    required String translationId,
    required String bookId,
    required int chapterNumber,
    String? fallbackBookName,
    CancelToken? cancelToken,
  }) async {
    final normalizedBook = bookId.toUpperCase();
    final memKey =
        AppDatabase.chapterKey(translationId, normalizedBook, chapterNumber);

    final memHit = _memoryChapters[memKey];
    if (memHit != null) return memHit;

    // Load bundled full Bible JSON if this is BTI or BSB.
    await _ensureBundledLoaded(translationId);
    final afterBundle = _memoryChapters[memKey];
    if (afterBundle != null) return afterBundle;

    // Downloaded offline JSON translation.
    try {
      final offline = await _db.getOfflineChapter(
        translationId,
        normalizedBook,
        chapterNumber,
      );
      if (offline != null) {
        _memoryChapters[memKey] = offline;
        return offline;
      }
    } catch (_) {}

    // Streamed chapter cache.
    try {
      final streamed = await _db.getStreamedChapter(
        translationId,
        normalizedBook,
        chapterNumber,
      );
      if (streamed != null) {
        _memoryChapters[memKey] = streamed;
        return streamed;
      }
    } catch (_) {}

    // Live fetch from Bolls API for any non-bundled language / translation.
    final fetched = await _apiClient.fetchChapter(
      translationId: translationId,
      bookId: normalizedBook,
      chapterNumber: chapterNumber,
      cancelToken: cancelToken,
    );
    _memoryChapters[memKey] = fetched;
    try {
      await _db.saveStreamedChapter(fetched);
    } catch (_) {}
    return fetched;
  }

  /// Fetches bridge and target chapters concurrently and aligns every verse
  /// using canonical `BOOK_CH_VS` IDs.
  Future<ParallelChapterData> getParallelChapter({
    required String bridgeTranslationId,
    required String targetTranslationId,
    required String bookId,
    required int chapterNumber,
    CancelToken? cancelToken,
  }) async {
    final results = await Future.wait([
      getChapter(
        translationId: bridgeTranslationId,
        bookId: bookId,
        chapterNumber: chapterNumber,
        cancelToken: cancelToken,
      ),
      getChapter(
        translationId: targetTranslationId,
        bookId: bookId,
        chapterNumber: chapterNumber,
        cancelToken: cancelToken,
      ),
    ]);

    final bridge = results[0];
    final target = results[1];

    final targetByVerseId = <String, BibleVerse>{
      for (final verse in target.verses) verse.verseId: verse,
    };

    final pairs = <ParallelVersePair>[];
    for (final bVerse in bridge.verses) {
      final tVerse = targetByVerseId[bVerse.verseId];
      if (tVerse != null) {
        pairs.add(
          ParallelVersePair(
            verseId: bVerse.verseId,
            bookId: bVerse.bookId,
            chapterNumber: bVerse.chapterNumber,
            verseNumber: bVerse.number,
            bridgeText: bVerse.text,
            targetText: tVerse.text,
          ),
        );
      }
    }

    return ParallelChapterData(
      bookId: bookId.toUpperCase(),
      chapterNumber: chapterNumber,
      bridgeTranslationId: bridgeTranslationId,
      targetTranslationId: targetTranslationId,
      bridgeBookName: bridge.bookName,
      targetBookName: target.bookName,
      verses: pairs,
      bridgeSource: bridge.source,
      targetSource: target.source,
    );
  }

  /// Picks a true random verse across the entire bundled/loaded 66-book Bible
  /// (1,189 chapters, 31,000+ verses).
  Future<ParallelVersePair?> getRandomParallelVerse({
    String bridgeTranslationId = 'BSB',
    String targetTranslationId = 'BTI',
  }) async {
    final bti = await _ensureBundledLoaded(targetTranslationId);
    final chapters = bti?.chapters;
    if (chapters != null && chapters.isNotEmpty) {
      for (var attempt = 0; attempt < 8; attempt++) {
        final randomCh = chapters[_random.nextInt(chapters.length)];
        if (randomCh.verses.isEmpty) continue;
        final randomVerse =
            randomCh.verses[_random.nextInt(randomCh.verses.length)];
        try {
          final parallel = await getParallelChapter(
            bridgeTranslationId: bridgeTranslationId,
            targetTranslationId: targetTranslationId,
            bookId: randomCh.bookId,
            chapterNumber: randomCh.chapterNumber,
          );
          for (final p in parallel.verses) {
            if (p.verseNumber == randomVerse.number) {
              return p;
            }
          }
        } catch (_) {}
      }
    }

    // Fallback using canonical books + live chapter fetch if non-bundled pair.
    final bookMeta = BollsApiClient.canonicalBooks[
        _random.nextInt(BollsApiClient.canonicalBooks.length)];
    final chNum = 1 + _random.nextInt(bookMeta.chapters);
    final parallel = await getParallelChapter(
      bridgeTranslationId: bridgeTranslationId,
      targetTranslationId: targetTranslationId,
      bookId: bookMeta.id,
      chapterNumber: chNum,
    );
    if (parallel.verses.isEmpty) return null;
    return parallel.verses[_random.nextInt(parallel.verses.length)];
  }

  Future<DownloadedTranslationInfo> downloadTranslationOffline(
    BibleTranslation translation, {
    void Function(double progress, int receivedBytes, int totalBytes)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final bundle = await _apiClient.downloadTranslationBundle(
      translationId: translation.id,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (onProgress == null) return;
        final ratio = total > 0 ? (received / total).clamp(0.0, 1.0) : -1.0;
        onProgress(ratio, received, total);
      },
    );

    final info = DownloadedTranslationInfo(
      translationId: translation.id,
      name: translation.name,
      languageName: translation.languageName,
      sizeBytes: bundle.rawByteSize,
      bookCount: bundle.books.length,
      chapterCount: bundle.chapters.length,
      downloadedAtIso: DateTime.now().toUtc().toIso8601String(),
      licenseNotice: translation.licenseNotice,
      licenseUrl: translation.licenseUrl,
    );

    await _db.saveOfflineTranslation(
      info: info,
      books: bundle.books,
      chapters: bundle.chapters,
    );

    return info;
  }

  Future<List<DownloadedTranslationInfo>> getOfflineTranslations() =>
      _db.getAllOfflineTranslations();

  Future<void> deleteOfflineTranslation(String translationId) =>
      _db.deleteOfflineTranslation(translationId);

  Future<int> getStreamCacheSizeBytes() => _db.getStreamCacheSizeBytes();

  Future<int> getStreamCacheChapterCount() => _db.getStreamCacheChapterCount();

  Future<void> clearStreamCache() => _db.clearStreamCache();
}
