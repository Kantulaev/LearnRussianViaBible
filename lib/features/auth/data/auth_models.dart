import 'package:flutter/foundation.dart';

/// Authenticated user bound strictly to a verified Google account.
@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.displayName,
    this.email,
    this.photoUrl,
  });

  final String uid;
  final String displayName;
  final String? email;
  final String? photoUrl;
}

enum AuthFailureKind {
  cancelled,
  desktopUnsupported,
  network,
  nonGoogleRejected,
  unknown,
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.kind, [this.details]);

  final AuthFailureKind kind;
  final String? details;

  @override
  String toString() => 'AuthServiceException($kind: $details)';
}
