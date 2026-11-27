import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Remote Config defaults so the app always works offline or before fetch.
@immutable
class RemoteFeatureConfig {
  const RemoteFeatureConfig({
    this.defaultDailyXpGoal = 50,
    this.recommendedBridgeId = 'BSB',
    this.recommendedTargetId = 'rus_syn',
    this.heartRegenMinutes = 20,
    this.announcementBanner = '',
  });

  final int defaultDailyXpGoal;
  final String recommendedBridgeId;
  final String recommendedTargetId;
  final int heartRegenMinutes;
  final String announcementBanner;
}

/// Free Spark-tier Firebase telemetry wrapper (Analytics, Crashlytics,
/// Performance Monitoring, and Remote Config) with safe platform guards across
/// Android, iOS, macOS, Web, and Windows.
class FirebaseTelemetryService {
  FirebaseTelemetryService({bool enabled = true}) : this._internal(enabled);

  FirebaseTelemetryService._internal(this._enabled);

  final bool _enabled;
  RemoteFeatureConfig _remoteConfig = const RemoteFeatureConfig();

  RemoteFeatureConfig get remoteConfig => _remoteConfig;

  bool get _supportsAnalytics =>
      _enabled &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  bool get _supportsCrashlytics =>
      _enabled &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  bool get _supportsPerformance =>
      _enabled &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  NavigatorObserver? createRouteObserver() {
    if (!_supportsAnalytics) return null;
    try {
      return FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance);
    } catch (_) {
      return null;
    }
  }

  Future<void> initialize() async {
    if (!_enabled) return;

    if (_supportsCrashlytics) {
      try {
        await FirebaseCrashlytics.instance
            .setCrashlyticsCollectionEnabled(!kDebugMode);
        FlutterError.onError =
            FirebaseCrashlytics.instance.recordFlutterFatalError;
        PlatformDispatcher.instance.onError = (error, stack) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
          return true;
        };
      } catch (_) {}
    }

    if (_supportsPerformance) {
      try {
        await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
      } catch (_) {}
    }

    // Remote Config (100% free on Spark, 12-hour cache interval to minimize network)
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );
      await rc.setDefaults(const {
        'default_daily_xp_goal': 50,
        'recommended_bridge_id': 'BSB',
        'recommended_target_id': 'rus_syn',
        'heart_regen_minutes': 20,
        'announcement_banner': '',
      });
      await rc.fetchAndActivate();
      _remoteConfig = RemoteFeatureConfig(
        defaultDailyXpGoal: rc.getInt('default_daily_xp_goal'),
        recommendedBridgeId: rc.getString('recommended_bridge_id'),
        recommendedTargetId: rc.getString('recommended_target_id'),
        heartRegenMinutes: rc.getInt('heart_regen_minutes'),
        announcementBanner: rc.getString('announcement_banner'),
      );
    } catch (_) {
      // Keep safe defaults offline.
    }
  }

  Future<void> setUserIdentity(String? uid) async {
    if (_supportsAnalytics) {
      try {
        await FirebaseAnalytics.instance.setUserId(id: uid);
      } catch (_) {}
    }
    if (_supportsCrashlytics && uid != null) {
      try {
        await FirebaseCrashlytics.instance.setUserIdentifier(uid);
      } catch (_) {}
    }
  }

  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!_supportsAnalytics) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (_) {}
  }

  Future<void> logLoginGoogle() async {
    if (!_supportsAnalytics) return;
    try {
      await FirebaseAnalytics.instance.logLogin(loginMethod: 'google');
    } catch (_) {}
  }

  Future<void> logLessonCompleted({
    required String bookId,
    required int chapter,
    required int xpEarned,
    required int accuracyPct,
  }) {
    return logEvent(
      'lesson_completed',
      parameters: {
        'book_id': bookId,
        'chapter': chapter,
        'xp_earned': xpEarned,
        'accuracy_pct': accuracyPct,
      },
    );
  }

  Future<T> traceAsync<T>(
    String traceName,
    Future<T> Function() operation,
  ) async {
    if (!_supportsPerformance) return operation();
    Trace? trace;
    try {
      trace = FirebasePerformance.instance.newTrace(traceName);
      await trace.start();
    } catch (_) {
      trace = null;
    }
    try {
      return await operation();
    } finally {
      try {
        await trace?.stop();
      } catch (_) {}
    }
  }
}
