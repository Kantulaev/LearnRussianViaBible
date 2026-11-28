import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/language/russian_stress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RussianStressService', () {
    final service = RussianStressService(
      initialMap: {
        'начале': 'нача\u0301ле',
        'бога': 'бо\u0301га',
        'кто': 'кто',
        'нибудь': 'нибу\u0301дь',
        'землю': 'зе\u0301млю',
      },
    );

    test('preserves lowercase, Title Case, and ALL CAPS', () {
      expect(service.addStressToWord('начале'), 'нача\u0301ле');
      expect(service.addStressToWord('Начале'), 'Нача\u0301ле');
      expect(service.addStressToWord('НАЧАЛЕ'), 'НАЧА\u0301ЛЕ');
    });

    test('preserves punctuation and handles hyphenated words', () {
      expect(
        service.addStressToText('«В начале, — кто-нибудь сказал — Бога!»'),
        '«В нача\u0301ле, — кто-нибу\u0301дь сказа\u0301л — Бо\u0301га!»',
      );
    });

    test('skips monosyllabic words, words with ё, and already-stressed words', () {
      // Monosyllabic
      expect(service.addStressToWord('кто'), 'кто');
      expect(service.addStressToWord('свет'), 'свет');
      // Contains ё
      expect(service.addStressToWord('Пётр'), 'Пётр');
      expect(service.addStressToWord('живёт'), 'живёт');
      // Idempotent if already stressed
      const already = 'нача\u0301ле';
      expect(service.addStressToWord(already), already);
    });

    test('stripStress restores plain text cleanly for TTS and answer checks', () {
      const stressed = 'В нача\u0301ле сотвори\u0301л Бог не\u0301бо и зе\u0301млю.';
      expect(
        RussianStressService.stripStress(stressed),
        'В начале сотворил Бог небо и землю.',
      );
    });

    test('loads ru_stress_dict.json and curated layers from assets', () async {
      final loaded = await RussianStressService.loadFromAssets();
      expect(loaded.entryCount, greaterThan(500));
      expect(loaded.addStressToWord('начале'), 'нача\u0301ле');
      expect(loaded.addStressToWord('Иаков'), 'Иа\u0301ков');
    });
  });
}
