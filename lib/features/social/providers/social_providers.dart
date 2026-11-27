import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/cloud_sync_service.dart';
import '../data/social_models.dart';

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final service = Firebase.apps.isEmpty
      ? InMemoryCloudSyncService()
      : FirestoreCloudSyncService();
  ref.onDispose(service.dispose);
  return service;
});

@immutable
class FriendsBoardState {
  const FriendsBoardState({
    this.isLoading = false,
    this.isSearching = false,
    this.leaderboard = const [],
    this.incomingRequests = const [],
    this.searchedProfile,
    this.searchFeedback,
    this.errorMessage,
  });

  final bool isLoading;
  final bool isSearching;
  final List<PublicFriendProfile> leaderboard;
  final List<FriendRequestItem> incomingRequests;
  final PublicFriendProfile? searchedProfile;
  final String? searchFeedback;
  final String? errorMessage;

  FriendsBoardState copyWith({
    bool? isLoading,
    bool? isSearching,
    List<PublicFriendProfile>? leaderboard,
    List<FriendRequestItem>? incomingRequests,
    PublicFriendProfile? searchedProfile,
    bool clearSearchedProfile = false,
    String? searchFeedback,
    bool clearSearchFeedback = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FriendsBoardState(
      isLoading: isLoading ?? this.isLoading,
      isSearching: isSearching ?? this.isSearching,
      leaderboard: leaderboard ?? this.leaderboard,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      searchedProfile:
          clearSearchedProfile ? null : (searchedProfile ?? this.searchedProfile),
      searchFeedback:
          clearSearchFeedback ? null : (searchFeedback ?? this.searchFeedback),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class FriendsController extends Notifier<FriendsBoardState> {
  @override
  FriendsBoardState build() {
    final user = ref.watch(authStateProvider).asData?.value;
    if (user != null) {
      Future.microtask(() => load(forceRefresh: false));
    }
    return const FriendsBoardState();
  }

  AuthUser? get _currentUser => ref.read(authStateProvider).asData?.value;

  Future<void> load({bool forceRefresh = false}) async {
    final user = _currentUser;
    if (user == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final sync = ref.read(cloudSyncServiceProvider);
      final progression = ref.read(progressionProvider);

      final results = await Future.wait([
        sync.fetchFriendsLeaderboard(
          currentUser: user,
          myProgression: progression,
          forceRefresh: forceRefresh,
        ),
        sync.fetchIncomingRequests(user.uid),
      ]);

      state = state.copyWith(
        isLoading: false,
        leaderboard: results[0] as List<PublicFriendProfile>,
        incomingRequests: results[1] as List<FriendRequestItem>,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> searchFriendCode(String code) async {
    final user = _currentUser;
    if (user == null) return;

    final normalized = FriendCodeHelper.normalizeInput(code);
    if (normalized.isEmpty) return;

    if (normalized == FriendCodeHelper.fromUid(user.uid)) {
      state = state.copyWith(
        clearSearchedProfile: true,
        searchFeedback: 'cannotAddSelf',
      );
      return;
    }

    state = state.copyWith(
      isSearching: true,
      clearSearchedProfile: true,
      clearSearchFeedback: true,
    );

    try {
      final profile =
          await ref.read(cloudSyncServiceProvider).lookupByFriendCode(normalized);
      if (profile == null) {
        state = state.copyWith(
          isSearching: false,
          searchFeedback: 'notFound',
        );
      } else {
        state = state.copyWith(
          isSearching: false,
          searchedProfile: profile,
        );
      }
    } catch (_) {
      state = state.copyWith(
        isSearching: false,
        searchFeedback: 'error',
      );
    }
  }

  Future<FriendActionResult> sendRequestTo(String targetUid) async {
    final user = _currentUser;
    if (user == null) return FriendActionResult.error;

    try {
      final level = ref.read(progressionProvider).level;
      final res = await ref.read(cloudSyncServiceProvider).sendFriendRequest(
            sender: user,
            senderLevel: level,
            targetUid: targetUid,
          );
      if (res == FriendActionResult.sent) {
        await ref
            .read(firebaseTelemetryProvider)
            .logEvent('friend_request_sent');
        state = state.copyWith(
          clearSearchedProfile: true,
          searchFeedback: 'sent',
        );
      } else if (res == FriendActionResult.alreadyFriends) {
        state = state.copyWith(searchFeedback: 'alreadyFriends');
      }
      return res;
    } catch (_) {
      state = state.copyWith(searchFeedback: 'error');
      return FriendActionResult.error;
    }
  }

  Future<void> acceptRequest(FriendRequestItem req) async {
    final user = _currentUser;
    if (user == null) return;
    await ref.read(cloudSyncServiceProvider).acceptFriendRequest(
          myUid: user.uid,
          request: req,
        );
    await ref.read(firebaseTelemetryProvider).logEvent('friend_accepted');
    await load(forceRefresh: true);
  }

  Future<void> declineRequest(String fromUid) async {
    final user = _currentUser;
    if (user == null) return;
    await ref.read(cloudSyncServiceProvider).declineFriendRequest(
          myUid: user.uid,
          fromUid: fromUid,
        );
    await load(forceRefresh: false);
  }

  Future<void> removeFriend(String friendUid) async {
    final user = _currentUser;
    if (user == null) return;
    await ref.read(cloudSyncServiceProvider).removeFriend(
          myUid: user.uid,
          friendUid: friendUid,
        );
    await load(forceRefresh: true);
  }
}

final friendsControllerProvider =
    NotifierProvider<FriendsController, FriendsBoardState>(
  FriendsController.new,
);
