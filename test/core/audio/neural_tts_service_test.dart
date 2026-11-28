import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/audio/edge_tts_client.dart';
import 'package:bible_game/core/audio/google_tts_client.dart';
import 'package:bible_game/core/audio/neural_tts_service.dart';

class _FailingGoogleClient extends GoogleTtsClient {
  @override
  Future<Uint8List> synthesize({
    required String text,
    required double speed,
    String languageCode = 'ru',
  }) {
    throw StateError('Simulated offline Google TTS');
  }
}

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
    test('GoogleTtsClient.splitIntoChunks splits long verses on word boundaries', () {
      const longVerse =
          'В начале сотворил Бог небо и землю. Земля же была безвидна и пуста, и тьма над бездною, и Дух Божий носился над водою. И сказал Бог: да будет свет. И стал свет.';
      final chunks = GoogleTtsClient.splitIntoChunks(longVerse, maxLen: 80);
      expect(chunks.length, greaterThan(1));
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(80));
      }
      expect(chunks.join(' '), equals(longVerse));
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

    test('falls back cleanly when cloud TTS clients fail without throwing', () async {
      bool? lastPlaying;
      final service = NeuralTtsService(
        googleClient: _FailingGoogleClient(),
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
