import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sembast/sembast_memory.dart';

import 'package:bible_game/core/config/app_brand.dart';
import 'package:bible_game/core/storage/app_database.dart';
import 'package:bible_game/core/theme/glass_tokens.dart';
import 'package:bible_game/core/widgets/app_logo.dart';
import 'package:bible_game/features/auth/data/auth_models.dart';
import 'package:bible_game/features/auth/data/auth_service.dart';
import 'package:bible_game/features/auth/providers/auth_provider.dart';
import 'package:bible_game/features/bible_api/data/models/bible_models.dart';
import 'package:bible_game/features/bible_api/data/starter_seed.dart';
import 'package:bible_game/features/bible_api/providers/bible_providers.dart';
import 'package:bible_game/main.dart';

class _TestAuthService implements AuthService {
  static const AuthUser _user = AuthUser(
    uid: 'u1',
    displayName: 'Grace',
    email: 'grace@example.com',
  );

  @override
  AuthUser? get currentUser => _user;
  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(_user);
  @override
  Future<AuthUser> signInWithGoogle() async => _user;
  @override
  Future<AuthUser> signInWithGoogleBrowser() async => _user;
  @override
  Future<void> signOut() async {}
}

class _TestTranslations extends AvailableTranslationsNotifier {
  @override
  Future<List<BibleTranslation>> build() async =>
      StarterSeed.defaultTranslations;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      '375x667 iPhone viewport with bottom 34px safe-area renders Warm Human Design & brand with zero overflow',
      (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewPadding = const FakeViewPadding(bottom: 34, top: 20);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewPadding);

    expect(AppBrand.appName, 'LearnRussianViaBible');
    expect(kMobileNavTotalHeight, greaterThanOrEqualTo(68));

    final db = await AppDatabase.open(
      factoryOverride: newDatabaseFactoryMemory(),
      dbName: 'iphone_responsive_test.db',
    );
    final auth = _TestAuthService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          authServiceProvider.overrideWithValue(auth),
          authStateProvider.overrideWith((ref) => Stream.value(auth.currentUser)),
          availableTranslationsProvider.overrideWith(_TestTranslations.new),
        ],
        child: const ScriptureLingoApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(AppLogoWidget), findsNothing); // Mobile rail hidden
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 300));
    await db.close();
  });
}
