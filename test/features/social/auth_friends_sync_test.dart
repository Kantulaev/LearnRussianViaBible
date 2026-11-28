import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/features/auth/data/auth_models.dart';
import 'package:bible_game/features/learning_path/data/progression_models.dart';
import 'package:bible_game/features/social/data/cloud_sync_service.dart';
import 'package:bible_game/features/social/data/social_models.dart';

void main() {
  group('FriendCodeHelper', () {
    test('generates deterministic 10-char friend code from uid and normalizes input',
        () {
      final code1 = FriendCodeHelper.fromUid('google-uid-abc');
      final code2 = FriendCodeHelper.fromUid('google-uid-abc');
      final code3 = FriendCodeHelper.fromUid('google-uid-xyz');

      expect(code1, code2);
      expect(code1, startsWith('SL'));
      expect(code1.length, 10);
      expect(code1, isNot(code3));

      expect(FriendCodeHelper.normalizeInput(' sl-7k4m-9q2b '), 'SL7K4M9Q2B');
    });
  });

  group('FirestoreCloudSyncService.mergeStates', () {
    test('merges local and cloud progress without losing XP, verses, or lessons',
        () {
      const local = UserProgressionState(
        totalXp: 150,
        currentStreak: 3,
        longestStreak: 4,
        lastActiveDateIso: '2026-11-27',
        graceShields: 2,
        versesPracticed: {'GEN_01_01', 'GEN_01_02'},
        dailyXpByDate: {'2026-11-27': 60},
        completedLessons: {
          'u1_l1': LessonProgressRecord(
            lessonId: 'u1_l1',
            stars: 2,
            isLegendary: false,
            bestAccuracy: 0.85,
            completedCount: 1,
          ),
        },
      );

      const cloud = UserProgressionState(
        totalXp: 210,
        currentStreak: 2,
        longestStreak: 6,
        lastActiveDateIso: '2026-11-26',
        graceShields: 3,
        versesPracticed: {'GEN_01_01', 'JHN_01_01'},
        dailyXpByDate: {'2026-11-26': 90, '2026-11-27': 30},
        completedLessons: {
          'u1_l1': LessonProgressRecord(
            lessonId: 'u1_l1',
            stars: 3,
            isLegendary: true,
            bestAccuracy: 1.0,
            completedCount: 2,
          ),
        },
        mistakesClearedCount: 2,
      );

      final merged = FirestoreCloudSyncService.mergeStates(local, cloud);
      expect(merged.totalXp, 210);
      expect(merged.longestStreak, 6);
      expect(merged.currentStreak, 3);
      expect(merged.versesPracticed, {'GEN_01_01', 'GEN_01_02', 'JHN_01_01'});
      expect(merged.dailyXpByDate['2026-11-26'], 90);
      expect(merged.dailyXpByDate['2026-11-27'], 60);
      expect(merged.completedLessons['u1_l1']!.stars, 3);
      expect(merged.completedLessons['u1_l1']!.isLegendary, isTrue);
      expect(merged.mistakesClearedCount, 2);
    });
  });

  group('Friends Lookup, Requests & Leaderboard', () {
    test('looks up by friend code, sends/accepts request, and ranks leaderboard',
        () async {
      final sync = InMemoryCloudSyncService();

      const userA = AuthUser(
        uid: 'uid-alice',
        displayName: 'Alice',
        email: 'alice@gmail.com',
      );
      const userB = AuthUser(
        uid: 'uid-bob',
        displayName: 'Bob',
        email: 'bob@gmail.com',
      );

      const progA = UserProgressionState(totalXp: 120, currentStreak: 2);
      const progB = UserProgressionState(totalXp: 340, currentStreak: 5);

      await sync.loadAndMergeProgress(user: userA, localState: progA);
      await sync.loadAndMergeProgress(user: userB, localState: progB);

      final bobCode = FriendCodeHelper.fromUid(userB.uid);
      final foundBob = await sync.lookupByFriendCode(bobCode);
      expect(foundBob, isNotNull);
      expect(foundBob!.uid, userB.uid);
      expect(foundBob.totalXp, 340);

      // Cannot add self
      final selfRes = await sync.sendFriendRequest(
        sender: userA,
        senderLevel: progA.level,
        targetUid: userA.uid,
      );
      expect(selfRes, FriendActionResult.cannotAddSelf);

      // Send request Alice -> Bob
      final sendRes = await sync.sendFriendRequest(
        sender: userA,
        senderLevel: progA.level,
        targetUid: userB.uid,
      );
      expect(sendRes, FriendActionResult.sent);

      final bobInbox = await sync.fetchIncomingRequests(userB.uid);
      expect(bobInbox.length, 1);
      expect(bobInbox.first.fromUid, userA.uid);

      // Bob accepts
      await sync.acceptFriendRequest(myUid: userB.uid, request: bobInbox.first);
      expect(await sync.fetchIncomingRequests(userB.uid), isEmpty);

      // Alice views sorted leaderboard (Bob #1 with 340 XP, Alice #2 with 120 XP)
      final board = await sync.fetchFriendsLeaderboard(
        currentUser: userA,
        myProgression: progA,
        forceRefresh: true,
      );
      expect(board.length, 2);
      expect(board[0].uid, userB.uid);
      expect(board[0].totalXp, 340);
      expect(board[1].uid, userA.uid);
      expect(board[1].totalXp, 120);
    });
  });
}
