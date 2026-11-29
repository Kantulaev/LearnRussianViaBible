import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Font choice option tailored to a specific script/language.
@immutable
class ReaderFontOption {
  const ReaderFontOption(this.id, this.label);
  final String id;
  final String label;
}

/// Maps any Bible translation ISO language code / ID to appropriate font presets.
abstract final class ReaderFontRegistry {
  static const List<ReaderFontOption> cyrillicAndLatin = [
    ReaderFontOption('Rubik', 'Rubik'),
    ReaderFontOption('Lora', 'Lora Serif'),
    ReaderFontOption('Nunito', 'Nunito'),
    ReaderFontOption('Merriweather', 'Merriweather'),
    ReaderFontOption('Inter', 'Inter'),
    ReaderFontOption('PT Serif', 'PT Serif'),
  ];

  static const List<ReaderFontOption> chineseFonts = [
    ReaderFontOption('Noto Sans SC', 'Noto Sans 简体'),
    ReaderFontOption('Noto Serif SC', 'Noto Serif 宋体'),
    ReaderFontOption('ZCOOL XiaoWei', 'ZCOOL 小薇体'),
    ReaderFontOption('Ma Shan Zheng', '马善政楷体'),
  ];

  static const List<ReaderFontOption> japaneseFonts = [
    ReaderFontOption('Noto Sans JP', 'Noto Sans JP'),
    ReaderFontOption('Noto Serif JP', 'Noto Serif 明朝'),
    ReaderFontOption('M PLUS Rounded 1c', 'M PLUS Rounded'),
  ];

  static const List<ReaderFontOption> koreanFonts = [
    ReaderFontOption('Noto Sans KR', 'Noto Sans KR'),
    ReaderFontOption('Noto Serif KR', 'Noto Serif 명조'),
    ReaderFontOption('Nanum Gothic', 'Nanum Gothic'),
    ReaderFontOption('Gowun Batang', 'Gowun Batang'),
  ];

  static const List<ReaderFontOption> arabicFonts = [
    ReaderFontOption('Cairo', 'Cairo (نسخ)'),
    ReaderFontOption('Amiri', 'Amiri (أميـري)'),
    ReaderFontOption('Noto Naskh Arabic', 'Noto Naskh'),
    ReaderFontOption('Tajawal', 'Tajawal'),
  ];

  static const List<ReaderFontOption> hebrewFonts = [
    ReaderFontOption('Frank Ruhl Libre', 'Frank Ruhl'),
    ReaderFontOption('Heebo', 'Heebo'),
    ReaderFontOption('Rubik', 'Rubik'),
  ];

  static List<ReaderFontOption> fontsFor({
    required String languageCode,
    required String translationId,
  }) {
    final l = languageCode.trim().toLowerCase();
    final id = translationId.trim().toLowerCase();
    if (l == 'zho' ||
        l == 'chi' ||
        l == 'cmn' ||
        l.startsWith('zh') ||
        id.startsWith('cun') ||
        id.startsWith('cuv')) {
      return chineseFonts;
    }
    if (l == 'jpn' || l == 'ja' || id == 'jlb') {
      return japaneseFonts;
    }
    if (l == 'kor' || l == 'ko' || id == 'rnksv') {
      return koreanFonts;
    }
    if (l == 'ara' || l == 'ar' || id == 'nav') {
      return arabicFonts;
    }
    if (l == 'heb' || l == 'hbo' || l == 'he' || id == 'wlc') {
      return hebrewFonts;
    }
    return cyrillicAndLatin;
  }

  static String resolveFontFamily({
    required String savedFamily,
    required String languageCode,
    required String translationId,
  }) {
    final options = fontsFor(
      languageCode: languageCode,
      translationId: translationId,
    );
    for (final opt in options) {
      if (opt.id == savedFamily) return opt.id;
    }
    return options.first.id;
  }
}

/// Lightweight user preferences persisted via `shared_preferences`.
@immutable
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.uiLocaleCode = 'en',
    this.bridgeTranslationId = 'BSB',
    this.targetTranslationId = 'BTI',
    this.showTransliteration = false,
    this.showStressMarks = true,
    this.ttsSpeed = 1.0,
    this.dailyXpGoal = 50,
    this.russianFontFamily = 'Rubik',
    this.russianFontSize = 20.0,
    this.bridgeFontFamily = 'Nunito',
    this.bridgeFontSize = 15.0,
  });

  final ThemeMode themeMode;
  final String uiLocaleCode;
  final String bridgeTranslationId;
  final String targetTranslationId;
  final bool showTransliteration;
  final bool showStressMarks;
  final double ttsSpeed;
  final int dailyXpGoal;
  final String russianFontFamily;
  final double russianFontSize;
  final String bridgeFontFamily;
  final double bridgeFontSize;

  Locale get locale => Locale(uiLocaleCode);

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? uiLocaleCode,
    String? bridgeTranslationId,
    String? targetTranslationId,
    bool? showTransliteration,
    bool? showStressMarks,
    double? ttsSpeed,
    int? dailyXpGoal,
    String? russianFontFamily,
    double? russianFontSize,
    String? bridgeFontFamily,
    double? bridgeFontSize,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      uiLocaleCode: uiLocaleCode ?? this.uiLocaleCode,
      bridgeTranslationId: bridgeTranslationId ?? this.bridgeTranslationId,
      targetTranslationId: targetTranslationId ?? this.targetTranslationId,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showStressMarks: showStressMarks ?? this.showStressMarks,
      ttsSpeed: ttsSpeed ?? this.ttsSpeed,
      dailyXpGoal: dailyXpGoal ?? this.dailyXpGoal,
      russianFontFamily: russianFontFamily ?? this.russianFontFamily,
      russianFontSize: russianFontSize ?? this.russianFontSize,
      bridgeFontFamily: bridgeFontFamily ?? this.bridgeFontFamily,
      bridgeFontSize: bridgeFontSize ?? this.bridgeFontSize,
    );
  }
}

class PreferencesService {
  PreferencesService([this._prefs]);

  final SharedPreferences? _prefs;

  static const _kThemeMode = 'settings_theme_mode';
  static const _kUiLocale = 'settings_ui_locale';
  static const _kBridgeTranslation = 'settings_bridge_translation';
  static const _kTargetTranslation = 'settings_target_translation';
  static const _kShowTransliteration = 'settings_show_transliteration';
  static const _kShowStress = 'settings_show_stress';
  static const _kTtsSpeed = 'settings_tts_speed';
  static const _kDailyXpGoal = 'settings_daily_xp_goal';
  static const _kRuFontFamily = 'settings_ru_font_family';
  static const _kRuFontSize = 'settings_ru_font_size';
  static const _kBridgeFontFamily = 'settings_bridge_font_family';
  static const _kBridgeFontSize = 'settings_bridge_font_size';

  AppSettingsState load() {
    final prefs = _prefs;
    if (prefs == null) return const AppSettingsState();

    final themeName = prefs.getString(_kThemeMode);
    final themeMode = switch (themeName) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final savedTarget = prefs.getString(_kTargetTranslation);
    final normalizedTarget =
        (savedTarget == null || savedTarget == 'BTK') ? 'BTI' : savedTarget;

    return AppSettingsState(
      themeMode: themeMode,
      uiLocaleCode: prefs.getString(_kUiLocale) ?? 'en',
      bridgeTranslationId: prefs.getString(_kBridgeTranslation) ?? 'BSB',
      targetTranslationId: normalizedTarget,
      showTransliteration: prefs.getBool(_kShowTransliteration) ?? false,
      showStressMarks: prefs.getBool(_kShowStress) ?? true,
      ttsSpeed: prefs.getDouble(_kTtsSpeed) ?? 1.0,
      dailyXpGoal: prefs.getInt(_kDailyXpGoal) ?? 50,
      russianFontFamily: prefs.getString(_kRuFontFamily) ?? 'Rubik',
      russianFontSize: (prefs.getDouble(_kRuFontSize) ?? 20.0).clamp(14.0, 32.0),
      bridgeFontFamily: prefs.getString(_kBridgeFontFamily) ?? 'Nunito',
      bridgeFontSize: (prefs.getDouble(_kBridgeFontSize) ?? 15.0).clamp(12.0, 28.0),
    );
  }

  Future<void> save(AppSettingsState state) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await Future.wait([
      prefs.setString(_kThemeMode, state.themeMode.name),
      prefs.setString(_kUiLocale, state.uiLocaleCode),
      prefs.setString(_kBridgeTranslation, state.bridgeTranslationId),
      prefs.setString(_kTargetTranslation, state.targetTranslationId),
      prefs.setBool(_kShowTransliteration, state.showTransliteration),
      prefs.setBool(_kShowStress, state.showStressMarks),
      prefs.setDouble(_kTtsSpeed, state.ttsSpeed),
      prefs.setInt(_kDailyXpGoal, state.dailyXpGoal),
      prefs.setString(_kRuFontFamily, state.russianFontFamily),
      prefs.setDouble(_kRuFontSize, state.russianFontSize),
      prefs.setString(_kBridgeFontFamily, state.bridgeFontFamily),
      prefs.setDouble(_kBridgeFontSize, state.bridgeFontSize),
    ]);
  }
}
