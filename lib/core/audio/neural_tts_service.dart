import 'dart:collection';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../language/russian_stress_service.dart';
import 'audio_service.dart';
import 'edge_tts_client.dart';
import 'google_tts_client.dart';
import 'neural_tts_cache_stub.dart'
    if (dart.library.io) 'neural_tts_cache_io.dart';
import 'web_tts_stub.dart'
    if (dart.library.js_interop) 'web_tts_web.dart';

/// Callback notifying UI state when speaking starts/loads/finishes.
typedef TtsStateCallback = void Function({
  required bool isPlaying,
  required bool isLoading,
  String? speakingId,
});

/// 100% Neural-only Russian TTS service (no robotic OS `flutter_tts` fallback):
/// - **Native (Android/iOS/macOS/Windows):** Google HD Neural MP3 + Edge Neural
///   MP3 (`SvetlanaNeural`) with 100-clip LRU + persistent disk cache.
/// - **Web:** Edge Neural WebSocket MP3 (`BytesSource`) with LRU cache, plus
///   Google HD MP3 (`UrlSource`) fallback.
class NeuralTtsService implements AudioService {
  NeuralTtsService({
    GoogleTtsClient? googleClient,
    EdgeTtsClient? edgeClient,
    AudioPlayer? player,
    this.onStateChanged,
  })  : _googleClient = googleClient ?? GoogleTtsClient(),
        _edgeClient = edgeClient ?? EdgeTtsClient(),
        // ignore: prefer_initializing_formals
        _player = player;

  final GoogleTtsClient _googleClient;
  final EdgeTtsClient _edgeClient;
  AudioPlayer? _player;
  final TtsStateCallback? onStateChanged;

  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  static const int _maxLruEntries = 100;
  final LinkedHashMap<String, Uint8List> _lruCache = LinkedHashMap();

  RussianNeuralVoice selectedVoice = RussianNeuralVoice.googleHd;
  bool autoPlayEnabled = true;
  double slowSpeedRate = 0.68;

  int _playGeneration = 0;

  void setSelectedVoice(RussianNeuralVoice voice) {
    selectedVoice = voice;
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
    final lang = LanguageLocaleMapper.toTtsLocale(languageCode);
    final shortLang = lang.split('-').first.toLowerCase();

    onStateChanged?.call(isPlaying: false, isLoading: true, speakingId: id);

    try {
      // On Web/iOS Safari, trigger speakOnWeb SYNCHRONOUSLY before any await
      // so WebKit/Safari preserves the user-gesture activation token.
      if (kIsWeb) {
        final url = _googleClient.buildUrl(
          text: clean,
          speed: speed,
          languageCode: shortLang,
        );
        onStateChanged?.call(
          isPlaying: true,
          isLoading: false,
          speakingId: id,
        );
        speakOnWeb(
          text: clean,
          googleMp3Url: url,
          locale: lang,
          speed: speed,
          onFinished: () {
            if (gen == _playGeneration) {
              onStateChanged?.call(
                isPlaying: false,
                isLoading: false,
                speakingId: null,
              );
            }
          },
        );
        return;
      }

      final mp3 = await _synthesizeNeuralMp3(
        clean: clean,
        speed: speed,
        shortLang: shortLang,
      );

      if (gen != _playGeneration) return;

      if (mp3 != null) {
        await _audioPlayer.stop();
        onStateChanged?.call(
          isPlaying: true,
          isLoading: false,
          speakingId: id,
        );
        await _audioPlayer.play(BytesSource(mp3));
        _listenForCompletion(gen);
        return;
      }
    } catch (_) {
      // Never fall back to robotic OS TTS.
    }

    if (gen == _playGeneration) {
      onStateChanged?.call(
        isPlaying: false,
        isLoading: false,
        speakingId: null,
      );
    }
  }

  void _listenForCompletion(int gen) {
    _audioPlayer.onPlayerComplete.first.then((_) {
      if (gen == _playGeneration) {
        onStateChanged?.call(
          isPlaying: false,
          isLoading: false,
          speakingId: null,
        );
      }
    }).catchError((_) {});
  }

  Future<Uint8List?> _synthesizeNeuralMp3({
    required String clean,
    required double speed,
    required String shortLang,
  }) async {
    final key = buildCacheKey(
      voiceId: '${selectedVoice.voiceId}_$shortLang',
      speed: speed,
      text: clean,
    );
    final cached = await getCachedClip(key);
    if (cached != null) return cached;

    if (!kIsWeb) {
      // Native: try Google HD MP3 first, then Edge Neural MP3.
      try {
        final mp3 = await _googleClient.synthesize(
          text: clean,
          speed: speed,
          languageCode: shortLang,
        );
        _putInLru(key, mp3);
        writeCachedAudioBytes(key, mp3);
        return mp3;
      } catch (_) {}
    }

    if (shortLang == 'ru') {
      try {
        final edgeVoice = selectedVoice == RussianNeuralVoice.dmitry
            ? RussianNeuralVoice.dmitry
            : RussianNeuralVoice.svetlana;
        final mp3 = await _edgeClient.synthesize(
          text: clean,
          voice: edgeVoice,
          speed: speed,
        );
        _putInLru(key, mp3);
        if (!kIsWeb) {
          writeCachedAudioBytes(key, mp3);
        }
        return mp3;
      } catch (_) {}
    }

    return null;
  }

  @override
  Future<void> stop() async {
    _playGeneration++;
    onStateChanged?.call(isPlaying: false, isLoading: false, speakingId: null);
    if (kIsWeb) {
      stopWebTts();
    }
    try {
      await _player?.stop();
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
