import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Available free Russian neural voices (Google HD default + Edge Neural).
enum RussianNeuralVoice {
  googleHd(
    voiceId: 'google-ru-hd',
    displayName: 'Google HD (Neural)',
    subtitle: 'Free Google natural Russian voice',
  ),
  svetlana(
    voiceId: 'ru-RU-SvetlanaNeural',
    displayName: 'Svetlana (Neural)',
    subtitle: 'Warm, clear female voice',
  ),
  dmitry(
    voiceId: 'ru-RU-DmitryNeural',
    displayName: 'Dmitry (Neural)',
    subtitle: 'Deep, calm male voice',
  );

  const RussianNeuralVoice({
    required this.voiceId,
    required this.displayName,
    required this.subtitle,
  });

  final String voiceId;
  final String displayName;
  final String subtitle;
}

/// Lightweight Dart WebSocket client for Microsoft Edge's free Neural TTS
/// service using SSML `<prosody rate="...">` and MP3 output.
class EdgeTtsClient {
  static const String _trustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _endpoint =
      'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
      '?TrustedClientToken=$_trustedClientToken';

  /// Synthesizes [text] into MP3 bytes using [voice] and [speed] (`1.0` = `+0%`,
  /// `<= 0.75` = `-32%`). Throws on network/timeout so caller can fall back.
  Future<Uint8List> synthesize({
    required String text,
    required RussianNeuralVoice voice,
    required double speed,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final requestId = _randomHex32();
    final wsUrl = '$_endpoint&ConnectionId=$requestId';
    final channel = WebSocketChannel.connect(Uri.parse(wsUrl));

    try {
      await channel.ready.timeout(timeout);

      final timestamp = DateTime.now().toUtc().toIso8601String();
      final configMessage = 'X-Timestamp:$timestamp\r\n'
          'Content-Type:application/json; charset=utf-8\r\n'
          'Path:speech.config\r\n\r\n'
          '{"context":{"synthesis":{"audio":{"metadataoptions":{'
          '"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},'
          '"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}';
      channel.sink.add(configMessage);

      final prosodyRate = speed <= 0.78 ? '-32%' : '+0%';
      final escaped = const HtmlEscape(HtmlEscapeMode.element).convert(text);
      final ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='ru-RU'>"
          "<voice name='${voice.voiceId}'>"
          "<prosody pitch='+0Hz' rate='$prosodyRate' volume='+0%'>$escaped</prosody>"
          '</voice></speak>';

      final ssmlMessage = 'X-RequestId:$requestId\r\n'
          'Content-Type:application/ssml+xml\r\n'
          'X-Timestamp:${timestamp}Z\r\n'
          'Path:ssml\r\n\r\n'
          '$ssml';
      channel.sink.add(ssmlMessage);

      final audioBuffer = BytesBuilder(copy: false);
      final completer = Completer<Uint8List>();

      late final StreamSubscription<dynamic> sub;
      sub = channel.stream.listen(
        (dynamic data) {
          if (data is String) {
            if (data.contains('Path:turn.end')) {
              if (!completer.isCompleted) {
                completer.complete(audioBuffer.toBytes());
              }
            }
          } else if (data is List<int>) {
            final bytes = data is Uint8List ? data : Uint8List.fromList(data);
            if (bytes.length > 2) {
              final headerLen = (bytes[0] << 8) | bytes[1];
              final payloadStart = 2 + headerLen;
              if (payloadStart < bytes.length) {
                audioBuffer.add(bytes.sublist(payloadStart));
              }
            }
          }
        },
        onError: (Object err) {
          if (!completer.isCompleted) {
            completer.completeError(err);
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete(audioBuffer.toBytes());
          }
        },
      );

      final result = await completer.future.timeout(timeout);
      await sub.cancel();
      if (result.isEmpty) {
        throw StateError('Empty Edge TTS audio payload');
      }
      return result;
    } finally {
      await channel.sink.close();
    }
  }

  static String _randomHex32() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
