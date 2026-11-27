import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../language/russian_stress_service.dart';

/// Abstract audio pronunciation interface allowing TTS now and pre-recorded
/// chapter audio streams/files later without touching exercise widgets.
abstract class AudioService {
  Future<void> speak(
    String text, {
    required String languageCode,
    double speed = 1.0,
  });

  Future<void> stop();

  Future<void> dispose();
}

/// Maps ISO-639-3 HelloAO language codes (and 2-letter codes) to BCP-47 TTS locales.
abstract final class LanguageLocaleMapper {
  static const Map<String, String> _iso3ToBcp47 = {
    'rus': 'ru-RU',
    'ru': 'ru-RU',
    'eng': 'en-US',
    'en': 'en-US',
    'spa': 'es-ES',
    'es': 'es-ES',
    'fra': 'fr-FR',
    'fre': 'fr-FR',
    'fr': 'fr-FR',
    'deu': 'de-DE',
    'ger': 'de-DE',
    'de': 'de-DE',
    'ita': 'it-IT',
    'it': 'it-IT',
    'por': 'pt-BR',
    'pt': 'pt-BR',
    'ukr': 'uk-UA',
    'uk': 'uk-UA',
    'pol': 'pl-PL',
    'pl': 'pl-PL',
    'ell': 'el-GR',
    'grc': 'el-GR',
    'el': 'el-GR',
    'heb': 'he-IL',
    'hbo': 'he-IL',
    'he': 'he-IL',
    'ara': 'ar-SA',
    'ar': 'ar-SA',
    'zho': 'zh-CN',
    'cmn': 'zh-CN',
    'zh': 'zh-CN',
    'jpn': 'ja-JP',
    'ja': 'ja-JP',
    'kor': 'ko-KR',
    'ko': 'ko-KR',
    'tur': 'tr-TR',
    'tr': 'tr-TR',
    'nld': 'nl-NL',
    'nl': 'nl-NL',
    'swe': 'sv-SE',
    'sv': 'sv-SE',
    'ron': 'ro-RO',
    'ro': 'ro-RO',
    'hin': 'hi-IN',
    'hi': 'hi-IN',
    'ind': 'id-ID',
    'id': 'id-ID',
    'vie': 'vi-VN',
    'vi': 'vi-VN',
  };

  static String toTtsLocale(String code) {
    final normalized = code.trim().toLowerCase();
    return _iso3ToBcp47[normalized] ?? normalized;
  }
}

/// Cross-platform TTS implementation backed by `flutter_tts`.
class FlutterTtsAudioService implements AudioService {
  FlutterTtsAudioService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;
  String? _lastLocale;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {
      // Ignore if platform plugin doesn't support awaitSpeakCompletion.
    }
  }

  /// Normalizes user-facing speed (`1.0x` normal, `0.65x` slow) to `flutter_tts`
  /// platform speech rate scale (`0.0`..`1.0`, where `0.5` is natural default on
  /// mobile/desktop and `~1.0` on web).
  static double mapSpeechRate(double speed, {required bool isWeb}) {
    final clamped = speed.clamp(0.4, 1.5);
    if (isWeb) {
      return clamped.clamp(0.5, 1.5);
    }
    return (0.5 * clamped).clamp(0.2, 0.85);
  }

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    double speed = 1.0,
  }) async {
    final clean = RussianStressService.stripStress(text).trim();
    if (clean.isEmpty) return;

    try {
      await _ensureInitialized();
      final locale = LanguageLocaleMapper.toTtsLocale(languageCode);
      if (_lastLocale != locale) {
        await _tts.setLanguage(locale);
        _lastLocale = locale;
      }
      await _tts.setSpeechRate(mapSpeechRate(speed, isWeb: kIsWeb));
      await _tts.setPitch(1.0);
      await _tts.stop();
      await _tts.speak(clean);
    } catch (_) {
      // Gracefully ignore missing TTS voices on headless/test environments.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await stop();
  }
}

/// No-op audio service for deterministic unit & widget tests.
class NoOpAudioService implements AudioService {
  final List<({String text, String languageCode, double speed})> spokenLog = [];

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    double speed = 1.0,
  }) async {
    spokenLog.add((text: text, languageCode: languageCode, speed: speed));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
