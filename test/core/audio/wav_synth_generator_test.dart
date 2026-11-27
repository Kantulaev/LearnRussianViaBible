import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/audio/wav_synth_generator.dart';

void main() {
  group('WavSynthGenerator', () {
    test('synthesizes valid non-silent RIFF/WAVE PCM buffers for every effect',
        () {
      final all = WavSynthGenerator.generateAll();
      expect(all.length, UiSoundEffect.values.length);

      for (final effect in UiSoundEffect.values) {
        final bytes = all[effect]!;
        expect(bytes.length, greaterThan(44), reason: '${effect.name} empty');

        expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
        expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE');
        expect(ascii.decode(bytes.sublist(12, 16)), 'fmt ');
        expect(ascii.decode(bytes.sublist(36, 40)), 'data');

        // Verify non-silent PCM payload
        final bd = ByteData.sublistView(bytes);
        var hasNonZero = false;
        for (var offset = 44; offset + 1 < bytes.length; offset += 2) {
          if (bd.getInt16(offset, Endian.little) != 0) {
            hasNonZero = true;
            break;
          }
        }
        expect(hasNonZero, isTrue, reason: '${effect.name} is silent');
      }
    });
  });
}
