import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'core/firebase/firebase_telemetry.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/storage/app_database.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/bible_api/providers/bible_providers.dart';
import 'features/learning_path/data/progression_models.dart';
import 'features/learning_path/providers/progression_provider.dart';
import 'features/social/data/cloud_sync_service.dart';
import 'features/social/providers/social_providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Configure Spark-friendly local Firestore persistence with bounded cache size.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: 40 * 1024 * 1024,
    );
  } catch (_) {}

  final telemetry = FirebaseTelemetryService(enabled: true);
  await telemetry.initialize();

  final results = await Future.wait([
    SharedPreferences.getInstance(),
    AppDatabase.open(),
  ]);

  final prefs = results[0] as SharedPreferences;
  final database = results[1] as AppDatabase;
  final rawProgression =
      await database.getProgressJson(ProgressionNotifier.storageKey);
  final initialProgression = rawProgression != null
      ? UserProgressionState.fromJson(rawProgression)
      : const UserProgressionState();

  final authService = FirebaseGoogleAuthService();
  final currentUser = authService.currentUser;
  if (currentUser != null) {
    await telemetry.setUserIdentity(currentUser.uid);
  }
  await telemetry.logEvent('app_open', parameters: {
    'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
  });

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(database),
        initialProgressionProvider.overrideWithValue(initialProgression),
        authServiceProvider.overrideWithValue(authService),
        cloudSyncServiceProvider.overrideWithValue(FirestoreCloudSyncService()),
        firebaseTelemetryProvider.overrideWithValue(telemetry),
      ],
      child: const ScriptureLingoApp(),
    ),
  );
}

class ScriptureLingoApp extends ConsumerWidget {
  const ScriptureLingoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
