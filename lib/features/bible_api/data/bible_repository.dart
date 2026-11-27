import 'package:dio/dio.dart';

import '../../../core/storage/app_database.dart';
import 'hello_ao_api_client.dart';
import 'models/bible_models.dart';
import 'starter_seed.dart';

/// Repository coordinating offline full-Bible DB, streamed chapter cache,
/// live HelloAO API streaming, and minimal starter seed fallback.
class BibleRepository {
  BibleRepository({
    required HelloAoBibleApiClient apiClient,
    required AppDatabase database,
  }) : this._internal(apiClient, database);

  BibleRepository._internal(this._apiClient, this._db);

  final HelloAoBibleApiClient _apiClient;
  final AppDatabase _db;

  static const Duration _catalogTtl = Duration(days: 7);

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
      final fetched = await _apiClient.fetchAvailableTranslations(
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
    if (!forceRefresh) {
      final cached = await _db.getBooks(translationId);
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
    }

    try {
      final books = await _apiClient.fetchBooks(
        translationId,
        cancelToken: cancelToken,
      );
      if (books.isNotEmpty) {
        await _db.saveBooks(translationId, books);
        return books;
      }
    } catch (_) {
      final cached = await _db.getBooks(translationId);
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
    }

    return StarterSeed.defaultBooksFor(translationId);
  }

  /// Resolves a chapter using:
  /// 1. Full offline translation store
  /// 2. Streamed chapter local cache
  /// 3. Live HelloAO API (and caches locally)
  /// 4. Minimal Genesis 1:1–5 offline starter seed on first launch without network
  Future<BibleChapter> getChapter({
    required String translationId,
    required String bookId,
    required int chapterNumber,
    String? fallbackBookName,
    CancelToken? cancelToken,
  }) async {
    final normalizedBook = bookId.toUpperCase();

    final offline = await _db.getOfflineChapter(
      translationId,
      normalizedBook,
      chapterNumber,
    );
    if (offline != null) return offline;

    final cached = await _db.getStreamedChapter(
      translationId,
      normalizedBook,
      chapterNumber,
    );
    if (cached != null) return cached;

    try {
      final fetched = await _apiClient.fetchChapter(
        translationId: translationId,
        bookId: normalizedBook,
        chapterNumber: chapterNumber,
        fallbackBookName: fallbackBookName,
        cancelToken: cancelToken,
      );
      if (fetched.verses.isNotEmpty) {
        await _db.saveStreamedChapter(fetched);
      }
      return fetched;
    } catch (error) {
      if (normalizedBook == 'GEN' && chapterNumber == 1) {
        final seed = StarterSeed.getGenesisStarterChapter(translationId);
        if (seed != null) return seed;
      }
      rethrow;
    }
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

  Future<DownloadedTranslationInfo> downloadTranslationOffline(
    BibleTranslation translation, {
    void Function(double progress, int receivedBytes, int totalBytes)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final bundle = await _apiClient.downloadCompleteTranslation(
      translationId: translation.id,
      apiLink: translation.simpleCompleteTranslationApiLink,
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
