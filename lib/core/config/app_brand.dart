/// Centralized brand identity, mission copy, and warm human greetings across
/// Flutter UI, Share Cards, Web SEO/PWA manifests, Android, iOS, and Desktop.
abstract final class AppBrand {
  static const String appName = 'LearnRussianViaBible';
  static const String displayName = 'LearnRussianViaBible';
  static const String tagline = 'Warm, gentle Russian through Scripture';
  static const String shortDescription =
      'Learn Russian naturally through parallel Bible verses, gentle voice '
      'pronunciation, joyful mini-games, and peaceful daily practice.';
  static const String longDescription =
      '$appName welcomes every learner around an open, sunlit table of '
      'Scripture. Progress gently from two-word verses to full passages with '
      'context-aware Russian stress marks, warm human voice pronunciation, and '
      '10 brain-training mini-games — completely offline and distraction-free.';
  static const String supportEmail = 'hello@learnrussianviabible.web.app';
  static const String websiteUrl = 'https://learnrussianviabible.web.app';
  static const String version = '1.0.0';

  /// Warm, encouraging time-of-day welcome for the Learning Path.
  static String greetingForHour(int hour) {
    if (hour < 12) {
      return 'Good morning! Peace be with you — ready for a gentle step?';
    }
    if (hour < 18) {
      return 'Welcome back! One peaceful verse at a time.';
    }
    return 'Good evening! Unwind with a calm minute in the Word.';
  }
}
