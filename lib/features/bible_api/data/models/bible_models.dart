import 'package:flutter/foundation.dart';

/// Source from which a chapter or verse pair was resolved.
enum BibleDataSource {
  offlineDownload,
  cachedStream,
  networkStream,
  starterSeed,
}

/// Metadata for a Bible translation returned by HelloAO `/available_translations.json`.
@immutable
class BibleTranslation {
  const BibleTranslation({
    required this.id,
    required this.name,
    required this.englishName,
    required this.shortName,
    required this.language,
    required this.languageName,
    this.languageEnglishName,
    this.textDirection = 'ltr',
    required this.numberOfBooks,
    this.totalNumberOfChapters = 0,
    this.totalNumberOfVerses = 0,
    this.licenseNotice,
    this.licenseUrl,
    this.simpleCompleteTranslationApiLink,
    this.listOfBooksApiLink,
  });

  final String id;
  final String name;
  final String englishName;
  final String shortName;
  final String language;
  final String languageName;
  final String? languageEnglishName;
  final String textDirection;
  final int numberOfBooks;
  final int totalNumberOfChapters;
  final int totalNumberOfVerses;
  final String? licenseNotice;
  final String? licenseUrl;
  final String? simpleCompleteTranslationApiLink;
  final String? listOfBooksApiLink;

  bool get isRtl => textDirection.toLowerCase() == 'rtl';

  String get displayLanguage =>
      (languageEnglishName != null && languageEnglishName!.isNotEmpty)
          ? languageEnglishName!
          : (languageName.isNotEmpty ? languageName : language);

  factory BibleTranslation.fromJson(Map<String, dynamic> json) {
    return BibleTranslation(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      englishName: (json['englishName'] ?? json['name'] ?? '').toString(),
      shortName: (json['shortName'] ?? json['id'] ?? '').toString(),
      language: (json['language'] ?? 'und').toString(),
      languageName: (json['languageName'] ?? json['language'] ?? '').toString(),
      languageEnglishName: json['languageEnglishName'] as String?,
      textDirection: (json['textDirection'] ?? 'ltr').toString(),
      numberOfBooks: (json['numberOfBooks'] as num?)?.toInt() ?? 0,
      totalNumberOfChapters:
          (json['totalNumberOfChapters'] as num?)?.toInt() ?? 0,
      totalNumberOfVerses: (json['totalNumberOfVerses'] as num?)?.toInt() ?? 0,
      licenseNotice: json['licenseNotice'] as String?,
      licenseUrl: json['licenseUrl'] as String?,
      simpleCompleteTranslationApiLink:
          json['simpleCompleteTranslationApiLink'] as String?,
      listOfBooksApiLink: json['listOfBooksApiLink'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'englishName': englishName,
        'shortName': shortName,
        'language': language,
        'languageName': languageName,
        'languageEnglishName': languageEnglishName,
        'textDirection': textDirection,
        'numberOfBooks': numberOfBooks,
        'totalNumberOfChapters': totalNumberOfChapters,
        'totalNumberOfVerses': totalNumberOfVerses,
        'licenseNotice': licenseNotice,
        'licenseUrl': licenseUrl,
        'simpleCompleteTranslationApiLink': simpleCompleteTranslationApiLink,
        'listOfBooksApiLink': listOfBooksApiLink,
      };
}

/// Book metadata returned by HelloAO `/{translationId}/books.json`.
@immutable
class BibleBook {
  const BibleBook({
    required this.id,
    required this.translationId,
    required this.name,
    required this.commonName,
    required this.shortName,
    required this.order,
    required this.numberOfChapters,
    this.totalNumberOfVerses = 0,
  });

  final String id;
  final String translationId;
  final String name;
  final String commonName;
  final String shortName;
  final int order;
  final int numberOfChapters;
  final int totalNumberOfVerses;

  factory BibleBook.fromJson(Map<String, dynamic> json,
      {String fallbackTranslationId = ''}) {
    return BibleBook(
      id: (json['id'] ?? '').toString().toUpperCase(),
      translationId:
          (json['translationId'] ?? fallbackTranslationId).toString(),
      name: (json['name'] ?? json['commonName'] ?? json['id'] ?? '').toString(),
      commonName:
          (json['commonName'] ?? json['name'] ?? json['id'] ?? '').toString(),
      shortName: (json['shortName'] ?? json['id'] ?? '').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
      numberOfChapters: (json['numberOfChapters'] as num?)?.toInt() ?? 1,
      totalNumberOfVerses: (json['totalNumberOfVerses'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'translationId': translationId,
        'name': name,
        'commonName': commonName,
        'shortName': shortName,
        'order': order,
        'numberOfChapters': numberOfChapters,
        'totalNumberOfVerses': totalNumberOfVerses,
      };
}

/// Single clean verse extracted from HelloAO Simplified Format (`.simple.json`).
@immutable
class BibleVerse {
  const BibleVerse({
    required this.bookId,
    required this.chapterNumber,
    required this.number,
    required this.text,
  });

  final String bookId;
  final int chapterNumber;
  final int number;
  final String text;

  /// Canonical cross-translation alignment ID (`BOOK_CH_VS`, e.g. `GEN_01_01`).
  String get verseId => formatVerseId(bookId, chapterNumber, number);

  static String formatVerseId(String bookId, int chapter, int verse) {
    final ch = chapter.toString().padLeft(2, '0');
    final vs = verse.toString().padLeft(2, '0');
    return '${bookId.toUpperCase()}_${ch}_$vs';
  }

  factory BibleVerse.fromJson(
    Map<String, dynamic> json, {
    required String bookId,
    required int chapterNumber,
  }) {
    return BibleVerse(
      bookId: bookId.toUpperCase(),
      chapterNumber: chapterNumber,
      number: (json['number'] as num).toInt(),
      text: (json['text'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'chapterNumber': chapterNumber,
        'number': number,
        'text': text,
      };
}

/// Chapter payload containing ordered verses for a single translation.
@immutable
class BibleChapter {
  const BibleChapter({
    required this.translationId,
    required this.bookId,
    required this.bookName,
    required this.chapterNumber,
    required this.verses,
    this.source = BibleDataSource.networkStream,
  });

  final String translationId;
  final String bookId;
  final String bookName;
  final int chapterNumber;
  final List<BibleVerse> verses;
  final BibleDataSource source;

  BibleChapter copyWith({BibleDataSource? source}) {
    return BibleChapter(
      translationId: translationId,
      bookId: bookId,
      bookName: bookName,
      chapterNumber: chapterNumber,
      verses: verses,
      source: source ?? this.source,
    );
  }

  /// Parses HelloAO `.simple.json` chapter JSON structure.
  factory BibleChapter.fromSimpleJson(
    Map<String, dynamic> json, {
    required String translationId,
    required String bookId,
    String? fallbackBookName,
    BibleDataSource source = BibleDataSource.networkStream,
  }) {
    final bookMap = json['book'] as Map<String, dynamic>?;
    final chapterMap = json['chapter'] as Map<String, dynamic>? ?? json;
    final chapterNum =
        (chapterMap['number'] as num?)?.toInt() ?? 1;
    final content = chapterMap['content'] as List<dynamic>? ?? const [];

    final verses = <BibleVerse>[];
    for (final rawItem in content) {
      if (rawItem is! Map<String, dynamic>) continue;
      if (rawItem['type'] == 'verse') {
        final rawText = (rawItem['text'] ?? '').toString().trim();
        final rawNum = rawItem['number'];
        if (rawNum is num && rawText.isNotEmpty) {
          verses.add(
            BibleVerse(
              bookId: bookId.toUpperCase(),
              chapterNumber: chapterNum,
              number: rawNum.toInt(),
              text: rawText,
            ),
          );
        }
      }
    }

    return BibleChapter(
      translationId: translationId,
      bookId: bookId.toUpperCase(),
      bookName: (bookMap?['name'] ?? fallbackBookName ?? bookId).toString(),
      chapterNumber: chapterNum,
      verses: verses,
      source: source,
    );
  }

  factory BibleChapter.fromStorageJson(
    Map<String, dynamic> json, {
    required BibleDataSource source,
  }) {
    final bookId = (json['bookId'] ?? '').toString().toUpperCase();
    final chapterNumber = (json['chapterNumber'] as num?)?.toInt() ?? 1;
    final rawVerses = json['verses'] as List<dynamic>? ?? const [];
    final verses = rawVerses
        .whereType<Map<String, dynamic>>()
        .map(
          (v) => BibleVerse.fromJson(
            v,
            bookId: bookId,
            chapterNumber: chapterNumber,
          ),
        )
        .toList();

    return BibleChapter(
      translationId: (json['translationId'] ?? '').toString(),
      bookId: bookId,
      bookName: (json['bookName'] ?? bookId).toString(),
      chapterNumber: chapterNumber,
      verses: verses,
      source: source,
    );
  }

  Map<String, dynamic> toStorageJson() => {
        'translationId': translationId,
        'bookId': bookId,
        'bookName': bookName,
        'chapterNumber': chapterNumber,
        'verses': verses.map((v) => v.toJson()).toList(),
      };
}

/// Complete offline bundle parsed from `/{translationId}/complete.simple.json`.
@immutable
class CompleteTranslationBundle {
  const CompleteTranslationBundle({
    required this.translationId,
    required this.books,
    required this.chapters,
    required this.rawByteSize,
  });

  final String translationId;
  final List<BibleBook> books;
  final List<BibleChapter> chapters;
  final int rawByteSize;
}

/// Metadata stored locally for each downloaded offline translation.
@immutable
class DownloadedTranslationInfo {
  const DownloadedTranslationInfo({
    required this.translationId,
    required this.name,
    required this.languageName,
    required this.sizeBytes,
    required this.bookCount,
    required this.chapterCount,
    required this.downloadedAtIso,
    this.licenseNotice,
    this.licenseUrl,
  });

  final String translationId;
  final String name;
  final String languageName;
  final int sizeBytes;
  final int bookCount;
  final int chapterCount;
  final String downloadedAtIso;
  final String? licenseNotice;
  final String? licenseUrl;

  factory DownloadedTranslationInfo.fromJson(Map<String, dynamic> json) {
    return DownloadedTranslationInfo(
      translationId: (json['translationId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      languageName: (json['languageName'] ?? '').toString(),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      bookCount: (json['bookCount'] as num?)?.toInt() ?? 0,
      chapterCount: (json['chapterCount'] as num?)?.toInt() ?? 0,
      downloadedAtIso: (json['downloadedAtIso'] ?? '').toString(),
      licenseNotice: json['licenseNotice'] as String?,
      licenseUrl: json['licenseUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'translationId': translationId,
        'name': name,
        'languageName': languageName,
        'sizeBytes': sizeBytes,
        'bookCount': bookCount,
        'chapterCount': chapterCount,
        'downloadedAtIso': downloadedAtIso,
        'licenseNotice': licenseNotice,
        'licenseUrl': licenseUrl,
      };
}

/// Aligned parallel verse pair sharing canonical [verseId].
@immutable
class ParallelVersePair {
  const ParallelVersePair({
    required this.verseId,
    required this.bookId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.bridgeText,
    required this.targetText,
  });

  final String verseId;
  final String bookId;
  final int chapterNumber;
  final int verseNumber;
  final String bridgeText;
  final String targetText;
}

/// Parallel chapter pair aligned verse-by-verse between bridge and target translations.
@immutable
class ParallelChapterData {
  const ParallelChapterData({
    required this.bookId,
    required this.chapterNumber,
    required this.bridgeTranslationId,
    required this.targetTranslationId,
    required this.bridgeBookName,
    required this.targetBookName,
    required this.verses,
    required this.bridgeSource,
    required this.targetSource,
  });

  final String bookId;
  final int chapterNumber;
  final String bridgeTranslationId;
  final String targetTranslationId;
  final String bridgeBookName;
  final String targetBookName;
  final List<ParallelVersePair> verses;
  final BibleDataSource bridgeSource;
  final BibleDataSource targetSource;
}
