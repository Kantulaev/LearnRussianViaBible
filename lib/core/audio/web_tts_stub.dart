import 'dart:ui';

/// Stub for non-Web platforms; Web TTS is handled by `web_tts_web.dart`.
void speakOnWeb({
  required String text,
  required String googleMp3Url,
  required String locale,
  required double speed,
  VoidCallback? onFinished,
}) {
  onFinished?.call();
}

void stopWebTts() {}
