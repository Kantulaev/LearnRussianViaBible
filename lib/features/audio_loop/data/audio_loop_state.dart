import 'package:flutter/foundation.dart';

import '../../bible_api/data/models/bible_models.dart';

enum LoopPhase {
  idle('Ready'),
  bridge('Bridge (English)'),
  gap('Next...'),
  slowTarget('Slow Russian'),
  shadowSilence('Your Turn to Speak'),
  naturalTarget('Natural Russian');

  const LoopPhase(this.label);
  final String label;
}

enum SleepTimerOption {
  off('Off', null),
  tenMinutes('10 min', Duration(minutes: 10)),
  twentyMinutes('20 min', Duration(minutes: 20)),
  endOfChapter('End of Chapter', null);

  const SleepTimerOption(this.label, this.duration);
  final String label;
  final Duration? duration;
}

@immutable
class AudioLoopState {
  const AudioLoopState({
    this.verses = const [],
    this.currentIndex = 0,
    this.isPlaying = false,
    this.phase = LoopPhase.idle,
    this.includeBridge = true,
    this.silenceSeconds = 3,
    this.repeatPerVerse = 1,
    this.currentRepeat = 1,
    this.sleepTimer = SleepTimerOption.off,
    this.title = 'Commute Mode',
  });

  final List<ParallelVersePair> verses;
  final int currentIndex;
  final bool isPlaying;
  final LoopPhase phase;
  final bool includeBridge;
  final int silenceSeconds;
  final int repeatPerVerse;
  final int currentRepeat;
  final SleepTimerOption sleepTimer;
  final String title;

  ParallelVersePair? get currentVerse =>
      currentIndex >= 0 && currentIndex < verses.length
          ? verses[currentIndex]
          : null;

  AudioLoopState copyWith({
    List<ParallelVersePair>? verses,
    int? currentIndex,
    bool? isPlaying,
    LoopPhase? phase,
    bool? includeBridge,
    int? silenceSeconds,
    int? repeatPerVerse,
    int? currentRepeat,
    SleepTimerOption? sleepTimer,
    String? title,
  }) {
    return AudioLoopState(
      verses: verses ?? this.verses,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      phase: phase ?? this.phase,
      includeBridge: includeBridge ?? this.includeBridge,
      silenceSeconds: silenceSeconds ?? this.silenceSeconds,
      repeatPerVerse: repeatPerVerse ?? this.repeatPerVerse,
      currentRepeat: currentRepeat ?? this.currentRepeat,
      sleepTimer: sleepTimer ?? this.sleepTimer,
      title: title ?? this.title,
    );
  }
}
