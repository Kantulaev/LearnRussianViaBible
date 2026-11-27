import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/biblical_bridge/data/biblical_terms_matcher.dart';
import '../audio/audio_service.dart';
import '../audio/ui_sound_service.dart';
import '../audio/wav_synth_generator.dart';
import '../language/script_helper.dart';
import '../theme/liquid_glass.dart';

/// Manages a single lightweight floating [WordMiniPill] overlay anchored to the
/// currently tapped Russian word, automatically dismissing on outside tap,
/// scroll, navigation/dispose, or after 3.5 seconds.
class WordMiniPillController {
  OverlayEntry? _entry;
  Timer? _dismissTimer;

  bool get isShowing => _entry != null;

  /// Resolves a concise English translation for [word] without opening any
  /// modal dialog or bottom sheet.
  static Future<String> resolveConciseTranslation({
    required String word,
    required String languageCode,
  }) async {
    final helper = ScriptHelperRegistry.forLanguage(languageCode);
    final gloss = helper.quickGloss(word);
    if (gloss != null && gloss.trim().isNotEmpty) {
      return gloss.trim();
    }

    try {
      final matcher = await BiblicalTermsMatcher.load();
      final term = matcher.matchWord(word);
      if (term != null && term.englishEquivalent.isNotEmpty) {
        return term.englishEquivalent;
      }
    } catch (_) {}

    final translit = helper.transliterate(word);
    if (translit.isNotEmpty && translit != word) {
      return translit;
    }
    return word;
  }

  /// Speaks [word] immediately and displays a floating Liquid Glass mini-pill
  /// anchored above (or below if near top) [anchorContext].
  Future<void> show({
    required BuildContext anchorContext,
    required String word,
    required String languageCode,
    required AudioService audioService,
  }) async {
    dismiss();

    // Speak tapped word immediately + crystalline wordPeek chime
    audioService.speak(word, languageCode: languageCode, speed: 1.0);
    try {
      ProviderScope.containerOf(anchorContext, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.wordPeek);
    } catch (_) {}

    final renderBox = anchorContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(anchorContext);
    if (renderBox == null || !renderBox.hasSize || overlay == null) return;

    final wordTopLeft = renderBox.localToGlobal(Offset.zero);
    final wordRect = wordTopLeft & renderBox.size;
    final translation = await resolveConciseTranslation(
      word: word,
      languageCode: languageCode,
    );

    if (!anchorContext.mounted) return;
    dismiss();

    final mediaSize = MediaQuery.sizeOf(anchorContext);
    final topPadding = MediaQuery.paddingOf(anchorContext).top;

    final showBelow = wordRect.top - topPadding < 76;
    const maxPillWidth = 220.0;
    const edgePadding = 12.0;

    final targetCenterX = wordRect.center.dx;
    final left = (targetCenterX - (maxPillWidth / 2)).clamp(
      edgePadding,
      (mediaSize.width - maxPillWidth - edgePadding).clamp(
        edgePadding,
        double.infinity,
      ),
    );
    final arrowOffsetX = (targetCenterX - left).clamp(16.0, maxPillWidth - 16.0);

    _entry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: dismiss,
              onPanStart: (_) => dismiss(),
            ),
          ),
          Positioned(
            left: left,
            top: showBelow ? wordRect.bottom + 6 : null,
            bottom: showBelow
                ? null
                : (mediaSize.height - wordRect.top) + 6,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxPillWidth),
              child: WordMiniPill(
                translation: translation,
                pointsDown: !showBelow,
                arrowOffsetX: arrowOffsetX,
              ),
            ),
          ),
        ],
      ),
    );

    overlay.insert(_entry!);
    _dismissTimer = Timer(const Duration(milliseconds: 3500), dismiss);
  }

  void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _entry?.remove();
    _entry = null;
  }

  void dispose() {
    dismiss();
  }
}

/// Ultra-clean frosted Liquid Glass mini-tooltip pill displaying ONLY the
/// concise English translation with a tiny pointer arrow toward the tapped word.
class WordMiniPill extends StatelessWidget {
  const WordMiniPill({
    super.key,
    required this.translation,
    this.pointsDown = true,
    this.arrowOffsetX = 48.0,
  });

  final String translation;
  final bool pointsDown;
  final double arrowOffsetX;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final fillColor = glass.isDark
        ? const Color(0xEE182342)
        : const Color(0xF5FFFFFF);
    final borderColor = glass.borderHighlight.withValues(alpha: 0.7);

    final pill = Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: fillColor,
          border: Border.all(color: borderColor, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: glass.shadowColor.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          translation,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: glass.textPrimary,
                fontWeight: FontWeight.w800,
              ),
        ),
      ),
    );

    final arrow = CustomPaint(
      size: const Size(12, 6),
      painter: _TrianglePainter(
        color: fillColor,
        borderColor: borderColor,
        pointsDown: pointsDown,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!pointsDown)
          Padding(
            padding: EdgeInsets.only(left: (arrowOffsetX - 6).clamp(8.0, 180.0)),
            child: arrow,
          ),
        pill,
        if (pointsDown)
          Padding(
            padding: EdgeInsets.only(left: (arrowOffsetX - 6).clamp(8.0, 180.0)),
            child: arrow,
          ),
      ],
    )
        .animate()
        .fadeIn(duration: 150.ms)
        .scale(
          begin: const Offset(0.88, 0.88),
          end: const Offset(1.0, 1.0),
          duration: 150.ms,
          curve: Curves.easeOutBack,
        );
  }
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter({
    required this.color,
    required this.borderColor,
    required this.pointsDown,
  });

  final Color color;
  final Color borderColor;
  final bool pointsDown;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointsDown) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close();
    } else {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter oldDelegate) =>
      color != oldDelegate.color || pointsDown != oldDelegate.pointsDown;
}
