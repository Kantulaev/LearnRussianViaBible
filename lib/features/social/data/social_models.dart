import 'package:flutter/foundation.dart';

/// Deterministic, human-friendly 10-character friend code generator from UID
/// requiring zero extra Firestore uniqueness-check reads.
abstract final class FriendCodeHelper {
  static const String _alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  static String fromUid(String uid) {
    var h1 = 0x811C9DC5;
    var h2 = 0x9E3779B9;
    for (final unit in uid.codeUnits) {
      h1 ^= unit;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + unit) & 0xFFFFFFFF;
    }

    final chars = <String>[];
    var combined = (h1 << 32) | h2;
    for (var i = 0; i < 8; i++) {
      final idx = (combined.abs()) % _alphabet.length;
      chars.add(_alphabet[idx]);
      combined = (combined >> 5) ^ (h1 * (i + 3));
    }
    return 'SL${chars.join()}';
  }

  static String normalizeInput(String raw) {
    return raw.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }
}

/// Public friend profile summary stored in `/public_profiles/{uid}` (no PII/email).
@immutable
class PublicFriendProfile {
  const PublicFriendProfile({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    required this.friendCode,
    required this.totalXp,
    required this.level,
    required this.currentStreak,
    required this.longestStreak,
    required this.versesPracticedCount,
    required this.lessonsCompletedCount,
    required this.todayXp,
    this.lastActiveDateIso,
    this.updatedAtIso,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final String friendCode;
  final int totalXp;
  final int level;
  final int currentStreak;
  final int longestStreak;
  final int versesPracticedCount;
  final int lessonsCompletedCount;
  final int todayXp;
  final String? lastActiveDateIso;
  final String? updatedAtIso;

  factory PublicFriendProfile.fromJson(Map<String, dynamic> json) {
    return PublicFriendProfile(
      uid: (json['uid'] ?? '').toString(),
      displayName: (json['displayName'] ?? 'Learner').toString(),
      photoUrl: json['photoUrl'] as String?,
      friendCode: (json['friendCode'] ?? '').toString(),
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      versesPracticedCount:
          (json['versesPracticedCount'] as num?)?.toInt() ?? 0,
      lessonsCompletedCount:
          (json['lessonsCompletedCount'] as num?)?.toInt() ?? 0,
      todayXp: (json['todayXp'] as num?)?.toInt() ?? 0,
      lastActiveDateIso: json['lastActiveDateIso'] as String?,
      updatedAtIso: json['updatedAt'] as String?,
    );
  }
}

/// Incoming friend request in `/friend_requests/{targetUid}/incoming/{fromUid}`.
@immutable
class FriendRequestItem {
  const FriendRequestItem({
    required this.fromUid,
    required this.fromDisplayName,
    this.fromPhotoUrl,
    required this.fromFriendCode,
    required this.fromLevel,
    required this.createdAtIso,
  });

  final String fromUid;
  final String fromDisplayName;
  final String? fromPhotoUrl;
  final String fromFriendCode;
  final int fromLevel;
  final String createdAtIso;

  factory FriendRequestItem.fromJson(Map<String, dynamic> json) {
    return FriendRequestItem(
      fromUid: (json['fromUid'] ?? '').toString(),
      fromDisplayName: (json['fromDisplayName'] ?? 'Learner').toString(),
      fromPhotoUrl: json['fromPhotoUrl'] as String?,
      fromFriendCode: (json['fromFriendCode'] ?? '').toString(),
      fromLevel: (json['fromLevel'] as num?)?.toInt() ?? 1,
      createdAtIso: (json['createdAt'] ?? '').toString(),
    );
  }
}

enum FriendActionResult {
  sent,
  notFound,
  cannotAddSelf,
  alreadyFriends,
  error,
}
