import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_models.dart';

/// Authentication service restricted exclusively to Google Sign-In.
abstract class AuthService {
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  Future<AuthUser> signInWithGoogle();
  Future<AuthUser> signInWithGoogleBrowser();

  Future<void> signOut();
}

/// Production Firebase + Google Sign-In implementation enforcing Google-only auth.
class FirebaseGoogleAuthService implements AuthService {
  FirebaseGoogleAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  bool _googleInitialized = false;

  bool _isGoogleUser(User user) {
    return user.providerData.any((p) => p.providerId == 'google.com');
  }

  AuthUser? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    if (!_isGoogleUser(user)) {
      return null;
    }
    final name = (user.displayName ?? '').trim();
    return AuthUser(
      uid: user.uid,
      displayName: name.isNotEmpty
          ? name
          : (user.email?.split('@').first ?? 'Learner'),
      email: user.email,
      photoUrl: user.photoURL,
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user != null && !_isGoogleUser(user)) {
        await _auth.signOut();
        return null;
      }
      return _mapFirebaseUser(user);
    });
  }

  @override
  AuthUser? get currentUser => _mapFirebaseUser(_auth.currentUser);

  @override
  Future<AuthUser> signInWithGoogle() async {
    try {
      UserCredential credential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        credential = await _auth.signInWithPopup(provider);
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        try {
          if (!_googleInitialized) {
            await GoogleSignIn.instance.initialize();
            _googleInitialized = true;
          }
          final googleUser = await GoogleSignIn.instance.authenticate();
          final idToken = googleUser.authentication.idToken;
          final authz = await googleUser.authorizationClient
              .authorizationForScopes(const ['email', 'profile']);

          final oauthCred = GoogleAuthProvider.credential(
            idToken: idToken,
            accessToken: authz?.accessToken,
          );
          credential = await _auth.signInWithCredential(oauthCred);
        } catch (e) {
          // On Android devices without certified GMS (e.g. Huawei HarmonyOS/EMUI),
          // native GoogleSignIn fails with "账号异常" / Play Services errors.
          // Fall back to Firebase browser-based OAuth flow.
          if (defaultTargetPlatform == TargetPlatform.android) {
            final provider = GoogleAuthProvider()
              ..addScope('email')
              ..addScope('profile')
              ..setCustomParameters({'prompt': 'select_account'});
            credential = await _auth.signInWithProvider(provider);
          } else {
            rethrow;
          }
        }
      } else {
        // Windows/Linux desktop fallback via Firebase provider OAuth if supported.
        try {
          credential = await _auth.signInWithProvider(
            GoogleAuthProvider()..addScope('email'),
          );
        } on UnimplementedError catch (e) {
          throw AuthServiceException(
            AuthFailureKind.desktopUnsupported,
            e.toString(),
          );
        }
      }

      final firebaseUser = credential.user;
      if (firebaseUser == null || !_isGoogleUser(firebaseUser)) {
        await _auth.signOut();
        throw const AuthServiceException(AuthFailureKind.nonGoogleRejected);
      }

      return _mapFirebaseUser(firebaseUser)!;
    } on AuthServiceException {
      rethrow;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthServiceException(AuthFailureKind.cancelled);
      }
      throw AuthServiceException(AuthFailureKind.unknown, e.description);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        throw const AuthServiceException(AuthFailureKind.cancelled);
      }
      if (e.code == 'network-request-failed') {
        throw AuthServiceException(AuthFailureKind.network, e.message);
      }
      if (e.code == 'operation-not-supported-in-this-environment' ||
          e.code == 'unimplemented') {
        throw AuthServiceException(
          AuthFailureKind.desktopUnsupported,
          e.message,
        );
      }
      throw AuthServiceException(AuthFailureKind.unknown, e.message);
    } catch (e) {
      throw AuthServiceException(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<AuthUser> signInWithGoogleBrowser() async {
    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile')
        ..setCustomParameters({'prompt': 'select_account'});
      final credential = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final firebaseUser = credential.user;
      if (firebaseUser == null || !_isGoogleUser(firebaseUser)) {
        await _auth.signOut();
        throw const AuthServiceException(AuthFailureKind.nonGoogleRejected);
      }
      return _mapFirebaseUser(firebaseUser)!;
    } on AuthServiceException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'canceled' || e.code == 'user-cancelled') {
        throw const AuthServiceException(AuthFailureKind.cancelled);
      }
      throw AuthServiceException(
        AuthFailureKind.unknown,
        '${e.code}: ${e.message ?? ''}'.trim(),
      );
    } catch (e) {
      throw AuthServiceException(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      try {
        if (_googleInitialized) {
          await GoogleSignIn.instance.signOut();
        }
      } catch (_) {}
    }
    await _auth.signOut();
  }
}

/// In-memory [AuthService] used in unit and widget tests.
class FakeAuthService implements AuthService {
  FakeAuthService({AuthUser? initialUser}) : _current = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    _current ??= const AuthUser(
      uid: 'test-google-uid',
      displayName: 'Test Learner',
      email: 'learner@example.com',
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AuthUser> signInWithGoogleBrowser() => signInWithGoogle();

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}
