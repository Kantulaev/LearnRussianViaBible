import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_providers.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../data/audio_loop_state.dart';

class AudioLoopController extends Notifier<AudioLoopState> {
  int _runGeneration = 0;
  Timer? _sleepTimerHandle;

  @override
  AudioLoopState build() {
    ref.onDispose(() {
      _runGeneration++;
      _sleepTimerHandle?.cancel();
    });
    return const AudioLoopState();
  }

  Future<void> loadVerses({
    required List<ParallelVersePair> verses,
    required String title,
    int startIndex = 0,
  }) async {
    stop();
    state = AudioLoopState(
      verses: verses,
      title: title,
      currentIndex: startIndex.clamp(0, verses.isEmpty ? 0 : verses.length - 1),
    );
    await _configureAudioSession();
  }

  Future<void> _configureAudioSession() async {
    if (kIsWeb) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      await session.setActive(true);
    } catch (_) {
      // Desktop/unsupported platforms gracefully ignore audio_session errors.
    }
  }

  void togglePlayPause() {
    if (state.isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void play() {
    if (state.verses.isEmpty) return;
    _runGeneration++;
    final gen = _runGeneration;
    state = state.copyWith(isPlaying: true);
    _runLoop(gen);
  }

  void pause() {
    _runGeneration++;
    ref.read(audioServiceProvider).stop();
    state = state.copyWith(isPlaying: false, phase: LoopPhase.idle);
  }

  void stop() {
    _runGeneration++;
    _sleepTimerHandle?.cancel();
    ref.read(audioServiceProvider).stop();
    state = state.copyWith(isPlaying: false, phase: LoopPhase.idle);
  }

  void nextVerse() {
    if (state.verses.isEmpty) return;
    final nextIdx = (state.currentIndex + 1) % state.verses.length;
    final wasPlaying = state.isPlaying;
    pause();
    state = state.copyWith(currentIndex: nextIdx, currentRepeat: 1);
    if (wasPlaying) play();
  }

  void previousVerse() {
    if (state.verses.isEmpty) return;
    final prevIdx = state.currentIndex > 0
        ? state.currentIndex - 1
        : state.verses.length - 1;
    final wasPlaying = state.isPlaying;
    pause();
    state = state.copyWith(currentIndex: prevIdx, currentRepeat: 1);
    if (wasPlaying) play();
  }

  void repeatCurrentVerse() {
    final wasPlaying = state.isPlaying;
    pause();
    state = state.copyWith(currentRepeat: 1);
    if (wasPlaying) play();
  }

  void toggleIncludeBridge() =>
      state = state.copyWith(includeBridge: !state.includeBridge);

  void setSilenceSeconds(int seconds) =>
      state = state.copyWith(silenceSeconds: seconds);

  void setRepeatPerVerse(int count) =>
      state = state.copyWith(repeatPerVerse: count);

  void setSleepTimer(SleepTimerOption option) {
    _sleepTimerHandle?.cancel();
    state = state.copyWith(sleepTimer: option);
    if (option.duration != null) {
      _sleepTimerHandle = Timer(option.duration!, pause);
    }
  }

  Future<void> _runLoop(int gen) async {
    final audio = ref.read(audioServiceProvider);

    while (gen == _runGeneration && state.isPlaying) {
      final verse = state.currentVerse;
      if (verse == null) break;

      for (var rep = state.currentRepeat; rep <= state.repeatPerVerse; rep++) {
        if (gen != _runGeneration || !state.isPlaying) return;
        state = state.copyWith(currentRepeat: rep);

        // 1. Optional Bridge Verse (English 1.0x)
        if (state.includeBridge && verse.bridgeText.isNotEmpty) {
          state = state.copyWith(phase: LoopPhase.bridge);
          await audio.speak(verse.bridgeText, languageCode: 'eng', speed: 1.0);
          if (!await _waitEstimate(gen, verse.bridgeText, 1.0)) return;
          state = state.copyWith(phase: LoopPhase.gap);
          if (!await _delay(gen, const Duration(milliseconds: 800))) return;
        }

        // 2. Slow Target Verse (Russian 0.70x)
        state = state.copyWith(phase: LoopPhase.slowTarget);
        await audio.speak(verse.targetText, languageCode: 'rus', speed: 0.70);
        if (!await _waitEstimate(gen, verse.targetText, 0.70)) return;

        // 3. Shadowing Silence Pause
        state = state.copyWith(phase: LoopPhase.shadowSilence);
        if (!await _delay(gen, Duration(seconds: state.silenceSeconds))) {
          return;
        }

        // 4. Natural Target Verse (Russian 1.0x)
        state = state.copyWith(phase: LoopPhase.naturalTarget);
        await audio.speak(verse.targetText, languageCode: 'rus', speed: 1.0);
        if (!await _waitEstimate(gen, verse.targetText, 1.0)) return;
        if (!await _delay(gen, const Duration(milliseconds: 900))) return;
      }

      if (gen != _runGeneration || !state.isPlaying) return;

      final isLast = state.currentIndex >= state.verses.length - 1;
      if (isLast && state.sleepTimer == SleepTimerOption.endOfChapter) {
        pause();
        return;
      }

      final nextIdx = isLast ? 0 : state.currentIndex + 1;
      state = state.copyWith(currentIndex: nextIdx, currentRepeat: 1);
    }
  }

  Future<bool> _waitEstimate(int gen, String text, double speed) async {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final baseMs = (words * 420 / speed).round().clamp(1400, 12000);
    return _delay(gen, Duration(milliseconds: baseMs));
  }

  Future<bool> _delay(int gen, Duration duration) async {
    await Future<void>.delayed(duration);
    return gen == _runGeneration && state.isPlaying;
  }
}

final audioLoopProvider =
    NotifierProvider<AudioLoopController, AudioLoopState>(
  AudioLoopController.new,
);
