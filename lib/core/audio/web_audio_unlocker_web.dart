import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

bool _unlockerInstalled = false;
web.AudioContext? _audioCtx;

/// Installs a global first-tap audio unlocker (`pointerdown` / `touchstart` /
/// `click`) on Web / iOS Safari so `AudioContext` and `window.speechSynthesis`
/// unlock cleanly on the user's very first interaction.
void installWebAudioUnlocker() {
  if (_unlockerInstalled) return;
  _unlockerInstalled = true;

  void onFirstGesture(web.Event _) {
    unlockWebAudioSync();
  }

  final jsHandler = onFirstGesture.toJS;
  const opts = {'once': true, 'passive': true};
  web.window.addEventListener('pointerdown', jsHandler, opts.jsify()!);
  web.window.addEventListener('touchstart', jsHandler, opts.jsify()!);
  web.window.addEventListener('click', jsHandler, opts.jsify()!);
}

/// Synchronously resumes `AudioContext`, plays a 1-frame silent buffer, and
/// warms up `window.speechSynthesis.getVoices()` inside a user gesture.
void unlockWebAudioSync() {
  try {
    _audioCtx ??= web.AudioContext();
    if (_audioCtx!.state == 'suspended') {
      _audioCtx!.resume();
    }
    final buffer = _audioCtx!.createBuffer(1, 1, 22050);
    final channel = Float32List(1);
    buffer.copyToChannel(channel.toJS, 0);
    final source = _audioCtx!.createBufferSource();
    source.buffer = buffer;
    source.connect(_audioCtx!.destination);
    source.start(0);
  } catch (_) {}

  try {
    web.window.speechSynthesis.getVoices();
  } catch (_) {}
}

bool get isWebSpeechSupported {
  try {
    // Accessing speechSynthesis succeeds on modern Safari/Chrome/Firefox.
    web.window.speechSynthesis;
    return true;
  } catch (_) {
    return false;
  }
}

bool get hasWebRussianVoice {
  try {
    final voices = web.window.speechSynthesis.getVoices().toDart;
    if (voices.isEmpty) return true; // Voices not yet populated async.
    return voices.any((v) => v.lang.toLowerCase().startsWith('ru'));
  } catch (_) {
    return true;
  }
}
