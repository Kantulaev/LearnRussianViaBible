import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/learning_path/providers/progression_provider.dart';
import 'audio_service.dart';
import 'edge_tts_client.dart';
import 'neural_tts_service.dart';

@immutable
class TtsPlaybackState {
  const TtsPlaybackState({
    this.isPlaying = false,
    this.isLoading = false,
    this.currentlySpeakingId,
    this.selectedVoice = RussianNeuralVoice.googleHd,
    this.autoPlayEnabled = true,
    this.slowSpeedRate = 0.68,
  });

  final bool isPlaying;
  final bool isLoading;
  final String? currentlySpeakingId;
  final RussianNeuralVoice selectedVoice;
  final bool autoPlayEnabled;
  final double slowSpeedRate;

  bool isSpeaking(String id) =>
      (isPlaying || isLoading) && currentlySpeakingId == id;

  TtsPlaybackState copyWith({
    bool? isPlaying,
    bool? isLoading,
    String? currentlySpeakingId,
    bool clearSpeakingId = false,
    RussianNeuralVoice? selectedVoice,
    bool? autoPlayEnabled,
    double? slowSpeedRate,
  }) {
    return TtsPlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      currentlySpeakingId: clearSpeakingId
          ? null
          : (currentlySpeakingId ?? this.currentlySpeakingId),
      selectedVoice: selectedVoice ?? this.selectedVoice,
      autoPlayEnabled: autoPlayEnabled ?? this.autoPlayEnabled,
      slowSpeedRate: slowSpeedRate ?? this.slowSpeedRate,
    );
  }
}

class TtsPlaybackNotifier extends Notifier<TtsPlaybackState> {
  @override
  TtsPlaybackState build() => const TtsPlaybackState();

  void updatePlayback({
    required bool isPlaying,
    required bool isLoading,
    String? speakingId,
  }) {
    final becamePlaying = !state.isPlaying && isPlaying;
    state = state.copyWith(
      isPlaying: isPlaying,
      isLoading: isLoading,
      currentlySpeakingId: speakingId,
      clearSpeakingId: speakingId == null,
    );
    if (becamePlaying) {
      Future.microtask(() {
        try {
          ref.read(progressionProvider.notifier).recordTtsListened();
        } catch (_) {}
      });
    }
  }

  void setVoice(RussianNeuralVoice voice) {
    state = state.copyWith(selectedVoice: voice);
    final service = ref.read(audioServiceProvider);
    if (service is NeuralTtsService) {
      service.setSelectedVoice(voice);
    }
  }

  void setAutoPlay(bool enabled) {
    state = state.copyWith(autoPlayEnabled: enabled);
    final service = ref.read(audioServiceProvider);
    if (service is NeuralTtsService) {
      service.autoPlayEnabled = enabled;
    }
  }

  void setSlowSpeedRate(double rate) {
    state = state.copyWith(slowSpeedRate: rate);
    final service = ref.read(audioServiceProvider);
    if (service is NeuralTtsService) {
      service.slowSpeedRate = rate;
    }
  }
}

final ttsPlaybackProvider =
    NotifierProvider<TtsPlaybackNotifier, TtsPlaybackState>(
  TtsPlaybackNotifier.new,
);

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = NeuralTtsService(
    onStateChanged: ({
      required bool isPlaying,
      required bool isLoading,
      String? speakingId,
    }) {
      ref.read(ttsPlaybackProvider.notifier).updatePlayback(
            isPlaying: isPlaying,
            isLoading: isLoading,
            speakingId: speakingId,
          );
    },
  );
  ref.onDispose(service.dispose);
  return service;
});
