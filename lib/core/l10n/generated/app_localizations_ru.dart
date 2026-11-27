// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'LearnRussianViaBible';

  @override
  String get tabLearn => 'Путь';

  @override
  String get tabReader => 'Читалка';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get tabSettings => 'Настройки';

  @override
  String levelLabel(int level) {
    return 'Уровень $level';
  }

  @override
  String xpLabel(int xp) {
    return '$xp XP';
  }

  @override
  String streakDays(int count) {
    return '$count дн.';
  }

  @override
  String dailyGoalProgress(int current, int goal) {
    return 'Цель $current/$goal XP';
  }

  @override
  String learningPairBadge(String bridge, String target) {
    return '$bridge -> $target';
  }

  @override
  String unitTitleFormat(int number, String title) {
    return 'Раздел $number: $title';
  }

  @override
  String get startLesson => 'Начать';

  @override
  String get practiceAgain => 'Повторить';

  @override
  String get lockedLesson => 'Завершите предыдущий урок';

  @override
  String get legendaryLesson => 'Легенда';

  @override
  String get continueButton => 'Далее';

  @override
  String get checkButton => 'Проверить';

  @override
  String get skipButton => 'Пропустить';

  @override
  String get gotItButton => 'Понятно';

  @override
  String get tryAgainButton => 'Ещё раз';

  @override
  String get listenNormal => 'Обычно 1.0x';

  @override
  String get listenSlow => 'Медленно 0.65x';

  @override
  String get transliterationToggle => 'Транслит';

  @override
  String get stressMarksToggle => 'Ударения';

  @override
  String get hintToggle => 'Подсказка';

  @override
  String get exerciseDiscoveryTitle => 'Изучите стих';

  @override
  String get exerciseDiscoveryHint =>
      'Нажмите на любое слово, чтобы услышать произношение и увидеть разбор.';

  @override
  String get exerciseWordBankTitle => 'Соберите перевод';

  @override
  String get exerciseClozeTitle => 'Вставьте пропущенное слово';

  @override
  String get exerciseMatchTitle => 'Найдите пары';

  @override
  String get exerciseListenTitle => 'Прослушайте и соберите';

  @override
  String get exerciseListenSelectTitle => 'Что вы услышали?';

  @override
  String get feedbackCorrectTitle => 'Отлично!';

  @override
  String get feedbackIncorrectTitle => 'Почти получилось';

  @override
  String get feedbackCorrectAnswerLabel => 'Правильный ответ:';

  @override
  String get mistakeReviewBanner => 'Повторение ошибок';

  @override
  String get outOfHeartsTitle => 'Закончились сердца';

  @override
  String get outOfHeartsBody =>
      'Повторите сохранённые ошибки, чтобы восстановить сердца, или подождите немного.';

  @override
  String get practiceMistakesButton => 'Работа над ошибками';

  @override
  String get lessonCompleteTitle => 'Урок завершён!';

  @override
  String get lessonCompleteSubtitle =>
      'Вы стали ещё ближе к свободному чтению Писания.';

  @override
  String get earnedXpLabel => 'Получено XP';

  @override
  String get accuracyLabel => 'Точность';

  @override
  String get streakUpdatedLabel => 'Серия';

  @override
  String levelUpBadge(int level) {
    return 'Новый уровень! Уровень $level';
  }

  @override
  String get readerTitle => 'Параллельное чтение';

  @override
  String get selectBook => 'Книга';

  @override
  String get selectChapter => 'Глава';

  @override
  String chapterNumber(int number) {
    return 'Глава $number';
  }

  @override
  String get playLessonFromChapter => 'Запустить урок по этой главе';

  @override
  String get sideBySideMode => 'Рядом';

  @override
  String get stackedMode => 'Сверху вниз';

  @override
  String get offlineBadge => 'Офлайн';

  @override
  String get cachedBadge => 'В кэше';

  @override
  String get streamedBadge => 'Онлайн';

  @override
  String get starterSeedBadge => 'Базовый набор';

  @override
  String get loadingChapter => 'Загрузка параллельной главы...';

  @override
  String get retryButton => 'Повторить';

  @override
  String get offlineLoadError =>
      'Не удалось загрузить главу. Проверьте сеть или скачайте перевод в Настройках.';

  @override
  String get profileTitle => 'Ваш прогресс';

  @override
  String get totalXpLabel => 'Всего XP';

  @override
  String get currentStreakLabel => 'Текущая серия';

  @override
  String get longestStreakLabel => 'Лучшая серия';

  @override
  String get versesPracticedLabel => 'Стихов изучено';

  @override
  String get weeklyActivityTitle => 'Активность за 7 дней';

  @override
  String get achievementsTitle => 'Достижения';

  @override
  String get mistakeBankTitle => 'Банк ошибок';

  @override
  String mistakeBankCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стиха ждут повторения',
      many: '$count стихов ждут повторения',
      few: '$count стиха ждут повторения',
      one: '1 стих ждёт повторения',
      zero: 'Ошибок нет! Отличный результат.',
    );
    return '$_temp0';
  }

  @override
  String get reviewMistakesButton => 'Повторить ошибки (+1 сердце)';

  @override
  String get settingsTitle => 'Настройки и переводы';

  @override
  String get appearanceSection => 'Оформление и язык';

  @override
  String get themeModeLabel => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get uiLanguageLabel => 'Язык интерфейса';

  @override
  String get studyPrefsSection => 'Обучение и озвучка';

  @override
  String get defaultTranslitLabel => 'Показывать транслитерацию';

  @override
  String get defaultStressLabel => 'Показывать ударения (базовые слова)';

  @override
  String get ttsSpeedLabel => 'Скорость озвучки';

  @override
  String get dailyGoalLabel => 'Дневная цель XP';

  @override
  String get translationsSection => 'Переводы Библии (Bolls · Офлайн JSON)';

  @override
  String get bridgeTranslationLabel => 'Родной язык (опора)';

  @override
  String get targetTranslationLabel => 'Изучаемый язык (цель)';

  @override
  String get searchTranslationsHint =>
      'Поиск: 1 лучший современный перевод на язык...';

  @override
  String get filterAll => 'Все';

  @override
  String get filterDownloaded => 'Офлайн';

  @override
  String get onlineStreamingMode => 'Онлайн-поток (0 МБ)';

  @override
  String get downloadedOfflineMode => 'Скачано офлайн';

  @override
  String get downloadOffline => 'Скачать офлайн';

  @override
  String get cancelDownload => 'Отмена';

  @override
  String get deleteOffline => 'Удалить копию';

  @override
  String get setAsBridge => 'Выбрать опорой';

  @override
  String get setAsTarget => 'Выбрать целью';

  @override
  String get activeBridgeTag => 'Опора';

  @override
  String get activeTargetTag => 'Цель';

  @override
  String get streamCacheTitle => 'Кэш загруженных глав';

  @override
  String get clearCacheButton => 'Очистить кэш';

  @override
  String get cacheClearedMessage => 'Кэш глав очищен.';

  @override
  String get refreshCatalog => 'Обновить каталог';

  @override
  String booksAndVersesCount(int books, int verses) {
    return '$books кн. · $verses ст.';
  }

  @override
  String get wordBreakdownTitle => 'Разбор слова';

  @override
  String get transliterationLabel => 'Транслитерация';

  @override
  String get closeButton => 'Закрыть';

  @override
  String get unitCreation => 'Сотворение мира';

  @override
  String get unitTheWord => 'В начале было Слово';

  @override
  String get unitBeatitudes => 'Заповеди блаженства';

  @override
  String get unitGoodShepherd => 'Добрый Пастырь';

  @override
  String lessonNum(int num) {
    return 'Урок $num';
  }

  @override
  String versesRange(int start, int end) {
    return 'Стихи $start–$end';
  }

  @override
  String get tabFriends => 'Друзья';

  @override
  String get signInTitle => 'Добро пожаловать в LearnRussianViaBible';

  @override
  String get signInSubtitle =>
      'Изучайте языки по параллельным текстам Библии. Войдите через Google, чтобы сохранить прогресс и соревноваться с друзьями.';

  @override
  String get signInWithGoogle => 'Войти через Google';

  @override
  String get signOutButton => 'Выйти из аккаунта';

  @override
  String get signedInAsLabel => 'Аккаунт Google';

  @override
  String get googleOnlyNotice =>
      'Вход только через Google · Бесплатная синхронизация Firebase Spark';

  @override
  String get authErrorGeneric =>
      'Не удалось войти через Google. Попробуйте ещё раз.';

  @override
  String get authErrorDesktopUnsupported =>
      'Интерактивный вход Google на этой платформе не поддерживается. Используйте Web, Android, iOS или macOS.';

  @override
  String get friendsTitle => 'Друзья и рейтинг';

  @override
  String get myFriendCodeLabel => 'Ваш код друга';

  @override
  String get copyCodeButton => 'Копировать';

  @override
  String get codeCopiedMessage => 'Код друга скопирован!';

  @override
  String get addFriendLabel => 'Добавить друга по коду';

  @override
  String get friendCodeHint => 'Введите код (напр. SL7K4M9Q)';

  @override
  String get findFriendButton => 'Найти';

  @override
  String get sendRequestButton => 'Отправить запрос';

  @override
  String get requestSentMessage => 'Запрос в друзья отправлен!';

  @override
  String get friendNotFoundMessage => 'Пользователь с таким кодом не найден.';

  @override
  String get cannotAddSelfMessage => 'Это ваш собственный код друга.';

  @override
  String get alreadyFriendsMessage => 'Этот пользователь уже у вас в друзьях.';

  @override
  String get pendingRequestsTitle => 'Запросы в друзья';

  @override
  String get acceptButton => 'Принять';

  @override
  String get declineButton => 'Отклонить';

  @override
  String get leaderboardTitle => 'Прогресс друзей';

  @override
  String get noFriendsYet =>
      'Поделитесь своим кодом или введите код друга выше, чтобы видеть серии и очки!';

  @override
  String get youLabel => 'Вы';

  @override
  String get cloudSyncBadge => 'В облаке';

  @override
  String get cloudSyncNowButton => 'Синхронизировать';

  @override
  String get syncCompleteMessage =>
      'Прогресс синхронизирован с аккаунтом Google.';
}
