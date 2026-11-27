import 'package:dio/dio.dart';

import '../../../core/storage/app_database.dart';
import 'bolls_api_client.dart';
import 'models/bible_models.dart';
import 'starter_seed.dart';

/// Repository coordinating offline full-Bible DB (single-file Bolls ZIP/JSON),
/// streamed chapter cache, and minimal Genesis 1:1–5 starter seed fallback.
class BibleRepository {
  BibleRepository({
    required BollsApiClient apiClient,
    required AppDatabase database,
  }) : this._internal(apiClient, database);

  BibleRepository._internal(this._apiClient, this._db);

  final BollsApiClient _apiClient;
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
    final cached = await _db.getBooks(translationId);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    return StarterSeed.defaultBooksFor(translationId);
  }

  /// Resolves a chapter strictly from local JSON storage (no per-chapter API calls):
  /// 1. Full offline translation store (downloaded ZIP -> JSON in Settings)
  /// 2. Minimal Genesis 1:1–5 starter seed fallback so first launch works immediately
  Future<BibleChapter> getChapter({
    required String translationId,
    required String bookId,
    required int chapterNumber,
    String? fallbackBookName,
    CancelToken? cancelToken,
  }) async {
    final normalizedBook = bookId.toUpperCase();

    // 1. Downloaded offline JSON translation.
    final offline = await _db.getOfflineChapter(
      translationId,
      normalizedBook,
      chapterNumber,
    );
    if (offline != null) return offline;

    // 2. Minimal starter seed fallback for Genesis 1:1-5.
    if (normalizedBook == 'GEN' && chapterNumber == 1) {
      final seed = StarterSeed.getGenesisStarterChapter(translationId);
      if (seed != null) return seed;
    }

    throw BibleApiException(
      'Translation $translationId is not downloaded yet. Please download it in Settings.',
    );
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
