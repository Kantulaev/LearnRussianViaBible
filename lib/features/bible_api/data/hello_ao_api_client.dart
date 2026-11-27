import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'models/bible_models.dart';

/// Exception thrown by [HelloAoBibleApiClient] for network or format issues.
class BibleApiException implements Exception {
  const BibleApiException(this.message, {this.isCancelled = false});

  final String message;
  final bool isCancelled;

  @override
  String toString() => 'BibleApiException: $message';
}

/// Client for the open-source Free Use Bible API (`https://bible.helloao.org/api`).
/// Uses the simplified `.simple.json` format for clean verse strings.
class HelloAoBibleApiClient {
  HelloAoBibleApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 45),
                headers: const {'Accept': 'application/json'},
              ),
            );

  static const String baseUrl = 'https://bible.helloao.org/api';
  static const String hostOrigin = 'https://bible.helloao.org';

  final Dio _dio;

  Future<List<BibleTranslation>> fetchAvailableTranslations({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/available_translations.json',
        cancelToken: cancelToken,
      );
      final map = _ensureJsonMap(
        response.data,
        contextLabel: 'available_translations.json',
      );
      final list = map['translations'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(BibleTranslation.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e, 'Failed to fetch available translations');
    }
  }

  Future<List<BibleBook>> fetchBooks(
    String translationId, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/$translationId/books.json',
        cancelToken: cancelToken,
      );
      final map = _ensureJsonMap(
        response.data,
        contextLabel: '$translationId/books.json',
      );
      final list = map['books'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(
            (b) => BibleBook.fromJson(
              b,
              fallbackTranslationId: translationId,
            ),
          )
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
    } on DioException catch (e) {
      throw _mapDioError(e, 'Failed to load books for $translationId');
    }
  }

  Future<BibleChapter> fetchChapter({
    required String translationId,
    required String bookId,
    required int chapterNumber,
    String? fallbackBookName,
    CancelToken? cancelToken,
  }) async {
    final normalizedBook = bookId.toUpperCase();
    try {
      final response = await _dio.get<dynamic>(
        '/$translationId/$normalizedBook/$chapterNumber.simple.json',
        cancelToken: cancelToken,
      );
      final map = _ensureJsonMap(
        response.data,
        contextLabel: '$translationId/$normalizedBook/$chapterNumber.simple.json',
      );
      return BibleChapter.fromSimpleJson(
        map,
        translationId: translationId,
        bookId: normalizedBook,
        fallbackBookName: fallbackBookName,
        source: BibleDataSource.networkStream,
      );
    } on DioException catch (e) {
      throw _mapDioError(
        e,
        'Failed to load $normalizedBook $chapterNumber ($translationId)',
      );
    }
  }

  Future<CompleteTranslationBundle> downloadCompleteTranslation({
    required String translationId,
    String? apiLink,
    void Function(int receivedBytes, int totalBytes)? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final requestPath = _resolveCompletePath(translationId, apiLink);
    try {
      final response = await _dio.get<List<int>>(
        requestPath,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 4),
        ),
      );

      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw BibleApiException(
          'Empty offline bundle returned for $translationId.',
        );
      }

      return await compute(_parseCompleteBundleInIsolate, (
        translationId: translationId,
        bytes: bytes,
      ));
    } on DioException catch (e) {
      throw _mapDioError(
        e,
        'Failed to download offline translation $translationId',
      );
    }
  }

  String _resolveCompletePath(String translationId, String? apiLink) {
    if (apiLink != null && apiLink.isNotEmpty) {
      if (apiLink.startsWith('http')) return apiLink;
      if (apiLink.startsWith('/api/')) return apiLink.substring(4);
      if (apiLink.startsWith('/')) return apiLink;
    }
    return '/$translationId/complete.simple.json';
  }

  Map<String, dynamic> _ensureJsonMap(
    dynamic data, {
    required String contextLabel,
  }) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      final trimmed = data.trimLeft();
      if (!trimmed.startsWith('{')) {
        throw BibleApiException(
          'Unexpected non-JSON response for $contextLabel.',
        );
      }
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) return decoded;
    }
    throw BibleApiException('Invalid JSON payload for $contextLabel.');
  }

  BibleApiException _mapDioError(DioException e, String fallbackMessage) {
    if (CancelToken.isCancel(e)) {
      return const BibleApiException('Download cancelled.', isCancelled: true);
    }
    final status = e.response?.statusCode;
    if (status == 404) {
      return BibleApiException('$fallbackMessage (not available on server).');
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

CompleteTranslationBundle _parseCompleteBundleInIsolate(
  ({String translationId, List<int> bytes}) input,
) {
  final jsonString = utf8.decode(input.bytes);
  final trimmed = jsonString.trimLeft();
  if (!trimmed.startsWith('{')) {
    throw BibleApiException(
      'Offline bundle is unavailable in simplified JSON format for ${input.translationId}.',
    );
  }

  final root = jsonDecode(trimmed) as Map<String, dynamic>;
  final rawBooks = root['books'] as List<dynamic>? ?? const [];
  final books = <BibleBook>[];
  final chapters = <BibleChapter>[];

  for (final rawBook in rawBooks) {
    if (rawBook is! Map<String, dynamic>) continue;
    final book = BibleBook.fromJson(
      rawBook,
      fallbackTranslationId: input.translationId,
    );
    books.add(book);

    final rawChapters = rawBook['chapters'] as List<dynamic>? ?? const [];
    for (final rawCh in rawChapters) {
      if (rawCh is! Map<String, dynamic>) continue;
      chapters.add(
        BibleChapter.fromSimpleJson(
          rawCh,
          translationId: input.translationId,
          bookId: book.id,
          fallbackBookName: book.name,
          source: BibleDataSource.offlineDownload,
        ),
      );
    }
  }

  books.sort((a, b) => a.order.compareTo(b.order));

  return CompleteTranslationBundle(
    translationId: input.translationId,
    books: books,
    chapters: chapters,
    rawByteSize: input.bytes.length,
  );
}
