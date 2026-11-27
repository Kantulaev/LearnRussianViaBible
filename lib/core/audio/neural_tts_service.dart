import 'dart:collection';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../language/russian_stress_service.dart';
import 'audio_service.dart';
import 'edge_tts_client.dart';
import 'neural_tts_cache_stub.dart'
    if (dart.library.io) 'neural_tts_cache_io.dart';

/// Callback notifying UI state when speaking starts/loads/finishes.
typedef TtsStateCallback = void Function({
  required bool isPlaying,
  required bool isLoading,
  String? speakingId,
});

/// Two-tier zero-cost Russian Neural TTS service:
/// - **Tier 1 (Mobile/Desktop):** Microsoft Edge Neural TTS (`SvetlanaNeural` /
///   `DmitryNeural`) with 100-clip LRU + persistent disk MP3 cache and `audioplayers`.
/// - **Tier 2 (Web or Offline Fallback):** Intelligent `flutter_tts` voice
///   ranking (`selectBestRussianVoice`) picking natural/neural system voices.
class NeuralTtsService implements AudioService {
  NeuralTtsService({
    EdgeTtsClient? edgeClient,
    FlutterTts? fallbackTts,
    AudioPlayer? player,
    this.onStateChanged,
  })  : _edgeClient = edgeClient ?? EdgeTtsClient(),
        _fallbackTts = fallbackTts ?? FlutterTts(),
        _player = player;

  final EdgeTtsClient _edgeClient;
  final FlutterTts _fallbackTts;
  AudioPlayer? _player;
  final TtsStateCallback? onStateChanged;

  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  static const int _maxLruEntries = 100;
  final LinkedHashMap<String, Uint8List> _lruCache = LinkedHashMap();

  RussianNeuralVoice selectedVoice = RussianNeuralVoice.svetlana;
  bool autoPlayEnabled = true;
  double slowSpeedRate = 0.68;

  bool _ttsInitialized = false;
  bool _russianVoiceSelected = false;
  String? _lastLocale;
  int _playGeneration = 0;

  /// Ranks available `flutter_tts` voices and returns the highest-quality
  /// Russian (`ru-RU` / `ru_RU`) voice map, or `null` if none found.
  @visibleForTesting
  static Map<String, String>? selectBestRussianVoice(List<dynamic> rawVoices) {
    const qualityKeywords = [
      'neural',
      'online',
      'natural',
      'svetlana',
      'dmitry',
      'google',
      'milena',
      'yuri',
      'enhanced',
      'network',
    ];

    Map<String, String>? bestVoice;
    var bestScore = -1;

    for (final item in rawVoices) {
      if (item is! Map) continue;
      final locale = (item['locale'] ?? '').toString().toLowerCase();
      if (!locale.startsWith('ru')) continue;

      final name = (item['name'] ?? '').toString();
      final lowerName = name.toLowerCase();
      var score = 0;
      if (locale == 'ru-ru' || locale == 'ru_ru') score += 5;
      for (var i = 0; i < qualityKeywords.length; i++) {
        if (lowerName.contains(qualityKeywords[i])) {
          score += (qualityKeywords.length - i) * 3;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestVoice = {
          'name': name,
          'locale': (item['locale'] ?? 'ru-RU').toString(),
        };
      }
    }
    return bestVoice;
  }

  @visibleForTesting
  static String buildCacheKey({
    required String voiceId,
    required double speed,
    required String text,
  }) {
    final speedTag = speed <= 0.78 ? 'slow' : 'normal';
    final normalized = text.replaceAll('\u0301', '').trim().toLowerCase();
    final digest = sha1
        .convert(utf8.encode('$voiceId|$speedTag|$normalized'))
        .toString();
    return digest;
  }

  /// Reads from LRU cache (promoting entry to MRU) or persistent disk cache.
  @visibleForTesting
  Future<Uint8List?> getCachedClip(String key) async {
    final mem = _lruCache.remove(key);
    if (mem != null) {
      _lruCache[key] = mem;
      return mem;
    }
    final disk = await readCachedAudioBytes(key);
    if (disk != null && disk.isNotEmpty) {
      _putInLru(key, disk);
      return disk;
    }
    return null;
  }

  void _putInLru(String key, Uint8List bytes) {
    _lruCache.remove(key);
    _lruCache[key] = bytes;
    while (_lruCache.length > _maxLruEntries) {
      _lruCache.remove(_lruCache.keys.first);
    }
  }

  @visibleForTesting
  int get lruSize => _lruCache.length;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    double speed = 1.0,
    String? speakingId,
  }) async {
    final clean = RussianStressService.stripStress(text).trim();
    if (clean.isEmpty) return;

    final gen = ++_playGeneration;
    final id = speakingId ?? clean;
    final isRussian = languageCode.trim().toLowerCase().startsWith('ru');

    onStateChanged?.call(isPlaying: false, isLoading: true, speakingId: id);

    // Tier 1: Edge Neural TTS on Android/iOS/macOS/Windows for Russian.
    if (isRussian && !kIsWeb) {
      try {
        final key = buildCacheKey(
          voiceId: selectedVoice.voiceId,
          speed: speed,
          text: clean,
        );
        var mp3 = await getCachedClip(key);
        if (mp3 == null) {
          mp3 = await _edgeClient.synthesize(
            text: clean,
            voice: selectedVoice,
            speed: speed,
          );
          _putInLru(key, mp3);
          // Fire-and-forget persistent cache write.
          writeCachedAudioBytes(key, mp3);
        }

        if (gen != _playGeneration) return;
        await _audioPlayer.stop();
        onStateChanged?.call(
          isPlaying: true,
          isLoading: false,
          speakingId: id,
        );
        await _audioPlayer.play(BytesSource(mp3));
        _audioPlayer.onPlayerComplete.first.then((_) {
          if (gen == _playGeneration) {
            onStateChanged?.call(
              isPlaying: false,
              isLoading: false,
              speakingId: null,
            );
          }
        }).catchError((_) {});
        return;
      } catch (_) {
        // Fall through seamlessly to Tier 2 intelligent flutter_tts fallback.
      }
    }

    if (gen != _playGeneration) return;
    await _speakWithFlutterTts(
      clean,
      languageCode: languageCode,
      speed: speed,
      gen: gen,
      speakingId: id,
    );
  }

  Future<void> _speakWithFlutterTts(
    String clean, {
    required String languageCode,
    required double speed,
    required int gen,
    required String speakingId,
  }) async {
    try {
      if (!_ttsInitialized) {
        _ttsInitialized = true;
        try {
          await _fallbackTts.awaitSpeakCompletion(false);
        } catch (_) {}
      }

      final locale = LanguageLocaleMapper.toTtsLocale(languageCode);
      if (_lastLocale != locale) {
        await _fallbackTts.setLanguage(locale);
        _lastLocale = locale;
      }

      if (locale == 'ru-RU' && !_russianVoiceSelected) {
        _russianVoiceSelected = true;
        try {
          final voices = await _fallbackTts.getVoices as List<dynamic>?;
          if (voices != null) {
            final best = selectBestRussianVoice(voices);
            if (best != null) {
              await _fallbackTts.setVoice(best);
            }
          }
        } catch (_) {}
      }

      await _fallbackTts.setSpeechRate(
        FlutterTtsAudioService.mapSpeechRate(speed, isWeb: kIsWeb),
      );
      await _fallbackTts.setPitch(1.0);
      await _fallbackTts.stop();

      if (gen != _playGeneration) return;
      onStateChanged?.call(
        isPlaying: true,
        isLoading: false,
        speakingId: speakingId,
      );
      await _fallbackTts.speak(clean);

      // Estimate completion to reset visual wave indicator cleanly.
      final words = clean.split(RegExp(r'\s+')).length;
      final estMs = (words * 420 / speed).round().clamp(700, 9000);
      Future<void>.delayed(Duration(milliseconds: estMs), () {
        if (gen == _playGeneration) {
          onStateChanged?.call(
            isPlaying: false,
            isLoading: false,
            speakingId: null,
          );
        }
      });
    } catch (_) {
      onStateChanged?.call(
        isPlaying: false,
        isLoading: false,
        speakingId: null,
      );
    }
  }

  @override
  Future<void> stop() async {
    _playGeneration++;
    onStateChanged?.call(isPlaying: false, isLoading: false, speakingId: null);
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await _fallbackTts.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await stop();
    try {
      await _player?.dispose();
    } catch (_) {}
  }
}
