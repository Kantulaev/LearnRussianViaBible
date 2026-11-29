import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/storage/preferences_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/bible_repository.dart';
import '../data/bolls_api_client.dart';
import '../data/models/bible_models.dart';

/// Overridden in `main.dart` with an opened [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// Overridden in `main.dart` with an opened [AppDatabase] instance.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError(
    'appDatabaseProvider must be overridden in ProviderScope.',
  );
});

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return PreferencesService(ref.watch(sharedPreferencesProvider));
});

final bollsApiClientProvider = Provider<BollsApiClient>((ref) {
  return BollsApiClient();
});

final bibleRepositoryProvider = Provider<BibleRepository>((ref) {
  return BibleRepository(
    apiClient: ref.watch(bollsApiClientProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

/// Unified persisted settings notifier for UI, study preferences, and active
/// Bridge + Target Bible translation pair.
class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() {
    return ref.read(preferencesServiceProvider).load();
  }

  Future<void> _update(AppSettingsState next) async {
    state = next;
    await ref.read(preferencesServiceProvider).save(next);
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> toggleTheme(Brightness currentBrightness) => _update(
        state.copyWith(
          themeMode: currentBrightness == Brightness.dark
              ? ThemeMode.light
              : ThemeMode.dark,
        ),
      );

  Future<void> setUiLocale(String localeCode) =>
      _update(state.copyWith(uiLocaleCode: localeCode));

  Future<void> setBridgeTranslation(String translationId) =>
      _update(state.copyWith(bridgeTranslationId: translationId));

  Future<void> setTargetTranslation(String translationId) =>
      _update(state.copyWith(targetTranslationId: translationId));

  Future<void> setShowTransliteration(bool value) =>
      _update(state.copyWith(showTransliteration: false));

  Future<void> setShowStressMarks(bool value) =>
      _update(state.copyWith(showStressMarks: value));

  Future<void> setTtsSpeed(double speed) =>
      _update(state.copyWith(ttsSpeed: speed));

  Future<void> setDailyXpGoal(int goal) =>
      _update(state.copyWith(dailyXpGoal: goal));

  Future<void> setRussianFontFamily(String family) =>
      _update(state.copyWith(russianFontFamily: family));

  Future<void> setRussianFontSize(double size) =>
      _update(state.copyWith(russianFontSize: size.clamp(14.0, 32.0)));

  Future<void> setBridgeFontFamily(String family) =>
      _update(state.copyWith(bridgeFontFamily: family));

  Future<void> setBridgeFontSize(double size) =>
      _update(state.copyWith(bridgeFontSize: size.clamp(12.0, 28.0)));
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);

/// Catalog of all HelloAO Bible translations (cached locally with refresh support).
class AvailableTranslationsNotifier
    extends AsyncNotifier<List<BibleTranslation>> {
  @override
  Future<List<BibleTranslation>> build() {
    return ref.read(bibleRepositoryProvider).getAvailableTranslations();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(bibleRepositoryProvider)
          .getAvailableTranslations(forceRefresh: true),
    );
  }
}

final availableTranslationsProvider = AsyncNotifierProvider<
    AvailableTranslationsNotifier, List<BibleTranslation>>(
  AvailableTranslationsNotifier.new,
);

/// Downloaded offline translations stored in local DB.
class OfflineTranslationsNotifier
    extends AsyncNotifier<List<DownloadedTranslationInfo>> {
  @override
  Future<List<DownloadedTranslationInfo>> build() {
    return ref.read(bibleRepositoryProvider).getOfflineTranslations();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(bibleRepositoryProvider).getOfflineTranslations(),
    );
  }

  Future<void> delete(String translationId) async {
    await ref
        .read(bibleRepositoryProvider)
        .deleteOfflineTranslation(translationId);
    await refresh();
    ref.invalidate(streamCacheStatsProvider);
  }
}

final offlineTranslationsProvider = AsyncNotifierProvider<
    OfflineTranslationsNotifier, List<DownloadedTranslationInfo>>(
  OfflineTranslationsNotifier.new,
);

/// Streamed chapter cache size and chapter count.
final streamCacheStatsProvider =
    FutureProvider<({int sizeBytes, int chapterCount})>((ref) async {
  final repo = ref.watch(bibleRepositoryProvider);
  final sizeBytes = await repo.getStreamCacheSizeBytes();
  final chapterCount = await repo.getStreamCacheChapterCount();
  return (sizeBytes: sizeBytes, chapterCount: chapterCount);
});

/// Download progress & cancellation state per translation ID.
@immutable
class TranslationDownloadProgress {
  const TranslationDownloadProgress({
    required this.progress,
    required this.receivedBytes,
    required this.totalBytes,
  });

  /// Fraction 0.0–1.0, or negative when server omits Content-Length.
  final double progress;
  final int receivedBytes;
  final int totalBytes;
}

class OfflineDownloadController
    extends Notifier<Map<String, TranslationDownloadProgress>> {
  final Map<String, CancelToken> _tokens = {};
  final Map<String, String> _errors = {};

  @override
  Map<String, TranslationDownloadProgress> build() => const {};

  String? errorFor(String translationId) => _errors[translationId];

  Future<void> startDownload(BibleTranslation translation) async {
    if (state.containsKey(translation.id)) return;
    _errors.remove(translation.id);

    final token = CancelToken();
    _tokens[translation.id] = token;
    state = {
      ...state,
      translation.id: const TranslationDownloadProgress(
        progress: 0,
        receivedBytes: 0,
        totalBytes: 0,
      ),
    };

    try {
      await ref.read(firebaseTelemetryProvider).traceAsync(
        'download_offline_bible',
        () => ref.read(bibleRepositoryProvider).downloadTranslationOffline(
              translation,
              cancelToken: token,
              onProgress: (progress, received, total) {
                state = {
                  ...state,
                  translation.id: TranslationDownloadProgress(
                    progress: progress,
                    receivedBytes: received,
                    totalBytes: total,
                  ),
                };
              },
            ),
      );
      await ref.read(firebaseTelemetryProvider).logEvent(
        'translation_downloaded_offline',
        parameters: {'translation_id': translation.id},
      );
      await ref.read(offlineTranslationsProvider.notifier).refresh();
      ref.invalidate(streamCacheStatsProvider);
    } on BibleApiException catch (e) {
      if (!e.isCancelled) {
        _errors[translation.id] = e.message;
      }
    } catch (e) {
      _errors[translation.id] = e.toString();
    } finally {
      _tokens.remove(translation.id);
      final updated = Map<String, TranslationDownloadProgress>.from(state);
      updated.remove(translation.id);
      state = updated;
    }
  }

  void cancelDownload(String translationId) {
    _tokens[translationId]?.cancel('User cancelled');
    _tokens.remove(translationId);
  }
}

final offlineDownloadControllerProvider = NotifierProvider<
    OfflineDownloadController, Map<String, TranslationDownloadProgress>>(
  OfflineDownloadController.new,
);
