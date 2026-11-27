import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight user preferences persisted via `shared_preferences`.
@immutable
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.uiLocaleCode = 'en',
    this.bridgeTranslationId = 'BSB',
    this.targetTranslationId = 'BTI',
    this.showTransliteration = true,
    this.showStressMarks = true,
    this.ttsSpeed = 1.0,
    this.dailyXpGoal = 50,
  });

  final ThemeMode themeMode;
  final String uiLocaleCode;
  final String bridgeTranslationId;
  final String targetTranslationId;
  final bool showTransliteration;
  final bool showStressMarks;
  final double ttsSpeed;
  final int dailyXpGoal;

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
  static const _kShowTranslit = 'settings_show_translit';
  static const _kShowStress = 'settings_show_stress';
  static const _kTtsSpeed = 'settings_tts_speed';
  static const _kDailyXpGoal = 'settings_daily_xp_goal';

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
      showTransliteration: prefs.getBool(_kShowTranslit) ?? true,
      showStressMarks: prefs.getBool(_kShowStress) ?? true,
      ttsSpeed: prefs.getDouble(_kTtsSpeed) ?? 1.0,
      dailyXpGoal: prefs.getInt(_kDailyXpGoal) ?? 50,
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
      prefs.setBool(_kShowTranslit, state.showTransliteration),
      prefs.setBool(_kShowStress, state.showStressMarks),
      prefs.setDouble(_kTtsSpeed, state.ttsSpeed),
      prefs.setInt(_kDailyXpGoal, state.dailyXpGoal),
    ]);
  }
}
