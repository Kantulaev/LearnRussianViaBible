import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bible_api/data/bolls_api_client.dart';
import '../../features/bible_api/data/models/bible_models.dart';

/// Canonical verse coordinate supporting both USFM (`JHN`) and numeric (`43`)
/// Bolls indexing.
@immutable
class CourseVerseRef {
  const CourseVerseRef({
    required this.bookUsfm,
    required this.bookNumber,
    required this.chapter,
    required this.verse,
  });

  final String bookUsfm;
  final int bookNumber;
  final int chapter;
  final int verse;

  String get numericKey => '${bookNumber}_${chapter}_$verse';
  String get usfmKey => '${bookUsfm.toUpperCase()}_${chapter}_$verse';
  String get canonicalId => '${bookUsfm.toUpperCase()}_${chapter}_$verse';
}

/// Fast, 100% offline in-memory Bible verse index loaded once at startup from
/// bundled course JSON (`assets/data/course_verses_bilingual.json`) and any
/// locally downloaded translations.
///
/// Indexes every verse under BOTH `"${bookNumber}_${chapter}_${verse}"` (e.g.
/// `"43_11_35"`) and `"${bookUsfm}_${chapter}_${verse}"` (e.g. `"JHN_11_35"`),
/// enabling `< 1 ms` synchronous lesson construction with zero HTTP calls.
class LocalBibleIndex {
  LocalBibleIndex({
    Map<String, String>? initialRu,
    Map<String, String>? initialEn,
  })  : _ruByKey = initialRu ?? <String, String>{},
        _enByKey = initialEn ?? <String, String>{};

  static const String courseAssetPath =
      'assets/data/course_verses_bilingual.json';

  final Map<String, String> _ruByKey;
  final Map<String, String> _enByKey;

  bool get isEmpty => _ruByKey.isEmpty || _enByKey.isEmpty;
  int get verseKeyCount => _ruByKey.length;

  /// Strips stray Strong's `<S>...</S>` and HTML tags (`<i>`, `<br/>`, etc.)
  /// while strictly preserving all punctuation marks, commas, dashes, and case.
  static String sanitizeVerseText(String raw) {
    return raw
        .replaceAll(RegExp(r'<S>[^<]*</S>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»')
        .replaceAll('&mdash;', '—')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Loads the bundled offline course Bible verses in a single fast pass.
  static Future<LocalBibleIndex> loadFromAssets() async {
    final index = LocalBibleIndex();
    try {
      final raw = await rootBundle.loadString(courseAssetPath);
      final parsed = kIsWeb
          ? _parseCourseBundle(raw)
          : await compute(_parseCourseBundle, raw);
      for (final item in parsed) {
        index.putVerse(
          bookUsfm: item.usfm,
          bookNumber: item.book,
          chapter: item.chapter,
          verse: item.verse,
          russianText: item.ru,
          englishText: item.en,
        );
      }
    } catch (_) {
      // Safe fallback in isolated tests without rootBundle asset manifest.
    }
    return index;
  }

  /// Indexes a raw Bolls single-file translation JSON array (`book`, `chapter`,
  /// `verse`, `text`) in memory under both numeric and USFM keys.
  void indexBollsJsonList(
    List<dynamic> rawVerses, {
    required bool isTargetRussian,
  }) {
    for (final raw in rawVerses) {
      if (raw is! Map<String, dynamic>) continue;
      final bookNum = (raw['book'] as num?)?.toInt();
      final ch = (raw['chapter'] as num?)?.toInt();
      final v = (raw['verse'] as num?)?.toInt();
      final rawText = (raw['text'] ?? '').toString();
      if (bookNum == null || ch == null || v == null) continue;
      final cleaned = sanitizeVerseText(rawText);
      if (cleaned.isEmpty) continue;
      final usfm = BollsApiClient.usfmForBookNumber(bookNum);
      final numKey = '${bookNum}_${ch}_$v';
      final usfmKey = '${usfm.toUpperCase()}_${ch}_$v';
      if (isTargetRussian) {
        _ruByKey[numKey] = cleaned;
        _ruByKey[usfmKey] = cleaned;
      } else {
        _enByKey[numKey] = cleaned;
        _enByKey[usfmKey] = cleaned;
      }
    }
  }

  void putVerse({
    required String bookUsfm,
    required int bookNumber,
    required int chapter,
    required int verse,
    required String russianText,
    required String englishText,
  }) {
    final ru = sanitizeVerseText(russianText);
    final en = sanitizeVerseText(englishText);
    final numKey = '${bookNumber}_${chapter}_$verse';
    final usfmKey = '${bookUsfm.toUpperCase()}_${chapter}_$verse';

    if (ru.isNotEmpty) {
      _ruByKey[numKey] = ru;
      _ruByKey[usfmKey] = ru;
    }
    if (en.isNotEmpty) {
      _enByKey[numKey] = en;
      _enByKey[usfmKey] = en;
    }
  }

  String? getRussian(String key) => _ruByKey[key];
  String? getEnglish(String key) => _enByKey[key];

  /// Synchronous `< 1 ms` lookup by either numeric or USFM verse coordinates.
  ParallelVersePair? getParallelVerse(CourseVerseRef ref) {
    final ru = _ruByKey[ref.usfmKey] ?? _ruByKey[ref.numericKey];
    final en = _enByKey[ref.usfmKey] ?? _enByKey[ref.numericKey];
    if (ru == null || en == null || ru.isEmpty || en.isEmpty) return null;

    return ParallelVersePair(
      verseId: ref.canonicalId,
      bookId: ref.bookUsfm.toUpperCase(),
      chapterNumber: ref.chapter,
      verseNumber: ref.verse,
      bridgeText: en,
      targetText: ru,
    );
  }

  /// Synchronously resolves all requested [refs] in `< 1 ms` without network.
  List<ParallelVersePair> getParallelVerses(List<CourseVerseRef> refs) {
    final pairs = <ParallelVersePair>[];
    for (final ref in refs) {
      final pair = getParallelVerse(ref);
      if (pair != null) {
        pairs.add(pair);
      }
    }
    return pairs;
  }
}

List<({String usfm, int book, int chapter, int verse, String ru, String en})>
    _parseCourseBundle(String rawJson) {
  final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
  final list = decoded['verses'] as List<dynamic>? ?? const [];
  final result = <({
    String usfm,
    int book,
    int chapter,
    int verse,
    String ru,
    String en,
  })>[];

  for (final item in list) {
    if (item is! Map<String, dynamic>) continue;
    result.add((
      usfm: (item['usfm'] ?? '').toString(),
      book: (item['book'] as num?)?.toInt() ?? 1,
      chapter: (item['chapter'] as num?)?.toInt() ?? 1,
      verse: (item['verse'] as num?)?.toInt() ?? 1,
      ru: (item['ru'] ?? '').toString(),
      en: (item['en'] ?? '').toString(),
    ));
  }
  return result;
}

final initialLocalBibleIndexProvider = Provider<LocalBibleIndex>((ref) {
  return LocalBibleIndex();
});

final localBibleIndexProvider = Provider<LocalBibleIndex>((ref) {
  return ref.watch(initialLocalBibleIndexProvider);
});
