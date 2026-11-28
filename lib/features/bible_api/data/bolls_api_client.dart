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
  static const List<({String id, String en, String ru})> canonicalBooks = [
    (id: 'GEN', en: 'Genesis', ru: 'Бытие'),
    (id: 'EXO', en: 'Exodus', ru: 'Исход'),
    (id: 'LEV', en: 'Leviticus', ru: 'Левит'),
    (id: 'NUM', en: 'Numbers', ru: 'Числа'),
    (id: 'DEU', en: 'Deuteronomy', ru: 'Второзаконие'),
    (id: 'JOS', en: 'Joshua', ru: 'Иисус Навин'),
    (id: 'JDG', en: 'Judges', ru: 'Судьи'),
    (id: 'RUT', en: 'Ruth', ru: 'Руфь'),
    (id: '1SA', en: '1 Samuel', ru: '1 Царств'),
    (id: '2SA', en: '2 Samuel', ru: '2 Царств'),
    (id: '1KI', en: '1 Kings', ru: '3 Царств'),
    (id: '2KI', en: '2 Kings', ru: '4 Царств'),
    (id: '1CH', en: '1 Chronicles', ru: '1 Паралипоменон'),
    (id: '2CH', en: '2 Chronicles', ru: '2 Паралипоменон'),
    (id: 'EZR', en: 'Ezra', ru: 'Ездра'),
    (id: 'NEH', en: 'Nehemiah', ru: 'Неемия'),
    (id: 'EST', en: 'Esther', ru: 'Есфирь'),
    (id: 'JOB', en: 'Job', ru: 'Иов'),
    (id: 'PSA', en: 'Psalms', ru: 'Псалтирь'),
    (id: 'PRO', en: 'Proverbs', ru: 'Притчи'),
    (id: 'ECC', en: 'Ecclesiastes', ru: 'Екклесиаст'),
    (id: 'SNG', en: 'Song of Solomon', ru: 'Песнь Песней'),
    (id: 'ISA', en: 'Isaiah', ru: 'Исаия'),
    (id: 'JER', en: 'Jeremiah', ru: 'Иеремия'),
    (id: 'LAM', en: 'Lamentations', ru: 'Плач Иеремии'),
    (id: 'EZK', en: 'Ezekiel', ru: 'Иезекииль'),
    (id: 'DAN', en: 'Daniel', ru: 'Даниил'),
    (id: 'HOS', en: 'Hosea', ru: 'Осия'),
    (id: 'JOL', en: 'Joel', ru: 'Иоиль'),
    (id: 'AMO', en: 'Amos', ru: 'Амос'),
    (id: 'OBA', en: 'Obadiah', ru: 'Авдий'),
    (id: 'JON', en: 'Jonah', ru: 'Иона'),
    (id: 'MIC', en: 'Micah', ru: 'Михей'),
    (id: 'NAM', en: 'Nahum', ru: 'Наум'),
    (id: 'HAB', en: 'Habakkuk', ru: 'Аввакум'),
    (id: 'ZEP', en: 'Zephaniah', ru: 'Софония'),
    (id: 'HAG', en: 'Haggai', ru: 'Аггей'),
    (id: 'ZEC', en: 'Zechariah', ru: 'Захария'),
    (id: 'MAL', en: 'Malachi', ru: 'Малахия'),
    (id: 'MAT', en: 'Matthew', ru: 'От Матфея'),
    (id: 'MRK', en: 'Mark', ru: 'От Марка'),
    (id: 'LUK', en: 'Luke', ru: 'От Луки'),
    (id: 'JHN', en: 'John', ru: 'От Иоанна'),
    (id: 'ACT', en: 'Acts', ru: 'Деяния'),
    (id: 'ROM', en: 'Romans', ru: 'Римлянам'),
    (id: '1CO', en: '1 Corinthians', ru: '1 Коринфянам'),
    (id: '2CO', en: '2 Corinthians', ru: '2 Коринфянам'),
    (id: 'GAL', en: 'Galatians', ru: 'Галатам'),
    (id: 'EPH', en: 'Ephesians', ru: 'Ефесянам'),
    (id: 'PHP', en: 'Philippians', ru: 'Филиппийцам'),
    (id: 'COL', en: 'Colossians', ru: 'Колоссянам'),
    (id: '1TH', en: '1 Thessalonians', ru: '1 Фессалоникийцам'),
    (id: '2TH', en: '2 Thessalonians', ru: '2 Фессалоникийцам'),
    (id: '1TI', en: '1 Timothy', ru: '1 Тимофею'),
    (id: '2TI', en: '2 Timothy', ru: '2 Тимофею'),
    (id: 'TIT', en: 'Titus', ru: 'Титу'),
    (id: 'PHM', en: 'Philemon', ru: 'Филимону'),
    (id: 'HEB', en: 'Hebrews', ru: 'Евреям'),
    (id: 'JAS', en: 'James', ru: 'Иакова'),
    (id: '1PE', en: '1 Peter', ru: '1 Петра'),
    (id: '2PE', en: '2 Peter', ru: '2 Петра'),
    (id: '1JN', en: '1 John', ru: '1 Иоанна'),
    (id: '2JN', en: '2 John', ru: '2 Иоанна'),
    (id: '3JN', en: '3 John', ru: '3 Иоанна'),
    (id: 'JUD', en: 'Jude', ru: 'Иуды'),
    (id: 'REV', en: 'Revelation', ru: 'Откровение'),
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
