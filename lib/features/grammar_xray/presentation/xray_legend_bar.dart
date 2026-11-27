import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../data/grammar_models.dart';

/// Compact collapsible Glass Legend Bar for Grammar X-Ray.
/// Tapping any case pill isolates that case and reveals a 1-sentence guide.
class XRayLegendBar extends StatelessWidget {
  const XRayLegendBar({
    super.key,
    required this.selectedCase,
    required this.onSelectCase,
  });

  final RussianCase? selectedCase;
  final ValueChanged<RussianCase?> onSelectCase;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final brightness = Theme.of(context).brightness;

    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      tintColor: glass.accentSapphire,
      tintOpacity: 0.1,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in RussianCase.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _CaseChip(
                      russianCase: c,
                      color: c.colorForBrightness(brightness),
                      isSelected: selectedCase == c,
                      isDimmed: selectedCase != null && selectedCase != c,
                      onTap: () =>
                          onSelectCase(selectedCase == c ? null : c),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                    color: glass.innerSpecular.withValues(alpha: 0.14),
                  ),
                  child: Text(
                    'PF / IPF = Verb Aspect',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: glass.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
          if (selectedCase != null) ...[
            const SizedBox(height: 8),
            Text(
              '${selectedCase!.englishName}: ${selectedCase!.coreFunction}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CaseChip extends StatelessWidget {
  const _CaseChip({
    required this.russianCase,
    required this.color,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
  });

  final RussianCase russianCase;
  final Color color;
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: isDimmed ? 0.45 : 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
              color: color.withValues(alpha: isSelected ? 0.28 : 0.14),
              border: Border.all(
                color: color.withValues(alpha: isSelected ? 0.85 : 0.45),
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  russianCase.shortCode,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
