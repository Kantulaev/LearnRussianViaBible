import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/utils/app_logger.dart';

void main() {
  group('AppLogger', () {
    late List<(LogLevel, String, String, Object?)> captured;
    late AppLogger.LogHandler previousHandler;
    late LogLevel previousLevel;

    setUp(() {
      previousHandler = AppLogger.handler;
      previousLevel = AppLogger.minimumLevel;
      captured = [];
      AppLogger.minimumLevel = LogLevel.debug;
      AppLogger.handler = (level, tag, message, error, stackTrace) {
        captured.add((level, tag, message, error));
      };
    });

    tearDown(() {
      AppLogger.handler = previousHandler;
      AppLogger.minimumLevel = previousLevel;
    });

    test('routes every level through the pluggable handler', () {
      AppLogger.debug('tag', 'd');
      AppLogger.info('tag', 'i');
      AppLogger.warn('tag', 'w', StateError('boom'));
      AppLogger.error('tag', 'e', StateError('bang'), StackTrace.empty);

      expect(captured.map((e) => e.$1).toList(), [
        LogLevel.debug,
        LogLevel.info,
        LogLevel.warning,
        LogLevel.error,
      ]);
      expect(captured[2].$4, isA<StateError>());
    });

    test('ignoreError logs a debug breadcrumb instead of silence', () {
      ignoreError(Exception('transient'));

      expect(captured, hasLength(1));
      expect(captured.first.$1, LogLevel.debug);
      expect(captured.first.$3, contains('transient'));
    });
  });
}
