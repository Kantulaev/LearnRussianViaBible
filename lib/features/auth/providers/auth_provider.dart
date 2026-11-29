import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_telemetry.dart';
import '../data/auth_models.dart';
import '../data/auth_service.dart';

/// Overridden in `main.dart` with [FirebaseGoogleAuthService] (or in tests with `FakeAuthService`).
final authServiceProvider = Provider<AuthService>((ref) {
  if (Firebase.apps.isEmpty) {
    return FakeAuthService();
  }
  return FirebaseGoogleAuthService();
});

final firebaseTelemetryProvider = Provider<FirebaseTelemetryService>((ref) {
  return FirebaseTelemetryService(enabled: false);
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

@immutable
class AuthActionState {
  const AuthActionState({
    this.isSigningIn = false,
    this.errorKind,
    this.errorDetails,
  });

  final bool isSigningIn;
  final AuthFailureKind? errorKind;
  final String? errorDetails;

  AuthActionState copyWith({
    bool? isSigningIn,
    AuthFailureKind? errorKind,
    bool clearError = false,
    String? errorDetails,
  }) {
    return AuthActionState(
      isSigningIn: isSigningIn ?? this.isSigningIn,
      errorKind: clearError ? null : (errorKind ?? this.errorKind),
      errorDetails: clearError ? null : (errorDetails ?? this.errorDetails),
    );
  }
}

class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  Future<bool> signInWithGoogle() =>
      _performSignIn(() => ref.read(authServiceProvider).signInWithGoogle());

  Future<bool> signInWithGoogleBrowser() => _performSignIn(
      () => ref.read(authServiceProvider).signInWithGoogleBrowser());

  Future<bool> _performSignIn(Future<AuthUser> Function() signInFn) async {
    if (state.isSigningIn) return false;
    state = const AuthActionState(isSigningIn: true);

    try {
      final user = await signInFn();
      final telemetry = ref.read(firebaseTelemetryProvider);
      await telemetry.setUserIdentity(user.uid);
      await telemetry.logLoginGoogle();
      state = const AuthActionState(isSigningIn: false);
      return true;
    } on AuthServiceException catch (e) {
      if (e.kind == AuthFailureKind.cancelled) {
        state = const AuthActionState(isSigningIn: false);
      } else {
        state = AuthActionState(
          isSigningIn: false,
          errorKind: e.kind,
          errorDetails: e.details,
        );
      }
      return false;
    } catch (e) {
      state = AuthActionState(
        isSigningIn: false,
        errorKind: AuthFailureKind.unknown,
        errorDetails: e.toString(),
      );
      return false;
    }
  }

  Future<void> signOut() async {
    await ref.read(firebaseTelemetryProvider).setUserIdentity(null);
    await ref.read(authServiceProvider).signOut();
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
