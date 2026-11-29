import 'dart:convert';

import 'package:sembast/sembast.dart';

import '../../features/bible_api/data/models/bible_models.dart';
import 'database_factory_provider.dart';

/// Cross-platform local Sembast database wrapper storing:
/// - HelloAO catalog & book lists
/// - Streamed chapter cache
/// - Full offline translations
/// - User progression & Mistake Bank
class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static const String _dbName = 'scripture_lingo.db';

  final _catalogStore = stringMapStoreFactory.store('catalog');
  final _streamedChapterStore = stringMapStoreFactory.store('streamed_chapters');
  final _offlineChapterStore = stringMapStoreFactory.store('offline_chapters');
  final _offlineMetaStore = stringMapStoreFactory.store('offline_translations');
  final _progressStore = stringMapStoreFactory.store('user_progress');

  static Future<AppDatabase> open({
    DatabaseFactory? factoryOverride,
    String dbName = _dbName,
  }) async {
    final db = factoryOverride != null
        ? await factoryOverride.openDatabase(dbName)
        : await openAppSembastDatabase(dbName);
    return AppDatabase._(db);
  }

  Future<void> close() => _db.close();

  static String chapterKey(String translationId, String bookId, int chapter) =>
      '${translationId}_${bookId.toUpperCase()}_$chapter';

  // --- Catalog & Books ---

  Future<void> saveCatalogTranslations(
    List<BibleTranslation> translations,
  ) async {
    await _catalogStore.record('available_translations').put(_db, {
      'cachedAt': DateTime.now().toUtc().toIso8601String(),
      'translations': translations.map((t) => t.toJson()).toList(),
    });
  }

  Future<({List<BibleTranslation> translations, DateTime? cachedAt})?>
      getCatalogTranslations() async {
    final raw = await _catalogStore.record('available_translations').get(_db);
    if (raw == null) return null;
    final list = raw['translations'] as List<dynamic>? ?? const [];
    final translations = list
        .whereType<Map<String, dynamic>>()
        .map(BibleTranslation.fromJson)
        .toList();
    final cachedAtStr = raw['cachedAt'] as String?;
    return (
      translations: translations,
      cachedAt: cachedAtStr != null ? DateTime.tryParse(cachedAtStr) : null,
    );
  }

  Future<void> saveBooks(String translationId, List<BibleBook> books) async {
    await _catalogStore.record('books_$translationId').put(_db, {
      'translationId': translationId,
      'cachedAt': DateTime.now().toUtc().toIso8601String(),
      'books': books.map((b) => b.toJson()).toList(),
    });
  }

  Future<List<BibleBook>?> getBooks(String translationId) async {
    final raw = await _catalogStore.record('books_$translationId').get(_db);
    if (raw == null) return null;
    final list = raw['books'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (b) => BibleBook.fromJson(
            b,
            fallbackTranslationId: translationId,
          ),
        )
        .toList();
  }

  // --- Streamed Chapter Cache ---

  Future<void> saveStreamedChapter(BibleChapter chapter) async {
    final key = chapterKey(
      chapter.translationId,
      chapter.bookId,
      chapter.chapterNumber,
    );
    final payload = chapter.toStorageJson();
    final sizeBytes = utf8.encode(jsonEncode(payload)).length;
    await _streamedChapterStore.record(key).put(_db, {
      ...payload,
      'sizeBytes': sizeBytes,
      'cachedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<BibleChapter?> getStreamedChapter(
    String translationId,
    String bookId,
    int chapterNumber,
  ) async {
    final key = chapterKey(translationId, bookId, chapterNumber);
    final raw = await _streamedChapterStore.record(key).get(_db);
    if (raw == null) return null;
    return BibleChapter.fromStorageJson(
      raw,
      source: BibleDataSource.cachedStream,
    );
  }

  Future<int> getStreamCacheSizeBytes() async {
    final snapshots = await _streamedChapterStore.find(_db);
    var total = 0;
    for (final snap in snapshots) {
      total += (snap.value['sizeBytes'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  Future<int> getStreamCacheChapterCount() => _streamedChapterStore.count(_db);

  Future<void> clearStreamCache() async {
    await _streamedChapterStore.delete(_db);
  }

  // --- Full Offline Translations ---

  Future<void> saveOfflineTranslation({
    required DownloadedTranslationInfo info,
    required List<BibleBook> books,
    required List<BibleChapter> chapters,
  }) async {
    await _db.transaction((txn) async {
      await _catalogStore.record('books_${info.translationId}').put(txn, {
        'translationId': info.translationId,
        'cachedAt': DateTime.now().toUtc().toIso8601String(),
        'books': books.map((b) => b.toJson()).toList(),
      });

      await _offlineChapterStore.delete(
        txn,
        finder: Finder(
          filter: Filter.equals('translationId', info.translationId),
        ),
      );

      await _streamedChapterStore.delete(
        txn,
        finder: Finder(
          filter: Filter.equals('translationId', info.translationId),
        ),
      );
    });

    // Chunked writes prevent IndexedDB transaction timeouts on iOS Safari.
    const chunkSize = 120;
    for (var i = 0; i < chapters.length; i += chunkSize) {
      final end = (i + chunkSize < chapters.length) ? i + chunkSize : chapters.length;
      await _db.transaction((txn) async {
        for (var j = i; j < end; j++) {
          final ch = chapters[j];
          final key = chapterKey(ch.translationId, ch.bookId, ch.chapterNumber);
          await _offlineChapterStore.record(key).put(txn, ch.toStorageJson());
        }
      });
    }

    await _offlineMetaStore.record(info.translationId).put(_db, info.toJson());
  }

  Future<BibleChapter?> getOfflineChapter(
    String translationId,
    String bookId,
    int chapterNumber,
  ) async {
    final key = chapterKey(translationId, bookId, chapterNumber);
    final raw = await _offlineChapterStore.record(key).get(_db);
    if (raw == null) return null;
    return BibleChapter.fromStorageJson(
      raw,
      source: BibleDataSource.offlineDownload,
    );
  }

  Future<List<BibleChapter>> getAllOfflineChapters(String translationId) async {
    final snapshots = await _offlineChapterStore.find(
      _db,
      finder: Finder(
        filter: Filter.equals('translationId', translationId),
      ),
    );
    return snapshots
        .map(
          (s) => BibleChapter.fromStorageJson(
            s.value,
            source: BibleDataSource.offlineDownload,
          ),
        )
        .toList(growable: false);
  }

  Future<List<DownloadedTranslationInfo>> getAllOfflineTranslations() async {
    final snapshots = await _offlineMetaStore.find(
      _db,
      finder: Finder(sortOrders: [SortOrder('name')]),
    );
    return snapshots
        .map((s) => DownloadedTranslationInfo.fromJson(s.value))
        .toList();
  }

  Future<bool> isTranslationOffline(String translationId) async {
    return (await _offlineMetaStore.record(translationId).get(_db)) != null;
  }

  Future<void> deleteOfflineTranslation(String translationId) async {
    await _db.transaction((txn) async {
      await _offlineChapterStore.delete(
        txn,
        finder: Finder(
          filter: Filter.equals('translationId', translationId),
        ),
      );
      await _offlineMetaStore.record(translationId).delete(txn);
    });
  }

  // --- User Progression Store ---

  Future<void> saveProgressJson(String key, Map<String, dynamic> data) async {
    await _progressStore.record(key).put(_db, data);
  }

  Future<Map<String, dynamic>?> getProgressJson(String key) async {
    return _progressStore.record(key).get(_db);
  }
}
