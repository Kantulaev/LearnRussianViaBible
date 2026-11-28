import 'dart:async';
import 'dart:math' as math;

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

  /// Resolves a concise translation for [word] without opening any
  /// modal dialog or bottom sheet, preferring smart alignment against
  /// [parallelVerseText] when available.
  static Future<String> resolveConciseTranslation({
    required String word,
    required String languageCode,
    String? parallelVerseText,
    String? targetVerseText,
    int? wordIndex,
  }) async {
    final helper = ScriptHelperRegistry.forLanguage(languageCode);
    final isParallelCjk = parallelVerseText != null &&
        RegExp(r'[\u4e00-\u9fff\u3040-\u30ff]').hasMatch(parallelVerseText);

    // For English/Latin parallel verses, check known glosses/terms first
    // if they match or refine the parallel verse.
    final gloss = !isParallelCjk ? helper.quickGloss(word) : null;
    if (gloss != null && gloss.trim().isNotEmpty) {
      return gloss.trim();
    }

    if (!isParallelCjk) {
      try {
        final matcher = await BiblicalTermsMatcher.load();
        final term = matcher.matchWord(word);
        if (term != null && term.englishEquivalent.isNotEmpty) {
          return term.englishEquivalent;
        }
      } catch (_) {}
    }

    // Smart alignment directly from the neighboring parallel translation.
    if (parallelVerseText != null && parallelVerseText.trim().isNotEmpty) {
      final aligned = alignFromParallelVerse(
        word: word,
        targetVerseText: targetVerseText,
        parallelVerseText: parallelVerseText,
        wordIndex: wordIndex,
      );
      if (aligned != null && aligned.isNotEmpty) {
        return aligned;
      }
    }

    final fallbackGloss = helper.quickGloss(word);
    if (fallbackGloss != null && fallbackGloss.trim().isNotEmpty) {
      return fallbackGloss.trim();
    }

    final translit = helper.transliterate(word);
    if (translit.isNotEmpty && translit != word) {
      return translit;
    }
    return word;
  }

  /// Smartly aligns [word] (at [wordIndex] in [targetVerseText]) to the
  /// corresponding word or short phrase in [parallelVerseText] without needing
  /// an external dictionary.
  static String? alignFromParallelVerse({
    required String word,
    required String parallelVerseText,
    String? targetVerseText,
    int? wordIndex,
  }) {
    final cleanTarget = (targetVerseText ?? '').trim();
    final targetWords = RegExp(r"[\p{L}\p{M}]+", unicode: true)
        .allMatches(cleanTarget)
        .map((m) => m.group(0)!)
        .toList(growable: false);

    final totalWords = targetWords.length;
    final idx = (wordIndex ??
            targetWords.indexWhere(
              (w) => w.toLowerCase() == word.toLowerCase(),
            ))
        .clamp(0, math.max(0, totalWords - 1));
    final ratio = totalWords <= 1 ? 0.5 : idx / (totalWords - 1);

    final isCjk =
        RegExp(r'[\u4e00-\u9fff\u3040-\u30ff]').hasMatch(parallelVerseText);
    if (isCjk) {
      final chars = parallelVerseText
          .replaceAll(RegExp(r'[\s\p{P}\p{S}]+', unicode: true), '');
      if (chars.isEmpty) return null;
      final center = (ratio * (chars.length - 1)).round();
      final isShortParticle = word.length <= 2;
      final span = isShortParticle ? 1 : 2;
      final start = (center - (span > 1 ? 1 : 0))
          .clamp(0, math.max(0, chars.length - span))
          .toInt();
      final end = (start + span).clamp(start + 1, chars.length).toInt();
      return chars.substring(start, end);
    }

    final bridgeWords = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true)
        .allMatches(parallelVerseText)
        .map((m) => m.group(0)!)
        .toList(growable: false);
    if (bridgeWords.isEmpty) return null;

    var center = (ratio * (bridgeWords.length - 1)).round();
    const skipArticles = {'the', 'a', 'an', 'of', 'to', 'el', 'la', 'le', 'un'};
    final isShortRussian = word.length <= 2;

    if (!isShortRussian && skipArticles.contains(bridgeWords[center].toLowerCase())) {
      for (final delta in const [1, -1, 2, -2]) {
        final cand = center + delta;
        if (cand >= 0 &&
            cand < bridgeWords.length &&
            !skipArticles.contains(bridgeWords[cand].toLowerCase())) {
          center = cand;
          break;
        }
      }
    }
    return bridgeWords[center];
  }

  /// Speaks [word] immediately (with tactile micro-SFX) without showing any
  /// floating tooltip overlay.
  Future<void> show({
    required BuildContext anchorContext,
    required String word,
    required String languageCode,
    required AudioService audioService,
    String? parallelVerseText,
    String? targetVerseText,
    int? wordIndex,
  }) async {
    dismiss();

    // Speak tapped word immediately + crystalline wordPeek chime
    audioService.speak(word, languageCode: languageCode, speed: 1.0);
    try {
      ProviderScope.containerOf(anchorContext, listen: false)
          .read(uiSoundServiceProvider)
          .play(UiSoundEffect.wordPeek);
    } catch (_) {}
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (!pointsDown) arrow,
        pill,
        if (pointsDown) arrow,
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
