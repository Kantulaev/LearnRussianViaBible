import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'LearnRussianViaBible'**
  String get appTitle;

  /// No description provided for @tabLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get tabLearn;

  /// No description provided for @tabReader.
  ///
  /// In en, this message translates to:
  /// **'Reader'**
  String get tabReader;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelLabel(int level);

  /// No description provided for @xpLabel.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP'**
  String xpLabel(int xp);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String streakDays(int count);

  /// No description provided for @dailyGoalProgress.
  ///
  /// In en, this message translates to:
  /// **'Daily {current}/{goal} XP'**
  String dailyGoalProgress(int current, int goal);

  /// No description provided for @learningPairBadge.
  ///
  /// In en, this message translates to:
  /// **'{bridge} -> {target}'**
  String learningPairBadge(String bridge, String target);

  /// No description provided for @unitTitleFormat.
  ///
  /// In en, this message translates to:
  /// **'Unit {number}: {title}'**
  String unitTitleFormat(int number, String title);

  /// No description provided for @startLesson.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startLesson;

  /// No description provided for @practiceAgain.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practiceAgain;

  /// No description provided for @lockedLesson.
  ///
  /// In en, this message translates to:
  /// **'Complete previous lesson to unlock'**
  String get lockedLesson;

  /// No description provided for @legendaryLesson.
  ///
  /// In en, this message translates to:
  /// **'Legendary'**
  String get legendaryLesson;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @checkButton.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get checkButton;

  /// No description provided for @skipButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipButton;

  /// No description provided for @gotItButton.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotItButton;

  /// No description provided for @tryAgainButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainButton;

  /// No description provided for @listenNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal 1.0x'**
  String get listenNormal;

  /// No description provided for @listenSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow 0.65x'**
  String get listenSlow;

  /// No description provided for @transliterationToggle.
  ///
  /// In en, this message translates to:
  /// **'Translit'**
  String get transliterationToggle;

  /// No description provided for @stressMarksToggle.
  ///
  /// In en, this message translates to:
  /// **'Stress'**
  String get stressMarksToggle;

  /// No description provided for @hintToggle.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hintToggle;

  /// No description provided for @exerciseDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover the Verse'**
  String get exerciseDiscoveryTitle;

  /// No description provided for @exerciseDiscoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any highlighted word to hear pronunciation and see its meaning.'**
  String get exerciseDiscoveryHint;

  /// No description provided for @exerciseWordBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Build the Translation'**
  String get exerciseWordBankTitle;

  /// No description provided for @exerciseClozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill in the Missing Word'**
  String get exerciseClozeTitle;

  /// No description provided for @exerciseMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Tap Matching Pairs'**
  String get exerciseMatchTitle;

  /// No description provided for @exerciseListenTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen and Build'**
  String get exerciseListenTitle;

  /// No description provided for @exerciseListenSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'What did you hear?'**
  String get exerciseListenSelectTitle;

  /// No description provided for @feedbackCorrectTitle.
  ///
  /// In en, this message translates to:
  /// **'Well done!'**
  String get feedbackCorrectTitle;

  /// No description provided for @feedbackIncorrectTitle.
  ///
  /// In en, this message translates to:
  /// **'Not quite'**
  String get feedbackIncorrectTitle;

  /// No description provided for @feedbackCorrectAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Correct answer:'**
  String get feedbackCorrectAnswerLabel;

  /// No description provided for @mistakeReviewBanner.
  ///
  /// In en, this message translates to:
  /// **'Reviewing Mistake Bank'**
  String get mistakeReviewBanner;

  /// No description provided for @outOfHeartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of Hearts'**
  String get outOfHeartsTitle;

  /// No description provided for @outOfHeartsBody.
  ///
  /// In en, this message translates to:
  /// **'Practice your saved mistakes to restore hearts or wait for automatic regeneration.'**
  String get outOfHeartsBody;

  /// No description provided for @practiceMistakesButton.
  ///
  /// In en, this message translates to:
  /// **'Practice Mistakes'**
  String get practiceMistakesButton;

  /// No description provided for @lessonCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson Complete!'**
  String get lessonCompleteTitle;

  /// No description provided for @lessonCompleteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You grew in Scripture and language mastery.'**
  String get lessonCompleteSubtitle;

  /// No description provided for @earnedXpLabel.
  ///
  /// In en, this message translates to:
  /// **'XP Earned'**
  String get earnedXpLabel;

  /// No description provided for @accuracyLabel.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracyLabel;

  /// No description provided for @streakUpdatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streakUpdatedLabel;

  /// No description provided for @levelUpBadge.
  ///
  /// In en, this message translates to:
  /// **'Level Up! Level {level}'**
  String levelUpBadge(int level);

  /// No description provided for @readerTitle.
  ///
  /// In en, this message translates to:
  /// **'Parallel Reader'**
  String get readerTitle;

  /// No description provided for @selectBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get selectBook;

  /// No description provided for @selectChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get selectChapter;

  /// No description provided for @chapterNumber.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterNumber(int number);

  /// No description provided for @playLessonFromChapter.
  ///
  /// In en, this message translates to:
  /// **'Play Lesson from This Chapter'**
  String get playLessonFromChapter;

  /// No description provided for @sideBySideMode.
  ///
  /// In en, this message translates to:
  /// **'Side by Side'**
  String get sideBySideMode;

  /// No description provided for @stackedMode.
  ///
  /// In en, this message translates to:
  /// **'Stacked'**
  String get stackedMode;

  /// No description provided for @offlineBadge.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineBadge;

  /// No description provided for @cachedBadge.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get cachedBadge;

  /// No description provided for @streamedBadge.
  ///
  /// In en, this message translates to:
  /// **'Streamed'**
  String get streamedBadge;

  /// No description provided for @starterSeedBadge.
  ///
  /// In en, this message translates to:
  /// **'Starter Seed'**
  String get starterSeedBadge;

  /// No description provided for @loadingChapter.
  ///
  /// In en, this message translates to:
  /// **'Streaming parallel chapter...'**
  String get loadingChapter;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryButton;

  /// No description provided for @offlineLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load chapter. Check connection or download an offline translation in Settings.'**
  String get offlineLoadError;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Journey'**
  String get profileTitle;

  /// No description provided for @totalXpLabel.
  ///
  /// In en, this message translates to:
  /// **'Total XP'**
  String get totalXpLabel;

  /// No description provided for @currentStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get currentStreakLabel;

  /// No description provided for @longestStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Longest Streak'**
  String get longestStreakLabel;

  /// No description provided for @versesPracticedLabel.
  ///
  /// In en, this message translates to:
  /// **'Verses Practiced'**
  String get versesPracticedLabel;

  /// No description provided for @weeklyActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'7-Day XP Activity'**
  String get weeklyActivityTitle;

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievementsTitle;

  /// No description provided for @mistakeBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Mistake Bank'**
  String get mistakeBankTitle;

  /// No description provided for @mistakeBankCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No saved mistakes! You\'re sharp.} =1{1 verse ready to review} other{{count} verses ready to review}}'**
  String mistakeBankCount(int count);

  /// No description provided for @reviewMistakesButton.
  ///
  /// In en, this message translates to:
  /// **'Review Mistakes (+1 Heart)'**
  String get reviewMistakesButton;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings & Translations'**
  String get settingsTitle;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get appearanceSection;

  /// No description provided for @themeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeModeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @uiLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'App Interface Language'**
  String get uiLanguageLabel;

  /// No description provided for @studyPrefsSection.
  ///
  /// In en, this message translates to:
  /// **'Study & Audio'**
  String get studyPrefsSection;

  /// No description provided for @defaultTranslitLabel.
  ///
  /// In en, this message translates to:
  /// **'Show Transliteration by Default'**
  String get defaultTranslitLabel;

  /// No description provided for @defaultStressLabel.
  ///
  /// In en, this message translates to:
  /// **'Show Stress Marks (Starter Words)'**
  String get defaultStressLabel;

  /// No description provided for @ttsSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Default Speech Speed'**
  String get ttsSpeedLabel;

  /// No description provided for @dailyGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily XP Goal'**
  String get dailyGoalLabel;

  /// No description provided for @translationsSection.
  ///
  /// In en, this message translates to:
  /// **'Bible Translations (Bolls · Offline JSON)'**
  String get translationsSection;

  /// No description provided for @bridgeTranslationLabel.
  ///
  /// In en, this message translates to:
  /// **'Bridge Language (You Know)'**
  String get bridgeTranslationLabel;

  /// No description provided for @targetTranslationLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Language (You Learn)'**
  String get targetTranslationLabel;

  /// No description provided for @searchTranslationsHint.
  ///
  /// In en, this message translates to:
  /// **'Search best modern translation per language...'**
  String get searchTranslationsHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get filterDownloaded;

  /// No description provided for @onlineStreamingMode.
  ///
  /// In en, this message translates to:
  /// **'Online Streaming (0 MB)'**
  String get onlineStreamingMode;

  /// No description provided for @downloadedOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Downloaded Offline'**
  String get downloadedOfflineMode;

  /// No description provided for @downloadOffline.
  ///
  /// In en, this message translates to:
  /// **'Download Offline'**
  String get downloadOffline;

  /// No description provided for @cancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelDownload;

  /// No description provided for @deleteOffline.
  ///
  /// In en, this message translates to:
  /// **'Delete Offline Copy'**
  String get deleteOffline;

  /// No description provided for @setAsBridge.
  ///
  /// In en, this message translates to:
  /// **'Set Bridge'**
  String get setAsBridge;

  /// No description provided for @setAsTarget.
  ///
  /// In en, this message translates to:
  /// **'Set Target'**
  String get setAsTarget;

  /// No description provided for @activeBridgeTag.
  ///
  /// In en, this message translates to:
  /// **'Bridge'**
  String get activeBridgeTag;

  /// No description provided for @activeTargetTag.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get activeTargetTag;

  /// No description provided for @streamCacheTitle.
  ///
  /// In en, this message translates to:
  /// **'Streamed Chapter Cache'**
  String get streamCacheTitle;

  /// No description provided for @clearCacheButton.
  ///
  /// In en, this message translates to:
  /// **'Clear Cache'**
  String get clearCacheButton;

  /// No description provided for @cacheClearedMessage.
  ///
  /// In en, this message translates to:
  /// **'Streamed chapter cache cleared.'**
  String get cacheClearedMessage;

  /// No description provided for @refreshCatalog.
  ///
  /// In en, this message translates to:
  /// **'Refresh Catalog'**
  String get refreshCatalog;

  /// No description provided for @booksAndVersesCount.
  ///
  /// In en, this message translates to:
  /// **'{books} books · {verses} verses'**
  String booksAndVersesCount(int books, int verses);

  /// No description provided for @wordBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Word Breakdown'**
  String get wordBreakdownTitle;

  /// No description provided for @transliterationLabel.
  ///
  /// In en, this message translates to:
  /// **'Transliteration'**
  String get transliterationLabel;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @unitCreation.
  ///
  /// In en, this message translates to:
  /// **'Creation'**
  String get unitCreation;

  /// No description provided for @unitTheWord.
  ///
  /// In en, this message translates to:
  /// **'In the Beginning Was the Word'**
  String get unitTheWord;

  /// No description provided for @unitBeatitudes.
  ///
  /// In en, this message translates to:
  /// **'The Beatitudes'**
  String get unitBeatitudes;

  /// No description provided for @unitGoodShepherd.
  ///
  /// In en, this message translates to:
  /// **'The Good Shepherd'**
  String get unitGoodShepherd;

  /// No description provided for @lessonNum.
  ///
  /// In en, this message translates to:
  /// **'Lesson {num}'**
  String lessonNum(int num);

  /// No description provided for @versesRange.
  ///
  /// In en, this message translates to:
  /// **'Verses {start}–{end}'**
  String versesRange(int start, int end);

  /// No description provided for @tabFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get tabFriends;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to LearnRussianViaBible'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Learn languages through parallel Bible texts. Sign in with Google to save your progress and study with friends.'**
  String get signInSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @signOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutButton;

  /// No description provided for @signedInAsLabel.
  ///
  /// In en, this message translates to:
  /// **'Google Account'**
  String get signedInAsLabel;

  /// No description provided for @googleOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'Protected by Google Sign-In · Cloud synced on Firebase Spark Free Tier'**
  String get googleOnlyNotice;

  /// No description provided for @authErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with Google. Please try again.'**
  String get authErrorGeneric;

  /// No description provided for @authErrorDesktopUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Interactive Google Sign-In popup is unavailable on this desktop build. Run on Web, Android, iOS, or macOS.'**
  String get authErrorDesktopUnsupported;

  /// No description provided for @friendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends & Leaderboard'**
  String get friendsTitle;

  /// No description provided for @myFriendCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Friend Code'**
  String get myFriendCodeLabel;

  /// No description provided for @copyCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get copyCodeButton;

  /// No description provided for @codeCopiedMessage.
  ///
  /// In en, this message translates to:
  /// **'Friend code copied!'**
  String get codeCopiedMessage;

  /// No description provided for @addFriendLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Friend by Code'**
  String get addFriendLabel;

  /// No description provided for @friendCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter code (e.g. SL7K4M9Q)'**
  String get friendCodeHint;

  /// No description provided for @findFriendButton.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get findFriendButton;

  /// No description provided for @sendRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Send Request'**
  String get sendRequestButton;

  /// No description provided for @requestSentMessage.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent!'**
  String get requestSentMessage;

  /// No description provided for @friendNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No user found with this friend code.'**
  String get friendNotFoundMessage;

  /// No description provided for @cannotAddSelfMessage.
  ///
  /// In en, this message translates to:
  /// **'That is your own friend code.'**
  String get cannotAddSelfMessage;

  /// No description provided for @alreadyFriendsMessage.
  ///
  /// In en, this message translates to:
  /// **'Already in your friends list.'**
  String get alreadyFriendsMessage;

  /// No description provided for @pendingRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend Requests'**
  String get pendingRequestsTitle;

  /// No description provided for @acceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptButton;

  /// No description provided for @declineButton.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineButton;

  /// No description provided for @leaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends Progress'**
  String get leaderboardTitle;

  /// No description provided for @noFriendsYet.
  ///
  /// In en, this message translates to:
  /// **'Share your friend code or enter a friend\'s code above to compare streaks and XP!'**
  String get noFriendsYet;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @cloudSyncBadge.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get cloudSyncBadge;

  /// No description provided for @cloudSyncNowButton.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get cloudSyncNowButton;

  /// No description provided for @syncCompleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Progress synced with Google account.'**
  String get syncCompleteMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
