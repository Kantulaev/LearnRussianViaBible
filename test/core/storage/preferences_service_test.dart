import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bible_game/core/storage/preferences_service.dart';

void main() {
  group('AppSettingsState.copyWith', () {
    test('preserves every field when no overrides are given', () {
      const state = AppSettingsState(
        themeMode: ThemeMode.dark,
        uiLocaleCode: 'ru',
        bridgeTranslationId: 'KJV',
        targetTranslationId: 'RBO',
        showTransliteration: true,
        showStressMarks: false,
        ttsSpeed: 1.5,
        dailyXpGoal: 100,
        russianFontFamily: 'Lora',
        russianFontSize: 24,
        bridgeFontFamily: 'Inter',
        bridgeFontSize: 16,
      );

      final copy = state.copyWith();

      expect(copy.themeMode, ThemeMode.dark);
      expect(copy.uiLocaleCode, 'ru');
      expect(copy.bridgeTranslationId, 'KJV');
      expect(copy.targetTranslationId, 'RBO');
      // Regression guard: copyWith used to hard-code showTransliteration:false.
      expect(copy.showTransliteration, isTrue);
      expect(copy.showStressMarks, isFalse);
      expect(copy.ttsSpeed, 1.5);
      expect(copy.dailyXpGoal, 100);
      expect(copy.russianFontFamily, 'Lora');
      expect(copy.russianFontSize, 24);
      expect(copy.bridgeFontFamily, 'Inter');
      expect(copy.bridgeFontSize, 16);
    });

    test('overrides only the requested fields', () {
      const state = AppSettingsState(showTransliteration: false);
      final copy = state.copyWith(showTransliteration: true, ttsSpeed: 0.8);

      expect(copy.showTransliteration, isTrue);
      expect(copy.ttsSpeed, 0.8);
      expect(copy.showStressMarks, state.showStressMarks);
    });
  });

  group('PreferencesService persistence', () {
    test('returns defaults when no SharedPreferences instance is available',
        () {
      final service = PreferencesService(null);
      final state = service.load();

      expect(state, const AppSettingsState());
    });

    test('round-trips transliteration & stress flags through storage', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PreferencesService(prefs);

      await service.save(
        const AppSettingsState().copyWith(
          showTransliteration: true,
          showStressMarks: false,
        ),
      );

      final reloaded = PreferencesService(prefs).load();
      expect(reloaded.showTransliteration, isTrue);
      expect(reloaded.showStressMarks, isFalse);
    });

    test('normalizes legacy BTK target translation to BTI', () async {
      SharedPreferences.setMockInitialValues({
        'settings_target_translation': 'BTK',
      });
      final prefs = await SharedPreferences.getInstance();

      final state = PreferencesService(prefs).load();
      expect(state.targetTranslationId, 'BTI');
    });

    test('clamps persisted font sizes into safe ranges', () async {
      SharedPreferences.setMockInitialValues({
        'settings_ru_font_size': 99.0,
        'settings_bridge_font_size': 1.0,
      });
      final prefs = await SharedPreferences.getInstance();

      final state = PreferencesService(prefs).load();
      expect(state.russianFontSize, 32.0);
      expect(state.bridgeFontSize, 12.0);
    });
  });

  group('ReaderFontRegistry', () {
    test('maps CUN/CUV translations to Chinese fonts', () {
      final fonts =
          ReaderFontRegistry.fontsFor(languageCode: 'zho', translationId: 'CUN');
      expect(fonts, ReaderFontRegistry.chineseFonts);
    });

    test('falls back to Cyrillic/Latin presets for unknown languages', () {
      final fonts = ReaderFontRegistry.fontsFor(
          languageCode: 'deu', translationId: 'luther1545');
      expect(fonts, ReaderFontRegistry.cyrillicAndLatin);
    });

    test('resolveFontFamily keeps saved family only if valid for script', () {
      expect(
        ReaderFontRegistry.resolveFontFamily(
          savedFamily: 'Amiri',
          languageCode: 'ara',
          translationId: 'nav',
        ),
        'Amiri',
      );
      expect(
        ReaderFontRegistry.resolveFontFamily(
          savedFamily: 'Amiri',
          languageCode: 'rus',
          translationId: 'RBO',
        ),
        ReaderFontRegistry.cyrillicAndLatin.first.id,
      );
    });
  });
}
