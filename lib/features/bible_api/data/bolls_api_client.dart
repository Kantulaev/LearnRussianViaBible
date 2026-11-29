import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'models/bible_models.dart';
import 'starter_seed.dart';

/// Exception thrown by [BollsApiClient] for network or archive/JSON issues.
class BibleApiException implements Exception {
  const BibleApiException(this.message, {this.isCancelled = false});

  final String message;
  final bool isCancelled;

  @override
  String toString() => 'BibleApiException: $message';
}

/// Client for Bolls.life single-file Bible translations (`.zip` / `.json`)
/// providing 1 curated modern translation per language.
class BollsApiClient {
  BollsApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 90),
              ),
            );

  static const String baseUrl = 'https://bolls.life';

  final Dio _dio;

  /// Curated modern translation preference per language keyword.
  static const Map<String, String> _preferredModernByLanguage = {
    'english': 'BSB',
    'russian': 'BTI',
    'русский': 'BTI',
    'ukrainian': 'UMT',
    'українська': 'UMT',
    'spanish': 'NVI',
    'español': 'NVI',
    'french': 'BDS',
    'français': 'BDS',
    'german': 'NLB',
    'deutsch': 'NLB',
    'portuguese': 'NVI',
    'português': 'NVI',
    'italian': 'NR06',
    'italiano': 'NR06',
    'polish': 'UBG',
    'polski': 'UBG',
    'arabic': 'NAV',
    'chinese': 'CUNPS',
    'korean': 'RNKSV',
    'japanese': 'JLB',
    'turkish': 'YTC',
    'dutch': 'NBV',
    'greek': 'NTGT',
    'hebrew': 'WLC',
  };

  /// Standard 66-book USFM IDs indexed by Bolls 1-based book number (1..66).
  static const List<({String id, String en, String ru, int chapters})>
      canonicalBooks = [
    (id: 'GEN', en: 'Genesis', ru: 'Бытие', chapters: 50),
    (id: 'EXO', en: 'Exodus', ru: 'Исход', chapters: 40),
    (id: 'LEV', en: 'Leviticus', ru: 'Левит', chapters: 27),
    (id: 'NUM', en: 'Numbers', ru: 'Числа', chapters: 36),
    (id: 'DEU', en: 'Deuteronomy', ru: 'Второзаконие', chapters: 34),
    (id: 'JOS', en: 'Joshua', ru: 'Иисус Навин', chapters: 24),
    (id: 'JDG', en: 'Judges', ru: 'Судьи', chapters: 21),
    (id: 'RUT', en: 'Ruth', ru: 'Руфь', chapters: 4),
    (id: '1SA', en: '1 Samuel', ru: '1 Царств', chapters: 31),
    (id: '2SA', en: '2 Samuel', ru: '2 Царств', chapters: 24),
    (id: '1KI', en: '1 Kings', ru: '3 Царств', chapters: 22),
    (id: '2KI', en: '2 Kings', ru: '4 Царств', chapters: 25),
    (id: '1CH', en: '1 Chronicles', ru: '1 Паралипоменон', chapters: 29),
    (id: '2CH', en: '2 Chronicles', ru: '2 Паралипоменон', chapters: 36),
    (id: 'EZR', en: 'Ezra', ru: 'Ездра', chapters: 10),
    (id: 'NEH', en: 'Nehemiah', ru: 'Неемия', chapters: 13),
    (id: 'EST', en: 'Esther', ru: 'Есфирь', chapters: 10),
    (id: 'JOB', en: 'Job', ru: 'Иов', chapters: 42),
    (id: 'PSA', en: 'Psalms', ru: 'Псалтирь', chapters: 150),
    (id: 'PRO', en: 'Proverbs', ru: 'Притчи', chapters: 31),
    (id: 'ECC', en: 'Ecclesiastes', ru: 'Екклесиаст', chapters: 12),
    (id: 'SNG', en: 'Song of Solomon', ru: 'Песнь Песней', chapters: 8),
    (id: 'ISA', en: 'Isaiah', ru: 'Исаия', chapters: 66),
    (id: 'JER', en: 'Jeremiah', ru: 'Иеремия', chapters: 52),
    (id: 'LAM', en: 'Lamentations', ru: 'Плач Иеремии', chapters: 5),
    (id: 'EZK', en: 'Ezekiel', ru: 'Иезекииль', chapters: 48),
    (id: 'DAN', en: 'Daniel', ru: 'Даниил', chapters: 12),
    (id: 'HOS', en: 'Hosea', ru: 'Осия', chapters: 14),
    (id: 'JOL', en: 'Joel', ru: 'Иоиль', chapters: 3),
    (id: 'AMO', en: 'Amos', ru: 'Амос', chapters: 9),
    (id: 'OBA', en: 'Obadiah', ru: 'Авдий', chapters: 1),
    (id: 'JON', en: 'Jonah', ru: 'Иона', chapters: 4),
    (id: 'MIC', en: 'Micah', ru: 'Михей', chapters: 7),
    (id: 'NAM', en: 'Nahum', ru: 'Наум', chapters: 3),
    (id: 'HAB', en: 'Habakkuk', ru: 'Аввакум', chapters: 3),
    (id: 'ZEP', en: 'Zephaniah', ru: 'Софония', chapters: 3),
    (id: 'HAG', en: 'Haggai', ru: 'Аггей', chapters: 2),
    (id: 'ZEC', en: 'Zechariah', ru: 'Захария', chapters: 14),
    (id: 'MAL', en: 'Malachi', ru: 'Малахия', chapters: 4),
    (id: 'MAT', en: 'Matthew', ru: 'От Матфея', chapters: 28),
    (id: 'MRK', en: 'Mark', ru: 'От Марка', chapters: 16),
    (id: 'LUK', en: 'Luke', ru: 'От Луки', chapters: 24),
    (id: 'JHN', en: 'John', ru: 'От Иоанна', chapters: 21),
    (id: 'ACT', en: 'Acts', ru: 'Деяния', chapters: 28),
    (id: 'ROM', en: 'Romans', ru: 'Римлянам', chapters: 16),
    (id: '1CO', en: '1 Corinthians', ru: '1 Коринфянам', chapters: 16),
    (id: '2CO', en: '2 Corinthians', ru: '2 Коринфянам', chapters: 13),
    (id: 'GAL', en: 'Galatians', ru: 'Галатам', chapters: 6),
    (id: 'EPH', en: 'Ephesians', ru: 'Ефесянам', chapters: 6),
    (id: 'PHP', en: 'Philippians', ru: 'Филиппийцам', chapters: 4),
    (id: 'COL', en: 'Colossians', ru: 'Колоссянам', chapters: 4),
    (id: '1TH', en: '1 Thessalonians', ru: '1 Фессалоникийцам', chapters: 5),
    (id: '2TH', en: '2 Thessalonians', ru: '2 Фессалоникийцам', chapters: 3),
    (id: '1TI', en: '1 Timothy', ru: '1 Тимофею', chapters: 6),
    (id: '2TI', en: '2 Timothy', ru: '2 Тимофею', chapters: 4),
    (id: 'TIT', en: 'Titus', ru: 'Титу', chapters: 3),
    (id: 'PHM', en: 'Philemon', ru: 'Филимону', chapters: 1),
    (id: 'HEB', en: 'Hebrews', ru: 'Евреям', chapters: 13),
    (id: 'JAS', en: 'James', ru: 'Иакова', chapters: 5),
    (id: '1PE', en: '1 Peter', ru: '1 Петра', chapters: 5),
    (id: '2PE', en: '2 Peter', ru: '2 Петра', chapters: 3),
    (id: '1JN', en: '1 John', ru: '1 Иоанна', chapters: 5),
    (id: '2JN', en: '2 John', ru: '2 Иоанна', chapters: 1),
    (id: '3JN', en: '3 John', ru: '3 Иоанна', chapters: 1),
    (id: 'JUD', en: 'Jude', ru: 'Иуды', chapters: 1),
    (id: 'REV', en: 'Revelation', ru: 'Откровение', chapters: 22),
  ];

  static String usfmForBookNumber(int bookNum) {
    if (bookNum >= 1 && bookNum <= canonicalBooks.length) {
      return canonicalBooks[bookNum - 1].id;
    }
    return 'BK$bookNum';
  }

  static int bookNumberForUsfm(String usfm) {
    final upper = usfm.toUpperCase();
    for (var i = 0; i < canonicalBooks.length; i++) {
      if (canonicalBooks[i].id == upper) return i + 1;
    }
    return 1;
  }

  static String cleanVerseText(String raw) {
    return raw
        .replaceAll(RegExp(r'<S>\d+</S>'), '')
        .replaceAll(RegExp(r'<br\s*/?>',  caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<i>|</i>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<em>|</em>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Fetches Bolls `languages.json` and selects 1 best modern translation per language.
  Future<List<BibleTranslation>> fetchBestTranslationsPerLanguage({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/static/bolls/app/views/languages.json',
        cancelToken: cancelToken,
      );

      final rawList = response.data is String
          ? jsonDecode(response.data as String) as List<dynamic>
          : response.data as List<dynamic>;

      final curated = <BibleTranslation>[];
      final seenIds = <String>{};

      for (final item in rawList) {
        if (item is! Map<String, dynamic>) continue;
        final langLabel = (item['language'] ?? '').toString().trim();
        final translations =
            (item['translations'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .toList();
        if (translations.isEmpty) continue;

        final langLower = langLabel.toLowerCase();
        String? preferredShort;
        for (final entry in _preferredModernByLanguage.entries) {
          if (langLower.contains(entry.key)) {
            preferredShort = entry.value;
            break;
          }
        }

        Map<String, dynamic>? chosen;
        if (preferredShort != null) {
          for (final t in translations) {
            if ((t['short_name'] ?? '').toString().toUpperCase() ==
                preferredShort) {
              chosen = t;
              break;
            }
          }
        }

        if (chosen == null) {
          // Pick newest non-ablated translation for this language.
          final nonAblated =
              translations.where((t) => t['ablated'] != true).toList();
          final pool = nonAblated.isNotEmpty ? nonAblated : translations;
          pool.sort(
            (a, b) => ((b['updated'] as num?) ?? 0)
                .compareTo((a['updated'] as num?) ?? 0),
          );
          chosen = pool.first;
        }

        final id = (chosen['short_name'] ?? '').toString();
        if (id.isEmpty || !seenIds.add(id)) continue;

        final isoLang = _inferIsoCode(langLower, id);
        curated.add(
          BibleTranslation(
            id: id,
            name: (chosen['full_name'] ?? id).toString(),
            englishName: (chosen['full_name'] ?? id).toString(),
            shortName: id,
            language: isoLang,
            languageName: langLabel,
            languageEnglishName: langLabel,
            textDirection: (chosen['dir'] ?? 'ltr').toString(),
            numberOfBooks: 66,
            totalNumberOfChapters: 1189,
            totalNumberOfVerses: 31102,
            simpleCompleteTranslationApiLink:
                '/static/translations/$id.zip',
          ),
        );
      }

      // Ensure BSB and BTK are always present at the top.
      for (final seed in StarterSeed.defaultTranslations.reversed) {
        if (!seenIds.contains(seed.id)) {
          curated.insert(0, seed);
        }
      }

      return curated;
    } on DioException catch (e) {
      throw _mapDioError(e, 'Failed to fetch Bolls language catalog');
    }
  }

  /// Fetches a single chapter from Bolls API (`/get-text/{id}/{book}/{chapter}/`).
  Future<BibleChapter> fetchChapter({
    required String translationId,
    required String bookId,
    required int chapterNumber,
    CancelToken? cancelToken,
  }) async {
    final normalizedBook = bookId.toUpperCase();
    final bookNum = bookNumberForUsfm(normalizedBook);
    final upperId = translationId.toUpperCase();
    final isRus = upperId == 'BTI' ||
        upperId == 'BTK' ||
        upperId == 'SYNOD' ||
        upperId == 'NRT' ||
        upperId == 'CARS' ||
        translationId.toLowerCase().startsWith('rus');
    final meta = bookNum >= 1 && bookNum <= canonicalBooks.length
        ? canonicalBooks[bookNum - 1]
        : null;
    final bookName = isRus ? (meta?.ru ?? normalizedBook) : (meta?.en ?? normalizedBook);

    try {
      final resp = await _dio.get<dynamic>(
        '/get-text/$translationId/$bookNum/$chapterNumber/',
        cancelToken: cancelToken,
      );
      final rawList = resp.data is String
          ? jsonDecode(resp.data as String) as List<dynamic>
          : resp.data as List<dynamic>;

      final verses = <BibleVerse>[];
      for (final raw in rawList) {
        if (raw is! Map<String, dynamic>) continue;
        final verseNum = (raw['verse'] as num?)?.toInt();
        final text = cleanVerseText((raw['text'] ?? '').toString());
        if (verseNum == null || text.isEmpty) continue;
        verses.add(
          BibleVerse(
            bookId: normalizedBook,
            chapterNumber: chapterNumber,
            number: verseNum,
            text: text,
          ),
        );
      }
      verses.sort((a, b) => a.number.compareTo(b.number));
      return BibleChapter(
        translationId: translationId,
        bookId: normalizedBook,
        bookName: bookName,
        chapterNumber: chapterNumber,
        verses: verses,
        source: BibleDataSource.cachedStream,
      );
    } on DioException catch (e) {
      throw _mapDioError(
        e,
        'Failed to fetch $translationId $normalizedBook $chapterNumber',
      );
    }
  }

  /// Parses raw Bolls `.zip` or `.json` bytes into [CompleteTranslationBundle].
  static Future<CompleteTranslationBundle> parseTranslationBytes({
    required String translationId,
    required List<int> bytes,
    required bool isZip,
  }) {
    if (kIsWeb) {
      return Future.value(
        _parseBollsBundleInIsolate((
          translationId: translationId,
          bytes: bytes,
          isZip: isZip,
        )),
      );
    }
    return compute(_parseBollsBundleInIsolate, (
      translationId: translationId,
      bytes: bytes,
      isZip: isZip,
    ));
  }

  /// Downloads a single `.zip` (or `.json` fallback) translation bundle from
  /// `https://bolls.life/static/translations/{id}.zip` and parses it in an isolate.
  Future<CompleteTranslationBundle> downloadTranslationBundle({
    required String translationId,
    void Function(int receivedBytes, int totalBytes)? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final zipResp = await _dio.get<List<int>>(
        '/static/translations/$translationId.zip',
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 4),
        ),
      );
      final bytes = zipResp.data;
      if (bytes == null || bytes.isEmpty) {
        throw BibleApiException('Empty archive for $translationId.');
      }
      return await compute(_parseBollsBundleInIsolate, (
        translationId: translationId,
        bytes: bytes,
        isZip: true,
      ));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw const BibleApiException('Download cancelled.', isCancelled: true);
      }
      if (e.response?.statusCode == 404) {
        // Fallback to raw .json if .zip is not available.
        try {
          final jsonResp = await _dio.get<List<int>>(
            '/static/translations/$translationId.json',
            cancelToken: cancelToken,
            onReceiveProgress: onReceiveProgress,
            options: Options(
              responseType: ResponseType.bytes,
              receiveTimeout: const Duration(minutes: 4),
            ),
          );
          final bytes = jsonResp.data;
          if (bytes == null || bytes.isEmpty) {
            throw BibleApiException('Empty JSON for $translationId.');
          }
          return await compute(_parseBollsBundleInIsolate, (
            translationId: translationId,
            bytes: bytes,
            isZip: false,
          ));
        } on DioException catch (e2) {
          throw _mapDioError(e2, 'Translation $translationId not found');
        }
      }
      throw _mapDioError(e, 'Failed to download $translationId');
    }
  }

  String _inferIsoCode(String langLower, String id) {
    if (id == 'BTI' ||
        id == 'BTK' ||
        langLower.contains('русск') ||
        langLower.contains('russian')) {
      return 'rus';
    }
    if (langLower.contains('english')) return 'eng';
    if (langLower.contains('ukrainian') || langLower.contains('україн')) return 'ukr';
    if (langLower.contains('spanish') || langLower.contains('español')) return 'spa';
    if (langLower.contains('french') || langLower.contains('français')) return 'fra';
    if (langLower.contains('german') || langLower.contains('deutsch')) return 'deu';
    if (langLower.contains('portuguese') || langLower.contains('português')) return 'por';
    if (langLower.contains('italian')) return 'ita';
    if (langLower.contains('polish')) return 'pol';
    if (langLower.contains('arabic')) return 'ara';
    if (langLower.contains('chinese')) return 'zho';
    if (langLower.contains('korean')) return 'kor';
    if (langLower.contains('japanese')) return 'jpn';
    if (langLower.contains('greek')) return 'ell';
    if (langLower.contains('hebrew')) return 'heb';
    return id.toLowerCase();
  }

  BibleApiException _mapDioError(DioException e, String fallbackMessage) {
    if (CancelToken.isCancel(e)) {
      return const BibleApiException('Download cancelled.', isCancelled: true);
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const BibleApiException(
        'Network unavailable or timed out. Check your internet connection.',
      );
    }
    return BibleApiException('$fallbackMessage: ${e.message ?? e.type.name}');
  }
}

CompleteTranslationBundle _parseBollsBundleInIsolate(
  ({String translationId, List<int> bytes, bool isZip}) input,
) {
  List<int> jsonBytes = input.bytes;
  if (input.isZip) {
    final archive = ZipDecoder().decodeBytes(input.bytes);
    if (archive.files.isEmpty) {
      throw BibleApiException('Empty zip archive for ${input.translationId}.');
    }
    final entry = archive.files.firstWhere(
      (f) => f.name.toLowerCase().endsWith('.json'),
      orElse: () => archive.files.first,
    );
    jsonBytes = entry.content;
  }

  final decoded = jsonDecode(utf8.decode(jsonBytes));
  if (decoded is! List<dynamic>) {
    throw BibleApiException(
      'Invalid Bolls translation JSON for ${input.translationId}.',
    );
  }

  final isRus = input.translationId == 'BTI' ||
      input.translationId == 'BTK' ||
      input.translationId.toLowerCase().startsWith('rus');

  // Group verses by (bookNum, chapterNum)
  final chaptersByBook = <int, Map<int, List<BibleVerse>>>{};

  for (final raw in decoded) {
    if (raw is! Map<String, dynamic>) continue;
    final bookNum = (raw['book'] as num?)?.toInt();
    final chapterNum = (raw['chapter'] as num?)?.toInt();
    final verseNum = (raw['verse'] as num?)?.toInt();
    final rawText = (raw['text'] ?? '').toString();
    if (bookNum == null || chapterNum == null || verseNum == null) continue;

    final cleaned = BollsApiClient.cleanVerseText(rawText);
    if (cleaned.isEmpty) continue;

    final usfm = BollsApiClient.usfmForBookNumber(bookNum);
    chaptersByBook
        .putIfAbsent(bookNum, () => {})
        .putIfAbsent(chapterNum, () => [])
        .add(
          BibleVerse(
            bookId: usfm,
            chapterNumber: chapterNum,
            number: verseNum,
            text: cleaned,
          ),
        );
  }

  final books = <BibleBook>[];
  final chapters = <BibleChapter>[];

  final sortedBookNums = chaptersByBook.keys.toList()..sort();
  for (final bookNum in sortedBookNums) {
    final chMap = chaptersByBook[bookNum]!;
    final usfm = BollsApiClient.usfmForBookNumber(bookNum);
    final meta = bookNum >= 1 && bookNum <= BollsApiClient.canonicalBooks.length
        ? BollsApiClient.canonicalBooks[bookNum - 1]
        : null;
    final bookName = isRus ? (meta?.ru ?? usfm) : (meta?.en ?? usfm);

    var verseCount = 0;
    final sortedChNums = chMap.keys.toList()..sort();
    for (final chNum in sortedChNums) {
      final vList = chMap[chNum]!..sort((a, b) => a.number.compareTo(b.number));
      verseCount += vList.length;
      chapters.add(
        BibleChapter(
          translationId: input.translationId,
          bookId: usfm,
          bookName: bookName,
          chapterNumber: chNum,
          verses: vList,
          source: BibleDataSource.offlineDownload,
        ),
      );
    }

    books.add(
      BibleBook(
        id: usfm,
        translationId: input.translationId,
        name: bookName,
        commonName: bookName,
        shortName: usfm,
        order: bookNum,
        numberOfChapters: sortedChNums.isEmpty ? 1 : sortedChNums.last,
        totalNumberOfVerses: verseCount,
      ),
    );
  }

  return CompleteTranslationBundle(
    translationId: input.translationId,
    books: books,
    chapters: chapters,
    rawByteSize: input.bytes.length,
  );
}
