import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bible_game/core/theme/liquid_glass.dart';
import 'package:bible_game/core/widgets/biblical_mascot_rig.dart';

void main() {
  testWidgets(
      'BiblicalMascotWidget renders all 4 characters and 6 emotions cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final character in BiblicalCharacterId.values) {
      for (final emotion in MascotEmotion.values) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: Scaffold(
                body: Center(
                  child: BiblicalMascotWidget(
                    character: character,
                    emotion: emotion,
                    size: 90,
                    speechBubbleText: 'Keep going!',
                    syncWithTts: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.takeException(), isNull);
      }
    }

    // Verify Tap to Boop works without throwing
    await tester.tap(find.byType(BiblicalMascotWidget));
    await tester.pump(const Duration(milliseconds: 450));
    expect(tester.takeException(), isNull);
  });
}
