import 'package:material_ui/material_ui.dart';

import '../theme/liquid_glass.dart';

/// Responsive verse typography widget that automatically scales Russian &
/// bridge font sizes based on combined character length to prevent clipping
/// or `RenderFlex` overflows on long Bible verses.
class AdaptiveVerseText extends StatelessWidget {
  const AdaptiveVerseText({
    super.key,
    required this.russianText,
    required this.bridgeText,
    this.transliteration,
    this.russianColor,
    this.bridgeColor,
    this.translitColor,
    this.textAlign = TextAlign.start,
  });

  final String russianText;
  final String bridgeText;
  final String? transliteration;
  final Color? russianColor;
  final Color? bridgeColor;
  final Color? translitColor;
  final TextAlign textAlign;

  static ({double russianSize, double bridgeSize}) fontSizesForLength(
    int totalChars,
  ) {
    if (totalChars < 90) return (russianSize: 22.0, bridgeSize: 15.0);
    if (totalChars <= 170) return (russianSize: 18.5, bridgeSize: 13.5);
    if (totalChars <= 260) return (russianSize: 15.5, bridgeSize: 12.5);
    return (russianSize: 13.5, bridgeSize: 11.5);
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final sizes = fontSizesForLength(russianText.length + bridgeText.length);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: textAlign == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          russianText,
          textAlign: textAlign,
          softWrap: true,
          style: AppTypography.scriptureStyle(
            fontSize: sizes.russianSize,
            fontWeight: FontWeight.w700,
            color: russianColor ?? glass.textPrimary,
            height: 1.38,
          ),
        ),
        if (transliteration != null && transliteration!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            transliteration!,
            textAlign: textAlign,
            softWrap: true,
            style: TextStyle(
              fontSize: (sizes.bridgeSize - 1.5).clamp(10.0, 14.0),
              fontStyle: FontStyle.italic,
              color: translitColor ?? glass.accentSapphire,
            ),
          ),
        ],
        if (bridgeText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            bridgeText,
            textAlign: textAlign,
            softWrap: true,
            style: TextStyle(
              fontSize: sizes.bridgeSize,
              color: bridgeColor ?? glass.textSecondary,
              height: 1.38,
            ),
          ),
        ],
      ],
    );
  }
}
