import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_service.dart';
import '../../../core/theme/liquid_glass.dart';
import '../data/root_models.dart';
import 'root_explorer_sheet.dart';

/// Bonus "Root Insight" card displayed on the post-lesson reward screen.
class PostLessonRootCard extends StatelessWidget {
  const PostLessonRootCard({
    super.key,
    required this.root,
    required this.audioService,
  });

  final RussianRootEntry root;
  final AudioService audioService;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final preview = root.familyMembers.take(3).toList();

    return GlassCard(
      tintColor: glass.accentViolet,
      tintOpacity: 0.16,
      onTap: () => showRootExplorerSheet(
        context,
        root: root,
        audioService: audioService,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, color: glass.accentViolet, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Root Insight · ${root.rootDisplay} (${root.coreMeaning})',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: glass.textPrimary,
                      ),
                ),
              ),
              Icon(LucideIcons.chevronRight,
                  size: 16, color: glass.textSecondary),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final m in preview)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                    color: glass.innerSpecular.withValues(alpha: 0.14),
                  ),
                  child: Text(
                    '${m.stressed} (${m.englishMeaning})',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: glass.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
