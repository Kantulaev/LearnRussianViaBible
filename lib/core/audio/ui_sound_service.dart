import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bible_api/providers/bible_providers.dart';
import 'wav_synth_generator.dart';

@immutable
class UiSoundSettingsState {
  const UiSoundSettingsState({
    this.soundEffectsEnabled = true,
    this.soundEffectsVolume = 0.75,
  });

  final bool soundEffectsEnabled;
  final double soundEffectsVolume;

  UiSoundSettingsState copyWith({
    bool? soundEffectsEnabled,
    double? soundEffectsVolume,
  }) {
    return UiSoundSettingsState(
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      soundEffectsVolume: soundEffectsVolume ?? this.soundEffectsVolume,
    );
  }
}

class UiSoundSettingsNotifier extends Notifier<UiSoundSettingsState> {
  static const _kEnabled = 'ui_sfx_enabled';
  static const _kVolume = 'ui_sfx_volume';

  @override
  UiSoundSettingsState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return const UiSoundSettingsState();
    return UiSoundSettingsState(
      soundEffectsEnabled: prefs.getBool(_kEnabled) ?? true,
      soundEffectsVolume: (prefs.getDouble(_kVolume) ?? 0.75).clamp(0.0, 1.0),
    );
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(soundEffectsEnabled: enabled);
    await ref.read(sharedPreferencesProvider)?.setBool(_kEnabled, enabled);
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(soundEffectsVolume: clamped);
    await ref.read(sharedPreferencesProvider)?.setDouble(_kVolume, clamped);
  }
}

final uiSoundSettingsProvider =
    NotifierProvider<UiSoundSettingsNotifier, UiSoundSettingsState>(
  UiSoundSettingsNotifier.new,
);

/// Low-latency polyphonic UI SFX service playing pure-Dart synthesized WAV
/// buffers via a 5-player round-robin pool with `mixWithOthers` audio focus
/// so sound effects never interrupt Russian Neural TTS playback.
class UiSoundService {
  UiSoundService({required this.readSettings}) {
    _buffers = WavSynthGenerator.generateAll();
  }

  final UiSoundSettingsState Function() readSettings;
  late final Map<UiSoundEffect, Uint8List> _buffers;

  static const int _poolSize = 5;
  final List<AudioPlayer> _pool = [];
  int _nextIndex = 0;
  bool _contextConfigured = false;

  Future<void> _ensurePool() async {
    if (_pool.isNotEmpty) return;
    if (!_contextConfigured) {
      _contextConfigured = true;
      if (!kIsWeb) {
        try {
          await AudioPlayer.global.setAudioContext(
            AudioContext(
              android: const AudioContextAndroid(
                audioFocus: AndroidAudioFocus.none,
                contentType: AndroidContentType.sonification,
                usageType: AndroidUsageType.game,
              ),
              iOS: AudioContextIOS(
                category: AVAudioSessionCategory.playback,
                options: const {AVAudioSessionOptions.mixWithOthers},
              ),
            ),
          );
        } catch (_) {}
      }
    }

    for (var i = 0; i < _poolSize; i++) {
      final p = AudioPlayer();
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        try {
          await p.setPlayerMode(PlayerMode.lowLatency);
        } catch (_) {}
      }
      _pool.add(p);
    }
  }

  Future<void> play(UiSoundEffect effect) async {
    _triggerHaptic(effect);

    final settings = readSettings();
    if (!settings.soundEffectsEnabled || settings.soundEffectsVolume <= 0.01) {
      return;
    }

    final bytes = _buffers[effect];
    if (bytes == null) return;

    try {
      await _ensurePool();
      if (_pool.isEmpty) return;
      final player = _pool[_nextIndex % _pool.length];
      _nextIndex++;
      await player.setVolume(settings.soundEffectsVolume);
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {
      // Gracefully ignore missing audio channel in headless/test environments.
    }
  }

  /// Plays the appropriate chime based on current consecutive answer streak.
  Future<void> playCorrectForCombo(int comboCount) {
    if (comboCount >= 5) return play(UiSoundEffect.combo3);
    if (comboCount >= 3) return play(UiSoundEffect.combo2);
    if (comboCount >= 2) return play(UiSoundEffect.combo1);
    return play(UiSoundEffect.correct);
  }

  Future<void> playWrong() => play(UiSoundEffect.wrong);
  Future<void> playChipPick() => play(UiSoundEffect.chipPick);
  Future<void> playChipReturn() => play(UiSoundEffect.chipReturn);
  Future<void> playLessonComplete() => play(UiSoundEffect.lessonComplete);

  void _triggerHaptic(UiSoundEffect effect) {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    switch (effect) {
      case UiSoundEffect.tapSoft:
      case UiSoundEffect.chipPick:
      case UiSoundEffect.chipReturn:
      case UiSoundEffect.wordPeek:
      case UiSoundEffect.mascotBoop:
        HapticFeedback.selectionClick();
      case UiSoundEffect.correct:
      case UiSoundEffect.combo1:
      case UiSoundEffect.combo2:
      case UiSoundEffect.combo3:
        HapticFeedback.lightImpact();
      case UiSoundEffect.wrong:
      case UiSoundEffect.lessonComplete:
      case UiSoundEffect.chestOpen:
        HapticFeedback.mediumImpact();
    }
  }

  Future<void> dispose() async {
    for (final p in _pool) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _pool.clear();
  }
}

final uiSoundServiceProvider = Provider<UiSoundService>((ref) {
  final service = UiSoundService(
    readSettings: () => ref.read(uiSoundSettingsProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
