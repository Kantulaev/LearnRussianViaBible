import 'package:flutter/foundation.dart';

/// Minimal, level-aware logging facade for the whole app.
///
/// Replaces scattered `print`/`debugPrint` calls and silent exception
/// swallowing with a single, testable seam:
/// * in debug builds messages go through [debugPrint] (so they are captured
///   by test harnesses and DevTools),
/// * in release builds only warnings and errors are emitted, keeping user
///   privacy and log noise under control.
///
/// The static [handler] can be overridden (e.g. to forward to Crashlytics or
/// an in-memory buffer in tests) without touching call sites.
abstract final class AppLogger {
  /// Signature for pluggable log sinks.
  typedef LogHandler = void Function(
    LogLevel level,
    String tag,
    String message,
    Object? error,
    StackTrace? stackTrace,
  );

  /// Active sink. Defaults to a console handler filtered by [minimumLevel].
  static LogHandler handler = _defaultHandler;

  /// Messages below this level are dropped by the default handler.
  static LogLevel minimumLevel =
      kReleaseMode ? LogLevel.warning : LogLevel.debug;

  static void debug(String tag, String message) =>
      _emit(LogLevel.debug, tag, message, null, null);

  static void info(String tag, String message) =>
      _emit(LogLevel.info, tag, message, null, null);

  static void warn(String tag, String message, [Object? error]) =>
      _emit(LogLevel.warning, tag, message, error, null);

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) =>
      _emit(LogLevel.error, tag, message, error, stackTrace);

  static void _emit(
    LogLevel level,
    String tag,
    String message,
    Object? error,
    StackTrace? stackTrace,
  ) {
    handler(level, tag, message, error, stackTrace);
  }

  static void _defaultHandler(
    LogLevel level,
    String tag,
    String message,
    Object? error,
    StackTrace? stackTrace,
  ) {
    if (level.index < minimumLevel.index) return;
    final buffer = StringBuffer('[${level.name.toUpperCase()}][$tag] $message');
    if (error != null) buffer.write(' | error: $error');
    debugPrint(buffer.toString());
    if (stackTrace != null && level == LogLevel.error) {
      debugPrint(stackTrace.toString());
    }
  }
}

/// Severity levels understood by [AppLogger].
enum LogLevel { debug, info, warning, error }

/// Convenience used in `catch` blocks that intentionally swallow non-critical
/// failures (best-effort persistence, telemetry, optional resources).
///
/// Keeps behavior identical to `catch (_) {}` while making the intent explicit
/// and leaving a debug-visible breadcrumb instead of total silence.
void ignoreError(Object error, [StackTrace? stackTrace]) {
  AppLogger.debug('ignore', 'Suppressed non-critical error: $error');
}
