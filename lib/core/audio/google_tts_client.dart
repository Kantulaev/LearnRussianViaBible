import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Free Google TTS MP3 client (`translate.google.com/translate_tts`) with
/// automatic sentence chunking for longer Bible verses.
class GoogleTtsClient {
  GoogleTtsClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 4),
                receiveTimeout: const Duration(seconds: 6),
                headers: const {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
                  'Accept': 'audio/mpeg, audio/*;q=0.9, */*;q=0.8',
                },
              ),
            );

  final Dio _dio;

  static const int _maxChunkLength = 180;

  /// Builds a direct Google TTS MP3 URL for the first chunk (useful on Web
  /// via `audioplayers` `UrlSource`).
  String buildUrl({
    required String text,
    required double speed,
    String languageCode = 'ru',
  }) {
    final chunks = splitIntoChunks(text, maxLen: _maxChunkLength);
    final query = chunks.isEmpty ? text.trim() : chunks.first;
    final ttsSpeed = speed <= 0.78 ? '0.32' : '1';
    return Uri.https('translate.google.com', '/translate_tts', <String, String>{
      'ie': 'UTF-8',
      'q': query,
      'tl': languageCode,
      'client': 'tw-ob',
      'ttsspeed': ttsSpeed,
    }).toString();
  }

  /// Synthesizes [text] into MP3 bytes using Google's free Russian TTS voice.
  Future<Uint8List> synthesize({
    required String text,
    required double speed,
    String languageCode = 'ru',
  }) async {
    final chunks = splitIntoChunks(text, maxLen: _maxChunkLength);
    if (chunks.isEmpty) {
      throw ArgumentError('Cannot synthesize empty text');
    }

    final ttsSpeed = speed <= 0.78 ? '0.32' : '1';
    final buffer = BytesBuilder(copy: false);

    for (final chunk in chunks) {
      final response = await _dio.get<List<int>>(
        'https://translate.google.com/translate_tts',
        queryParameters: <String, String>{
          'ie': 'UTF-8',
          'q': chunk,
          'tl': languageCode,
          'client': 'tw-ob',
          'ttsspeed': ttsSpeed,
        },
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw StateError('Empty Google TTS audio payload');
      }
      buffer.add(data);
    }

    final result = buffer.toBytes();
    if (result.isEmpty) {
      throw StateError('Empty Google TTS audio payload');
    }
    return result;
  }

  /// Splits [text] into chunks of at most [maxLen] characters on sentence or
  /// word boundaries so Google TTS never truncates long verses.
  static List<String> splitIntoChunks(String text, {int maxLen = 180}) {
    final normalized = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return const [];
    if (normalized.length <= maxLen) return [normalized];

    final chunks = <String>[];
    var remaining = normalized;

    while (remaining.isNotEmpty) {
      if (remaining.length <= maxLen) {
        chunks.add(remaining);
        break;
      }

      var cut = -1;
      for (final sep in const ['. ', '! ', '? ', '; ', ', ', ' ']) {
        final idx = remaining.lastIndexOf(sep, maxLen);
        if (idx > 0) {
          cut = idx + sep.trimRight().length;
          break;
        }
      }
      if (cut <= 0) {
        cut = maxLen;
      }

      chunks.add(remaining.substring(0, cut).trim());
      remaining = remaining.substring(cut).trimLeft();
    }

    return chunks.where((c) => c.isNotEmpty).toList(growable: false);
  }
}
