import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../language/russian_stress_service.dart';
import '../theme/liquid_glass.dart';

/// Reusable Russian Scripture text widget that automatically watches
/// [showStressMarksProvider] and applies [RussianStressService] using a font
/// with clean combining-acute (`\u0301`) placement (`Rubik`).
class StressedRussianText extends ConsumerWidget {
  const StressedRussianText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.forceShowStress,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? forceShowStress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showStress = forceShowStress ?? ref.watch(showStressMarksProvider);
    final stressService = ref.watch(russianStressServiceProvider);
    final display = showStress == true
        ? stressService.addStressToText(text)
        : RussianStressService.stripStress(text);

    return Text(
      display,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      style: style ??
          AppTypography.scriptureStyle(
            color: context.glass.textPrimary,
          ),
    );
  }
}

/// Sleek Liquid Glass **`А́`** toggle pill for instant stress-mark switching.
class StressMarkTogglePill extends ConsumerWidget {
  const StressMarkTogglePill({
    super.key,
    this.showLabel = false,
  });

  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final enabled = ref.watch(showStressMarksProvider);

    return GlassButton(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusPill),
      ),
      tintColor: enabled ? glass.accentViolet : null,
      tintOpacity: enabled ? 0.28 : 0.0,
      onPressed: () => ref.read(showStressMarksProvider.notifier).toggle(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'А\u0301',
            style: AppTypography.scriptureStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: glass.textPrimary,
              height: 1.0,
            ),
          ),
          if (showLabel) ...[
            const SizedBox(width: 5),
            Text(
              enabled ? 'ON' : 'OFF',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
