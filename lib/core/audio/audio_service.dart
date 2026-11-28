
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
