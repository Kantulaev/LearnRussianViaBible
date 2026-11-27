import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/audio/edge_tts_client.dart';
import 'package:bible_game/core/audio/neural_tts_service.dart';

class _FailingEdgeClient extends EdgeTtsClient {
  @override
  Future<Uint8List> synthesize({
    required String text,
    required RussianNeuralVoice voice,
    required double speed,
    Duration timeout = const Duration(seconds: 3),
  }) {
    throw StateError('Simulated offline Edge TTS');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NeuralTtsService', () {
    test('selectBestRussianVoice ranks neural/natural ru-RU voices highest', () {
      final voices = [
        {'name': 'en-US-Default', 'locale': 'en-US'},
        {'name': 'ru-RU-Standard-A', 'locale': 'ru-RU'},
        {'name': 'Microsoft Svetlana Online (Natural) - Russian', 'locale': 'ru-RU'},
        {'name': 'Google русский', 'locale': 'ru-RU'},
      ];

      final best = NeuralTtsService.selectBestRussianVoice(voices);
      expect(best, isNotNull);
      expect(best!['name'], contains('Svetlana'));
      expect(best['locale'], 'ru-RU');
    });

    test('buildCacheKey normalizes stress marks and separates slow vs normal', () {
      final k1 = NeuralTtsService.buildCacheKey(
        voiceId: 'ru-RU-SvetlanaNeural',
        speed: 1.0,
        text: 'В нача́ле',
      );
      final k2 = NeuralTtsService.buildCacheKey(
        voiceId: 'ru-RU-SvetlanaNeural',
        speed: 1.0,
        text: 'в начале',
      );
      final kSlow = NeuralTtsService.buildCacheKey(
        voiceId: 'ru-RU-SvetlanaNeural',
        speed: 0.68,
        text: 'В начале',
      );

      expect(k1, equals(k2));
      expect(k1, isNot(equals(kSlow)));
    });

    test('falls back cleanly when Edge TTS fails without throwing', () async {
      bool? lastPlaying;
      final service = NeuralTtsService(
        edgeClient: _FailingEdgeClient(),
        onStateChanged: ({
          required bool isPlaying,
          required bool isLoading,
          String? speakingId,
        }) {
          lastPlaying = isPlaying;
        },
      );

      await service.speak('Свет', languageCode: 'rus', speed: 1.0);
      // Should not throw and should cleanly report state
      expect(lastPlaying, isNotNull);
      await service.dispose();
    });
  });
}
