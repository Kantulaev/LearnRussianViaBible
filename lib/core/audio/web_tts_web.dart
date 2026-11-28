import 'dart:async';
import 'dart:js_interop';
import 'dart:ui';

import 'package:web/web.dart' as web;

import 'web_audio_unlocker_web.dart';

// Strong top-level references prevent WebKit GC from stopping mid-sentence!
web.SpeechSynthesisUtterance? _activeUtterance;
web.HTMLAudioElement? _activeAudio;
List<web.SpeechSynthesisVoice> _cachedVoices = const [];
bool _voicesListenerAdded = false;
Timer? _safetyFallbackTimer;

void _ensureVoicesCached() {
  final synth = web.window.speechSynthesis;
  final current = synth.getVoices().toDart;
  if (current.isNotEmpty) {
    _cachedVoices = current;
  }
  if (!_voicesListenerAdded) {
    _voicesListenerAdded = true;
    synth.addEventListener(
      'voiceschanged',
      ((web.Event _) {
        final next = synth.getVoices().toDart;
        if (next.isNotEmpty) {
          _cachedVoices = next;
        }
      }).toJS,
    );
  }
}

bool get _isIosOrSafari {
  try {
    final ua = web.window.navigator.userAgent.toLowerCase();
    final isIos = ua.contains('iphone') || ua.contains('ipad') || ua.contains('ipod');
    final isSafari = ua.contains('safari') && !ua.contains('chrome') && !ua.contains('android');
    return isIos || isSafari;
  } catch (_) {
    return false;
  }
}

/// Plays Russian/bridge speech **synchronously** inside the user gesture on
/// iPhone & iOS Safari (and Chrome/Desktop) so mobile browsers never drop audio.
void speakOnWeb({
  required String text,
  required String googleMp3Url,
  required String locale,
  required double speed,
  VoidCallback? onFinished,
}) {
  unlockWebAudioSync();
  _safetyFallbackTimer?.cancel();

  // iPhone / iOS Safari blocks delayed network audio fallbacks after await,
  // so invoke Safari SpeechSynthesis synchronously inside the tap gesture.
  if (_isIosOrSafari || !googleMp3Url.startsWith('http')) {
    _speakWithWebSpeech(text: text, locale: locale, speed: speed, onFinished: onFinished);
    return;
  }

  // On Desktop Chrome/Edge/Android: try synchronous Web Speech directly (Google
  // русский / Svetlana Online) OR Google MP3 without breaking the gesture stack.
  // We trigger HTMLAudioElement synchronously without awaiting before fallback,
  // or prefer Web Speech on iOS and reliable instant voices everywhere:
  _ensureVoicesCached();
  final best = _pickBestWebVoice(_cachedVoices, locale);
  final nameLower = (best?.name ?? '').toLowerCase();
  final hasHighQualityWebVoice = nameLower.contains('google') ||
      nameLower.contains('online') ||
      nameLower.contains('natural') ||
      nameLower.contains('svetlana') ||
      nameLower.contains('milena') ||
      nameLower.contains('yuri');

  if (hasHighQualityWebVoice) {
    _speakWithWebSpeech(text: text, locale: locale, speed: speed, onFinished: onFinished);
    return;
  }

  // Otherwise try Google TTS MP3 with no-referrer synchronously, with error handler
  // falling back cleanly to Web Speech.
  try {
    _activeAudio?.pause();
    final audio = web.HTMLAudioElement()
      ..setAttribute('referrerpolicy', 'no-referrer')
      ..src = googleMp3Url;
    _activeAudio = audio;
    audio.onEnded.first.then((_) => onFinished?.call()).catchError((_) {});
    audio.play().toDart.catchError((_) {
      _speakWithWebSpeech(text: text, locale: locale, speed: speed, onFinished: onFinished);
      return null;
    });
  } catch (_) {
    _speakWithWebSpeech(text: text, locale: locale, speed: speed, onFinished: onFinished);
  }
}

void _speakWithWebSpeech({
  required String text,
  required String locale,
  required double speed,
  VoidCallback? onFinished,
}) {
  try {
    final synth = web.window.speechSynthesis;
    _ensureVoicesCached();

    // Only cancel when actively speaking or pending so Safari never stalls!
    if (synth.speaking || synth.pending) {
      synth.cancel();
    }

    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = locale
      ..rate = speed.clamp(0.55, 1.35).toDouble()
      ..pitch = 1.0;

    final bestVoice = _pickBestWebVoice(_cachedVoices, locale);
    if (bestVoice != null) {
      utterance.voice = bestVoice;
    }

    var completed = false;
    void markDone() {
      if (completed) return;
      completed = true;
      _safetyFallbackTimer?.cancel();
      if (_activeUtterance == utterance) {
        _activeUtterance = null;
      }
      onFinished?.call();
    }

    utterance.onend = ((web.Event _) => markDone()).toJS;
    utterance.onerror = ((web.Event _) => markDone()).toJS;

    // Hold strong global reference against WebKit GC.
    _activeUtterance = utterance;
    synth.speak(utterance);

    // Safety ceiling timer in case iOS Safari skips onend for backgrounded tabs.
    final words = text.split(RegExp(r'\s+')).length;
    final estMs = (words * 460 / speed).round().clamp(900, 9500);
    _safetyFallbackTimer = Timer(Duration(milliseconds: estMs), markDone);
  } catch (_) {
    onFinished?.call();
  }
}

void stopWebTts() {
  _safetyFallbackTimer?.cancel();
  _activeUtterance = null;
  try {
    _activeAudio?.pause();
    _activeAudio = null;
  } catch (_) {}
  try {
    final synth = web.window.speechSynthesis;
    if (synth.speaking || synth.pending) {
      synth.cancel();
    }
  } catch (_) {}
}

web.SpeechSynthesisVoice? _pickBestWebVoice(
  List<web.SpeechSynthesisVoice> voices,
  String targetLocale,
) {
  final langPrefix = targetLocale.split('-').first.toLowerCase();
  web.SpeechSynthesisVoice? best;
  var bestScore = -999;

  for (final v in voices) {
    final lang = v.lang.toLowerCase();
    if (!lang.startsWith(langPrefix)) continue;

    final name = v.name.toLowerCase();
    var score = 0;
    if (name.contains('google')) score += 120;
    if (name.contains('enhanced')) score += 110;
    if (name.contains('siri')) score += 100;
    if (name.contains('milena')) score += 95;
    if (name.contains('yuri')) score += 90;
    if (name.contains('natural')) score += 90;
    if (name.contains('online')) score += 85;
    if (name.contains('neural')) score += 80;
    if (name.contains('svetlana')) score += 75;
    if (name.contains('irina') || name.contains('pavel')) score -= 60;
    if (!v.localService) score += 20;

    if (score > bestScore) {
      bestScore = score;
      best = v;
    }
  }
  return best;
}
