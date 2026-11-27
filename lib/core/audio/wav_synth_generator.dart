import 'dart:math' as math;
import 'dart:typed_data';

/// Tactile micro-sound effects synthesized purely in Dart (no external assets).
enum UiSoundEffect {
  tapSoft,
  chipPick,
  chipReturn,
  wordPeek,
  correct,
  combo1,
  combo2,
  combo3,
  wrong,
  lessonComplete,
  chestOpen,
  mascotBoop,
}

/// Pure-Dart 16-bit mono PCM RIFF/WAV synthesizer (22050 Hz) using layered
/// sine + triangle harmonics, smooth ADSR envelopes, and gentle pitch glides.
///
/// 100% Web-safe (uses only `dart:math` and `dart:typed_data`).
abstract final class WavSynthGenerator {
  static const int sampleRate = 22050;

  /// Generates all [UiSoundEffect] WAV buffers in memory (< 15 ms).
  static Map<UiSoundEffect, Uint8List> generateAll() {
    return {
      UiSoundEffect.tapSoft: _encodeWav(
        _synthGlide(
          durationMs: 45,
          fStart: 560,
          fEnd: 420,
          amp: 0.22,
          decayRate: 48,
        ),
      ),
      UiSoundEffect.chipPick: _encodeWav(
        _synthGlide(
          durationMs: 65,
          fStart: 523.25, // C5
          fEnd: 659.25, // E5
          amp: 0.30,
          decayRate: 30,
          harmonicMix: 0.25,
        ),
      ),
      UiSoundEffect.chipReturn: _encodeWav(
        _synthGlide(
          durationMs: 60,
          fStart: 659.25, // E5
          fEnd: 523.25, // C5
          amp: 0.24,
          decayRate: 32,
          harmonicMix: 0.18,
        ),
      ),
      UiSoundEffect.wordPeek: _encodeWav(
        _synthNotes([
          (freq: 1046.5, startMs: 0, durMs: 55, amp: 0.22, harmonic: 0.3),
        ]),
      ),
      UiSoundEffect.correct: _encodeWav(
        _synthNotes([
          (freq: 523.25, startMs: 0, durMs: 110, amp: 0.34, harmonic: 0.3), // C5
          (freq: 783.99, startMs: 80, durMs: 180, amp: 0.38, harmonic: 0.35), // G5
        ]),
      ),
      UiSoundEffect.combo1: _encodeWav(
        _synthNotes([
          (freq: 587.33, startMs: 0, durMs: 110, amp: 0.34, harmonic: 0.32), // D5
          (freq: 880.00, startMs: 80, durMs: 200, amp: 0.40, harmonic: 0.35), // A5
        ]),
      ),
      UiSoundEffect.combo2: _encodeWav(
        _synthNotes([
          (freq: 659.25, startMs: 0, durMs: 110, amp: 0.35, harmonic: 0.32), // E5
          (freq: 987.77, startMs: 80, durMs: 200, amp: 0.40, harmonic: 0.38), // B5
        ]),
      ),
      UiSoundEffect.combo3: _encodeWav(
        _synthNotes([
          (freq: 783.99, startMs: 0, durMs: 110, amp: 0.36, harmonic: 0.35), // G5
          (freq: 1174.66, startMs: 80, durMs: 210, amp: 0.42, harmonic: 0.40), // D6
        ]),
      ),
      UiSoundEffect.wrong: _encodeWav(
        _synthNotes([
          (freq: 329.63, startMs: 0, durMs: 110, amp: 0.28, harmonic: 0.12), // E4
          (freq: 261.63, startMs: 95, durMs: 145, amp: 0.28, harmonic: 0.10), // C4
        ]),
      ),
      UiSoundEffect.lessonComplete: _encodeWav(
        _synthNotes([
          (freq: 523.25, startMs: 0, durMs: 160, amp: 0.32, harmonic: 0.30), // C5
          (freq: 659.25, startMs: 110, durMs: 170, amp: 0.34, harmonic: 0.30), // E5
          (freq: 783.99, startMs: 220, durMs: 190, amp: 0.36, harmonic: 0.32), // G5
          (freq: 1046.50, startMs: 340, durMs: 510, amp: 0.42, harmonic: 0.36), // C6
        ]),
      ),
      UiSoundEffect.chestOpen: _encodeWav(
        _synthNotes([
          (freq: 587.33, startMs: 0, durMs: 120, amp: 0.28, harmonic: 0.35),
          (freq: 739.99, startMs: 75, durMs: 130, amp: 0.30, harmonic: 0.35),
          (freq: 880.00, startMs: 150, durMs: 150, amp: 0.32, harmonic: 0.38),
          (freq: 1174.66, startMs: 230, durMs: 320, amp: 0.36, harmonic: 0.40),
        ]),
      ),
      UiSoundEffect.mascotBoop: _encodeWav(
        _synthNotes([
          (freq: 680.0, startMs: 0, durMs: 52, amp: 0.26, harmonic: 0.25),
          (freq: 920.0, startMs: 55, durMs: 65, amp: 0.30, harmonic: 0.28),
        ]),
      ),
    };
  }

  static List<double> _synthGlide({
    required int durationMs,
    required double fStart,
    required double fEnd,
    required double amp,
    required double decayRate,
    double harmonicMix = 0.2,
  }) {
    final totalSamples = (sampleRate * durationMs / 1000).round();
    final samples = List<double>.filled(totalSamples, 0.0);
    var phase = 0.0;
    const attackSamples = 88; // ~4 ms smooth attack

    for (var i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final progress = i / math.max(1, totalSamples - 1);
      final freq = fStart + (fEnd - fStart) * progress;
      phase += 2 * math.pi * freq / sampleRate;

      final attack = i < attackSamples ? (i / attackSamples) : 1.0;
      final env = attack * math.exp(-decayRate * t);
      final base = math.sin(phase);
      final tri = _triangleWave(phase * 2.0) * harmonicMix;
      samples[i] = (base + tri) * env * amp;
    }
    return samples;
  }

  static List<double> _synthNotes(
    List<({double freq, int startMs, int durMs, double amp, double harmonic})>
        notes,
  ) {
    var maxMs = 0;
    for (final n in notes) {
      maxMs = math.max(maxMs, n.startMs + n.durMs);
    }
    final totalSamples = (sampleRate * maxMs / 1000).round();
    final mix = List<double>.filled(totalSamples, 0.0);
    const attackSamples = 110; // ~5 ms

    for (final n in notes) {
      final startSample = (sampleRate * n.startMs / 1000).round();
      final noteSamples = (sampleRate * n.durMs / 1000).round();
      final decayRate = 10.5 / (n.durMs / 1000);

      for (var i = 0; i < noteSamples; i++) {
        final idx = startSample + i;
        if (idx >= totalSamples) break;
        final t = i / sampleRate;
        final attack = i < attackSamples ? (i / attackSamples) : 1.0;
        final env = attack * math.exp(-decayRate * t);
        final phase = 2 * math.pi * n.freq * t;
        final fundamental = math.sin(phase);
        final overtone = math.sin(phase * 2.0) * n.harmonic;
        mix[idx] += (fundamental + overtone) * env * n.amp;
      }
    }
    return mix;
  }

  static double _triangleWave(double phase) {
    final norm = (phase / (2 * math.pi)) % 1.0;
    return 4.0 * (norm < 0.5 ? norm : 1.0 - norm) - 1.0;
  }

  /// Encodes normalized floating-point samples (`-1.0..1.0`) into a valid
  /// 16-bit mono PCM RIFF/WAVE [Uint8List].
  static Uint8List _encodeWav(List<double> samples) {
    final dataLength = samples.length * 2;
    final byteData = ByteData(44 + dataLength);

    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        byteData.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    // RIFF header
    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + dataLength, Endian.little);
    writeAscii(8, 'WAVE');

    // fmt chunk
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little); // PCM subchunk size
    byteData.setUint16(20, 1, Endian.little); // PCM format = 1
    byteData.setUint16(22, 1, Endian.little); // Mono = 1
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    byteData.setUint16(32, 2, Endian.little); // BlockAlign
    byteData.setUint16(34, 16, Endian.little); // BitsPerSample

    // data chunk
    writeAscii(36, 'data');
    byteData.setUint32(40, dataLength, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final clamped = samples[i].clamp(-0.98, 0.98);
      final pcm = (clamped * 32767).round();
      byteData.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return byteData.buffer.asUint8List();
  }
}
