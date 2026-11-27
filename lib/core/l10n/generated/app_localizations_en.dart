// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LearnRussianViaBible';

  @override
  String get tabLearn => 'Learn';

  @override
  String get tabReader => 'Reader';

  @override
  String get tabProfile => 'Profile';

  @override
  String get tabSettings => 'Settings';

  @override
  String levelLabel(int level) {
    return 'Level $level';
  }

  @override
  String xpLabel(int xp) {
    return '$xp XP';
  }

  @override
  String streakDays(int count) {
    return '${count}d';
  }

  @override
  String dailyGoalProgress(int current, int goal) {
    return 'Daily $current/$goal XP';
  }

  @override
  String learningPairBadge(String bridge, String target) {
    return '$bridge -> $target';
  }

  @override
  String unitTitleFormat(int number, String title) {
    return 'Unit $number: $title';
  }

  @override
  String get startLesson => 'Start';

  @override
  String get practiceAgain => 'Practice';

  @override
  String get lockedLesson => 'Complete previous lesson to unlock';

  @override
  String get legendaryLesson => 'Legendary';

  @override
  String get continueButton => 'Continue';

  @override
  String get checkButton => 'Check';

  @override
  String get skipButton => 'Skip';

  @override
  String get gotItButton => 'Got it';

  @override
  String get tryAgainButton => 'Try again';

  @override
  String get listenNormal => 'Normal 1.0x';

  @override
  String get listenSlow => 'Slow 0.65x';

  @override
  String get transliterationToggle => 'Translit';

  @override
  String get stressMarksToggle => 'Stress';

  @override
  String get hintToggle => 'Hint';

  @override
  String get exerciseDiscoveryTitle => 'Discover the Verse';

  @override
  String get exerciseDiscoveryHint =>
      'Tap any highlighted word to hear pronunciation and see its meaning.';

  @override
  String get exerciseWordBankTitle => 'Build the Translation';

  @override
  String get exerciseClozeTitle => 'Fill in the Missing Word';

  @override
  String get exerciseMatchTitle => 'Tap Matching Pairs';

  @override
  String get exerciseListenTitle => 'Listen and Build';

  @override
  String get exerciseListenSelectTitle => 'What did you hear?';

  @override
  String get feedbackCorrectTitle => 'Well done!';

  @override
  String get feedbackIncorrectTitle => 'Not quite';

  @override
  String get feedbackCorrectAnswerLabel => 'Correct answer:';

  @override
  String get mistakeReviewBanner => 'Reviewing Mistake Bank';

  @override
  String get outOfHeartsTitle => 'Out of Hearts';

  @override
  String get outOfHeartsBody =>
      'Practice your saved mistakes to restore hearts or wait for automatic regeneration.';

  @override
  String get practiceMistakesButton => 'Practice Mistakes';

  @override
  String get lessonCompleteTitle => 'Lesson Complete!';

  @override
  String get lessonCompleteSubtitle =>
      'You grew in Scripture and language mastery.';

  @override
  String get earnedXpLabel => 'XP Earned';

  @override
  String get accuracyLabel => 'Accuracy';

  @override
  String get streakUpdatedLabel => 'Streak';

  @override
  String levelUpBadge(int level) {
    return 'Level Up! Level $level';
  }

  @override
  String get readerTitle => 'Parallel Reader';

  @override
  String get selectBook => 'Book';

  @override
  String get selectChapter => 'Chapter';

  @override
  String chapterNumber(int number) {
    return 'Chapter $number';
  }

  @override
  String get playLessonFromChapter => 'Play Lesson from This Chapter';

  @override
  String get sideBySideMode => 'Side by Side';

  @override
  String get stackedMode => 'Stacked';

  @override
  String get offlineBadge => 'Offline';

  @override
  String get cachedBadge => 'Cached';

  @override
  String get streamedBadge => 'Streamed';

  @override
  String get starterSeedBadge => 'Starter Seed';

  @override
  String get loadingChapter => 'Streaming parallel chapter...';

  @override
  String get retryButton => 'Retry';

  @override
  String get offlineLoadError =>
      'Could not load chapter. Check connection or download an offline translation in Settings.';

  @override
  String get profileTitle => 'Your Journey';

  @override
  String get totalXpLabel => 'Total XP';

  @override
  String get currentStreakLabel => 'Current Streak';

  @override
  String get longestStreakLabel => 'Longest Streak';

  @override
  String get versesPracticedLabel => 'Verses Practiced';

  @override
  String get weeklyActivityTitle => '7-Day XP Activity';

  @override
  String get achievementsTitle => 'Achievements';

  @override
  String get mistakeBankTitle => 'Mistake Bank';

  @override
  String mistakeBankCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses ready to review',
      one: '1 verse ready to review',
      zero: 'No saved mistakes! You\'re sharp.',
    );
    return '$_temp0';
  }

  @override
  String get reviewMistakesButton => 'Review Mistakes (+1 Heart)';

  @override
  String get settingsTitle => 'Settings & Translations';

  @override
  String get appearanceSection => 'Appearance & Language';

  @override
  String get themeModeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get uiLanguageLabel => 'App Interface Language';

  @override
  String get studyPrefsSection => 'Study & Audio';

  @override
  String get defaultTranslitLabel => 'Show Transliteration by Default';

  @override
  String get defaultStressLabel => 'Show Stress Marks (Starter Words)';

  @override
  String get ttsSpeedLabel => 'Default Speech Speed';

  @override
  String get dailyGoalLabel => 'Daily XP Goal';

  @override
  String get translationsSection => 'Bible Translations (Bolls · Offline JSON)';

  @override
  String get bridgeTranslationLabel => 'Bridge Language (You Know)';

  @override
  String get targetTranslationLabel => 'Target Language (You Learn)';

  @override
  String get searchTranslationsHint =>
      'Search best modern translation per language...';

  @override
  String get filterAll => 'All';

  @override
  String get filterDownloaded => 'Offline';

  @override
  String get onlineStreamingMode => 'Online Streaming (0 MB)';

  @override
  String get downloadedOfflineMode => 'Downloaded Offline';

  @override
  String get downloadOffline => 'Download Offline';

  @override
  String get cancelDownload => 'Cancel';

  @override
  String get deleteOffline => 'Delete Offline Copy';

  @override
  String get setAsBridge => 'Set Bridge';

  @override
  String get setAsTarget => 'Set Target';

  @override
  String get activeBridgeTag => 'Bridge';

  @override
  String get activeTargetTag => 'Target';

  @override
  String get streamCacheTitle => 'Streamed Chapter Cache';

  @override
  String get clearCacheButton => 'Clear Cache';

  @override
  String get cacheClearedMessage => 'Streamed chapter cache cleared.';

  @override
  String get refreshCatalog => 'Refresh Catalog';

  @override
  String booksAndVersesCount(int books, int verses) {
    return '$books books · $verses verses';
  }

  @override
  String get wordBreakdownTitle => 'Word Breakdown';

  @override
  String get transliterationLabel => 'Transliteration';

  @override
  String get closeButton => 'Close';

  @override
  String get unitCreation => 'Creation';

  @override
  String get unitTheWord => 'In the Beginning Was the Word';

  @override
  String get unitBeatitudes => 'The Beatitudes';

  @override
  String get unitGoodShepherd => 'The Good Shepherd';

  @override
  String lessonNum(int num) {
    return 'Lesson $num';
  }

  @override
  String versesRange(int start, int end) {
    return 'Verses $start–$end';
  }

  @override
  String get tabFriends => 'Friends';

  @override
  String get signInTitle => 'Welcome to LearnRussianViaBible';

  @override
  String get signInSubtitle =>
      'Learn languages through parallel Bible texts. Sign in with Google to save your progress and study with friends.';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get signOutButton => 'Sign Out';

  @override
  String get signedInAsLabel => 'Google Account';

  @override
  String get googleOnlyNotice =>
      'Protected by Google Sign-In · Cloud synced on Firebase Spark Free Tier';

  @override
  String get authErrorGeneric =>
      'Could not sign in with Google. Please try again.';

  @override
  String get authErrorDesktopUnsupported =>
      'Interactive Google Sign-In popup is unavailable on this desktop build. Run on Web, Android, iOS, or macOS.';

  @override
  String get friendsTitle => 'Friends & Leaderboard';

  @override
  String get myFriendCodeLabel => 'Your Friend Code';

  @override
  String get copyCodeButton => 'Copy Code';

  @override
  String get codeCopiedMessage => 'Friend code copied!';

  @override
  String get addFriendLabel => 'Add Friend by Code';

  @override
  String get friendCodeHint => 'Enter code (e.g. SL7K4M9Q)';

  @override
  String get findFriendButton => 'Find';

  @override
  String get sendRequestButton => 'Send Request';

  @override
  String get requestSentMessage => 'Friend request sent!';

  @override
  String get friendNotFoundMessage => 'No user found with this friend code.';

  @override
  String get cannotAddSelfMessage => 'That is your own friend code.';

  @override
  String get alreadyFriendsMessage => 'Already in your friends list.';

  @override
  String get pendingRequestsTitle => 'Friend Requests';

  @override
  String get acceptButton => 'Accept';

  @override
  String get declineButton => 'Decline';

  @override
  String get leaderboardTitle => 'Friends Progress';

  @override
  String get noFriendsYet =>
      'Share your friend code or enter a friend\'s code above to compare streaks and XP!';

  @override
  String get youLabel => 'You';

  @override
  String get cloudSyncBadge => 'Synced';

  @override
  String get cloudSyncNowButton => 'Sync Now';

  @override
  String get syncCompleteMessage => 'Progress synced with Google account.';
}
