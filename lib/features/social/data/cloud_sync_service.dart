import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/data/auth_models.dart';
import '../../learning_path/data/progression_models.dart';
import 'social_models.dart';

/// Abstract cloud sync & social repository so production Firestore and unit
/// tests share identical semantics.
abstract class CloudSyncService {
  Future<UserProgressionState> loadAndMergeProgress({
    required AuthUser user,
    required UserProgressionState localState,
  });

  void scheduleSync({
    required AuthUser user,
    required UserProgressionState state,
  });

  Future<void> flushSyncNow({
    required AuthUser user,
    required UserProgressionState state,
  });

  Future<PublicFriendProfile?> lookupByFriendCode(String code);

  Future<FriendActionResult> sendFriendRequest({
    required AuthUser sender,
    required int senderLevel,
    required String targetUid,
  });

  Future<List<FriendRequestItem>> fetchIncomingRequests(String uid);

  Future<void> acceptFriendRequest({
    required String myUid,
    required FriendRequestItem request,
  });

  Future<void> declineFriendRequest({
    required String myUid,
    required String fromUid,
  });

  Future<void> removeFriend({
    required String myUid,
    required String friendUid,
  });

  Future<List<PublicFriendProfile>> fetchFriendsLeaderboard({
    required AuthUser currentUser,
    required UserProgressionState myProgression,
    bool forceRefresh = false,
  });

  void clearSessionCache();

  void dispose();
}

/// Spark-plan optimized Firestore sync & Friends implementation:
/// - 1 user doc + 1 public profile doc updated via debounced WriteBatch
/// - Dirty fingerprint check skips redundant writes
/// - 5-minute TTL cache on friend leaderboard reads
/// - Zero collection scans (`list` disabled on friend_codes & public_profiles)
class FirestoreCloudSyncService implements CloudSyncService {
  FirestoreCloudSyncService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  Timer? _debounceTimer;
  String? _lastSyncedFingerprint;
  DateTime? _lastFriendsFetchAt;
  List<PublicFriendProfile> _cachedFriends = const [];

  static const Duration _syncDebounce = Duration(seconds: 3);
  static const Duration _friendsCacheTtl = Duration(minutes: 5);

  /// Merges local offline progress with cloud progress deterministically so
  /// neither device's XP, streak, completed lessons, nor verses are lost.
  static UserProgressionState mergeStates(
    UserProgressionState local,
    UserProgressionState cloud,
  ) {
    final mergedDaily = Map<String, int>.from(cloud.dailyXpByDate);
    for (final entry in local.dailyXpByDate.entries) {
      final existing = mergedDaily[entry.key] ?? 0;
      if (entry.value > existing) {
        mergedDaily[entry.key] = entry.value;
      }
    }

    final mergedLessons =
        Map<String, LessonProgressRecord>.from(cloud.completedLessons);
    for (final entry in local.completedLessons.entries) {
      final existing = mergedLessons[entry.key];
      if (existing == null) {
        mergedLessons[entry.key] = entry.value;
      } else {
        mergedLessons[entry.key] = LessonProgressRecord(
          lessonId: entry.key,
          stars: math.max(existing.stars, entry.value.stars),
          isLegendary: existing.isLegendary || entry.value.isLegendary,
          bestAccuracy: math.max(existing.bestAccuracy, entry.value.bestAccuracy),
          completedCount:
              math.max(existing.completedCount, entry.value.completedCount),
        );
      }
    }

    final mergedMistakes = Map<String, SavedMistake>.from(cloud.mistakeBank);
    for (final entry in local.mistakeBank.entries) {
      final existing = mergedMistakes[entry.key];
      if (existing == null ||
          entry.value.missedCount > existing.missedCount) {
        mergedMistakes[entry.key] = entry.value;
      }
    }

    final useLocalLastActive = (local.lastActiveDateIso ?? '')
            .compareTo(cloud.lastActiveDateIso ?? '') >=
        0;

    return UserProgressionState(
      totalXp: math.max(local.totalXp, cloud.totalXp),
      currentStreak: useLocalLastActive
          ? math.max(local.currentStreak,
              local.lastActiveDateIso == cloud.lastActiveDateIso ? cloud.currentStreak : 0)
          : cloud.currentStreak,
      longestStreak: math.max(local.longestStreak, cloud.longestStreak),
      lastActiveDateIso:
          useLocalLastActive ? local.lastActiveDateIso : cloud.lastActiveDateIso,
      graceShields:
          local.totalXp >= cloud.totalXp ? local.graceShields : cloud.graceShields,
      versesPracticed: {...cloud.versesPracticed, ...local.versesPracticed},
      dailyXpByDate: mergedDaily,
      completedLessons: mergedLessons,
      mistakeBank: mergedMistakes,
      mistakesClearedCount:
          math.max(local.mistakesClearedCount, cloud.mistakesClearedCount),
      openedChests: {...cloud.openedChests, ...local.openedChests},
      ttsListenCount: math.max(local.ttsListenCount, cloud.ttsListenCount),
      chaptersRead: {...cloud.chaptersRead, ...local.chaptersRead},
      rootsExplored: {...cloud.rootsExplored, ...local.rootsExplored},
      memorizedPracticedCount: math.max(
        local.memorizedPracticedCount,
        cloud.memorizedPracticedCount,
      ),
      unlockedAchievementIds: {
        ...cloud.unlockedAchievementIds,
        ...local.unlockedAchievementIds,
      },
      unlockedCosmetics: {
        ...cloud.unlockedCosmetics,
        ...local.unlockedCosmetics,
      },
    );
  }

  String _fingerprint(AuthUser user, UserProgressionState state) {
    return jsonEncode({
      'uid': user.uid,
      'name': user.displayName,
      'xp': state.totalXp,
      'streak': state.currentStreak,
      'shields': state.graceShields,
      'lessons': state.completedLessons.length,
      'verses': state.versesPracticed.length,
      'mistakes': state.mistakeBank.length,
      'cleared': state.mistakesClearedCount,
      'achievements': state.unlockedAchievementIds.length,
      'cosmetics': state.unlockedCosmetics.length,
    });
  }

  Map<String, dynamic> _privateDocPayload(
    AuthUser user,
    UserProgressionState state,
    String friendCode,
  ) {
    final json = state.toJson();
    return {
      'uid': user.uid,
      'displayName': _clampName(user.displayName),
      'photoUrl': user.photoUrl,
      'friendCode': friendCode,
      'totalXp': json['totalXp'],
      'level': state.level,
      'currentStreak': json['currentStreak'],
      'longestStreak': json['longestStreak'],
      'lastActiveDateIso': json['lastActiveDateIso'],
      'graceShields': json['graceShields'],
      'versesPracticed': (json['versesPracticed'] as List).take(5000).toList(),
      'dailyXpByDate': json['dailyXpByDate'],
      'completedLessons': json['completedLessons'],
      'mistakeBank': json['mistakeBank'],
      'mistakesClearedCount': json['mistakesClearedCount'],
      'openedChests': json['openedChests'],
      'ttsListenCount': json['ttsListenCount'],
      'chaptersRead': json['chaptersRead'],
      'rootsExplored': json['rootsExplored'],
      'memorizedPracticedCount': json['memorizedPracticedCount'],
      'unlockedAchievementIds': json['unlockedAchievementIds'],
      'unlockedCosmetics': json['unlockedCosmetics'],
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> _publicDocPayload(
    AuthUser user,
    UserProgressionState state,
    String friendCode,
  ) {
    return {
      'uid': user.uid,
      'displayName': _clampName(user.displayName),
      'photoUrl': user.photoUrl,
      'friendCode': friendCode,
      'totalXp': state.totalXp,
      'level': state.level,
      'currentStreak': state.currentStreak,
      'longestStreak': state.longestStreak,
      'versesPracticedCount': state.versesPracticed.length,
      'lessonsCompletedCount': state.completedLessons.length,
      'todayXp': state.todayXp,
      'lastActiveDateIso': state.lastActiveDateIso,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  String _clampName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Learner';
    return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
  }

  @override
  Future<UserProgressionState> loadAndMergeProgress({
    required AuthUser user,
    required UserProgressionState localState,
  }) async {
    final friendCode = FriendCodeHelper.fromUid(user.uid);
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userDocRef.get();

    if (!snapshot.exists || snapshot.data() == null) {
      // First-time cloud setup: register user doc, public profile & friend code in 1 batch.
      final batch = _firestore.batch();
      batch.set(
        userDocRef,
        _privateDocPayload(user, localState, friendCode),
      );
      batch.set(
        _firestore.collection('public_profiles').doc(user.uid),
        _publicDocPayload(user, localState, friendCode),
      );
      batch.set(
        _firestore.collection('friend_codes').doc(friendCode),
        {
          'uid': user.uid,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      await batch.commit();
      _lastSyncedFingerprint = _fingerprint(user, localState);
      return localState;
    }

    final cloudState = UserProgressionState.fromJson(snapshot.data()!);
    final merged = mergeStates(localState, cloudState);

    final mergedFp = _fingerprint(user, merged);
    final cloudFp = _fingerprint(user, cloudState);
    if (mergedFp != cloudFp) {
      await _commitProgressBatch(user, merged, friendCode);
    } else {
      _lastSyncedFingerprint = mergedFp;
    }
    return merged;
  }

  @override
  void scheduleSync({
    required AuthUser user,
    required UserProgressionState state,
  }) {
    final fp = _fingerprint(user, state);
    if (fp == _lastSyncedFingerprint) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(_syncDebounce, () {
      flushSyncNow(user: user, state: state);
    });
  }

  @override
  Future<void> flushSyncNow({
    required AuthUser user,
    required UserProgressionState state,
  }) async {
    _debounceTimer?.cancel();
    final fp = _fingerprint(user, state);
    if (fp == _lastSyncedFingerprint) return;

    final friendCode = FriendCodeHelper.fromUid(user.uid);
    await _commitProgressBatch(user, state, friendCode);
  }

  Future<void> _commitProgressBatch(
    AuthUser user,
    UserProgressionState state,
    String friendCode,
  ) async {
    final batch = _firestore.batch();
    batch.set(
      _firestore.collection('users').doc(user.uid),
      _privateDocPayload(user, state, friendCode),
      SetOptions(merge: true),
    );
    batch.set(
      _firestore.collection('public_profiles').doc(user.uid),
      _publicDocPayload(user, state, friendCode),
      SetOptions(merge: true),
    );
    await batch.commit();
    _lastSyncedFingerprint = _fingerprint(user, state);
  }

  @override
  Future<PublicFriendProfile?> lookupByFriendCode(String code) async {
    final normalized = FriendCodeHelper.normalizeInput(code);
    if (normalized.length < 6 || normalized.length > 16) return null;

    final codeSnap =
        await _firestore.collection('friend_codes').doc(normalized).get();
    if (!codeSnap.exists || codeSnap.data() == null) return null;

    final uid = codeSnap.data()!['uid'] as String?;
    if (uid == null || uid.isEmpty) return null;

    final profileSnap =
        await _firestore.collection('public_profiles').doc(uid).get();
    if (!profileSnap.exists || profileSnap.data() == null) return null;
    return PublicFriendProfile.fromJson(profileSnap.data()!);
  }

  @override
  Future<FriendActionResult> sendFriendRequest({
    required AuthUser sender,
    required int senderLevel,
    required String targetUid,
  }) async {
    if (targetUid == sender.uid) return FriendActionResult.cannotAddSelf;

    // Check if already friends (1 cheap doc read)
    final existingFriend = await _firestore
        .collection('users')
        .doc(sender.uid)
        .collection('friends')
        .doc(targetUid)
        .get();
    if (existingFriend.exists) return FriendActionResult.alreadyFriends;

    await _firestore
        .collection('friend_requests')
        .doc(targetUid)
        .collection('incoming')
        .doc(sender.uid)
        .set({
      'fromUid': sender.uid,
      'fromDisplayName': _clampName(sender.displayName),
      'fromPhotoUrl': sender.photoUrl,
      'fromFriendCode': FriendCodeHelper.fromUid(sender.uid),
      'fromLevel': senderLevel,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    return FriendActionResult.sent;
  }

  @override
  Future<List<FriendRequestItem>> fetchIncomingRequests(String uid) async {
    final snap = await _firestore
        .collection('friend_requests')
        .doc(uid)
        .collection('incoming')
        .limit(20)
        .get();

    return snap.docs
        .map((d) => FriendRequestItem.fromJson(d.data()))
        .toList()
      ..sort((a, b) => b.createdAtIso.compareTo(a.createdAtIso));
  }

  @override
  Future<void> acceptFriendRequest({
    required String myUid,
    required FriendRequestItem request,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final batch = _firestore.batch();

    batch.set(
      _firestore
          .collection('users')
          .doc(myUid)
          .collection('friends')
          .doc(request.fromUid),
      {'friendUid': request.fromUid, 'addedAt': nowIso},
    );
    batch.set(
      _firestore
          .collection('users')
          .doc(request.fromUid)
          .collection('friends')
          .doc(myUid),
      {'friendUid': myUid, 'addedAt': nowIso},
    );
    batch.delete(
      _firestore
          .collection('friend_requests')
          .doc(myUid)
          .collection('incoming')
          .doc(request.fromUid),
    );

    await batch.commit();
    _lastFriendsFetchAt = null;
  }

  @override
  Future<void> declineFriendRequest({
    required String myUid,
    required String fromUid,
  }) async {
    await _firestore
        .collection('friend_requests')
        .doc(myUid)
        .collection('incoming')
        .doc(fromUid)
        .delete();
  }

  @override
  Future<void> removeFriend({
    required String myUid,
    required String friendUid,
  }) async {
    final batch = _firestore.batch();
    batch.delete(
      _firestore
          .collection('users')
          .doc(myUid)
          .collection('friends')
          .doc(friendUid),
    );
    batch.delete(
      _firestore
          .collection('users')
          .doc(friendUid)
          .collection('friends')
          .doc(myUid),
    );
    await batch.commit();
    _lastFriendsFetchAt = null;
  }

  @override
  Future<List<PublicFriendProfile>> fetchFriendsLeaderboard({
    required AuthUser currentUser,
    required UserProgressionState myProgression,
    bool forceRefresh = false,
  }) async {
    final myCode = FriendCodeHelper.fromUid(currentUser.uid);
    final myProfile = PublicFriendProfile(
      uid: currentUser.uid,
      displayName: _clampName(currentUser.displayName),
      photoUrl: currentUser.photoUrl,
      friendCode: myCode,
      totalXp: myProgression.totalXp,
      level: myProgression.level,
      currentStreak: myProgression.currentStreak,
      longestStreak: myProgression.longestStreak,
      versesPracticedCount: myProgression.versesPracticed.length,
      lessonsCompletedCount: myProgression.completedLessons.length,
      todayXp: myProgression.todayXp,
      lastActiveDateIso: myProgression.lastActiveDateIso,
    );

    final isCacheValid = !forceRefresh &&
        _lastFriendsFetchAt != null &&
        DateTime.now().difference(_lastFriendsFetchAt!) < _friendsCacheTtl;

    List<PublicFriendProfile> friends;
    if (isCacheValid) {
      friends = _cachedFriends;
    } else {
      final friendLinks = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('friends')
          .limit(50)
          .get();

      final profileFutures = friendLinks.docs.map((doc) async {
        final fSnap = await _firestore
            .collection('public_profiles')
            .doc(doc.id)
            .get();
        if (!fSnap.exists || fSnap.data() == null) return null;
        return PublicFriendProfile.fromJson(fSnap.data()!);
      });

      final loaded = await Future.wait(profileFutures);
      friends = loaded.whereType<PublicFriendProfile>().toList();
      _cachedFriends = friends;
      _lastFriendsFetchAt = DateTime.now();
    }

    final combined = <PublicFriendProfile>[
      myProfile,
      ...friends.where((f) => f.uid != currentUser.uid),
    ]..sort((a, b) => b.totalXp.compareTo(a.totalXp));

    return combined;
  }

  @override
  void clearSessionCache() {
    _debounceTimer?.cancel();
    _lastSyncedFingerprint = null;
    _lastFriendsFetchAt = null;
    _cachedFriends = const [];
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
  }
}

/// Offline / test in-memory implementation of [CloudSyncService].
class InMemoryCloudSyncService implements CloudSyncService {
  final Map<String, UserProgressionState> _users = {};
  final Map<String, PublicFriendProfile> _public = {};
  final Map<String, String> _codeIndex = {};
  final Map<String, Set<String>> _friends = {};
  final Map<String, List<FriendRequestItem>> _requests = {};

  void seedFriendProfile(PublicFriendProfile profile) {
    _public[profile.uid] = profile;
    _codeIndex[FriendCodeHelper.normalizeInput(profile.friendCode)] =
        profile.uid;
  }

  @override
  Future<UserProgressionState> loadAndMergeProgress({
    required AuthUser user,
    required UserProgressionState localState,
  }) async {
    final code = FriendCodeHelper.fromUid(user.uid);
    _codeIndex[code] = user.uid;
    final cloud = _users[user.uid];
    final merged = cloud == null
        ? localState
        : FirestoreCloudSyncService.mergeStates(localState, cloud);
    await flushSyncNow(user: user, state: merged);
    return merged;
  }

  @override
  void scheduleSync({
    required AuthUser user,
    required UserProgressionState state,
  }) {
    _users[user.uid] = state;
  }

  @override
  Future<void> flushSyncNow({
    required AuthUser user,
    required UserProgressionState state,
  }) async {
    _users[user.uid] = state;
    final code = FriendCodeHelper.fromUid(user.uid);
    _codeIndex[code] = user.uid;
    _public[user.uid] = PublicFriendProfile(
      uid: user.uid,
      displayName: user.displayName,
      photoUrl: user.photoUrl,
      friendCode: code,
      totalXp: state.totalXp,
      level: state.level,
      currentStreak: state.currentStreak,
      longestStreak: state.longestStreak,
      versesPracticedCount: state.versesPracticed.length,
      lessonsCompletedCount: state.completedLessons.length,
      todayXp: state.todayXp,
      lastActiveDateIso: state.lastActiveDateIso,
    );
  }

  @override
  Future<PublicFriendProfile?> lookupByFriendCode(String code) async {
    final uid = _codeIndex[FriendCodeHelper.normalizeInput(code)];
    return uid == null ? null : _public[uid];
  }

  @override
  Future<FriendActionResult> sendFriendRequest({
    required AuthUser sender,
    required int senderLevel,
    required String targetUid,
  }) async {
    if (targetUid == sender.uid) return FriendActionResult.cannotAddSelf;
    if ((_friends[sender.uid] ?? const {}).contains(targetUid)) {
      return FriendActionResult.alreadyFriends;
    }
    final list = _requests.putIfAbsent(targetUid, () => []);
    list.removeWhere((r) => r.fromUid == sender.uid);
    list.add(
      FriendRequestItem(
        fromUid: sender.uid,
        fromDisplayName: sender.displayName,
        fromPhotoUrl: sender.photoUrl,
        fromFriendCode: FriendCodeHelper.fromUid(sender.uid),
        fromLevel: senderLevel,
        createdAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    return FriendActionResult.sent;
  }

  @override
  Future<List<FriendRequestItem>> fetchIncomingRequests(String uid) async {
    return List.of(_requests[uid] ?? const []);
  }

  @override
  Future<void> acceptFriendRequest({
    required String myUid,
    required FriendRequestItem request,
  }) async {
    _friends.putIfAbsent(myUid, () => {}).add(request.fromUid);
    _friends.putIfAbsent(request.fromUid, () => {}).add(myUid);
    _requests[myUid]?.removeWhere((r) => r.fromUid == request.fromUid);
  }

  @override
  Future<void> declineFriendRequest({
    required String myUid,
    required String fromUid,
  }) async {
    _requests[myUid]?.removeWhere((r) => r.fromUid == fromUid);
  }

  @override
  Future<void> removeFriend({
    required String myUid,
    required String friendUid,
  }) async {
    _friends[myUid]?.remove(friendUid);
    _friends[friendUid]?.remove(myUid);
  }

  @override
  Future<List<PublicFriendProfile>> fetchFriendsLeaderboard({
    required AuthUser currentUser,
    required UserProgressionState myProgression,
    bool forceRefresh = false,
  }) async {
    await flushSyncNow(user: currentUser, state: myProgression);
    final ids = _friends[currentUser.uid] ?? const <String>{};
    final result = <PublicFriendProfile>[
      _public[currentUser.uid]!,
      for (final id in ids)
        if (_public[id] != null) _public[id]!,
    ]..sort((a, b) => b.totalXp.compareTo(a.totalXp));
    return result;
  }

  @override
  void clearSessionCache() {}

  @override
  void dispose() {}
}
