import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../data/study_track_models.dart';

/// Horizontal Liquid Glass Track Switcher Pill at the top of Learning Path.
class StudyTrackSwitcher extends StatelessWidget {
  const StudyTrackSwitcher({
    super.key,
    required this.tracks,
    required this.activeTrackId,
    required this.completedLessonIds,
    required this.onSelectTrack,
  });

  final List<StudyTrack> tracks;
  final String activeTrackId;
  final Set<String> completedLessonIds;
  final ValueChanged<String> onSelectTrack;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    if (tracks.isEmpty) return const SizedBox.shrink();

    StudyTrack? active;
    for (final t in tracks) {
      if (t.id == activeTrackId) {
        active = t;
        break;
      }
    }
    active ??= tracks.first;

    var totalLessons = 0;
    var doneLessons = 0;
    for (final u in active.units) {
      for (final l in u.lessons) {
        totalLessons++;
        if (completedLessonIds.contains(l.id)) {
          doneLessons++;
        }
      }
    }

    return GlassContainer(
      padding: const EdgeInsets.all(12),
      tintColor: glass.accentSapphire,
      tintOpacity: 0.10,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final track in tracks) ...[
                  _TrackPill(
                    label: track.title.split('&').first.trim(),
                    cefr: track.cefrLevel,
                    selected: active.id == track.id,
                    accent: _parseHex(track.accentColorHex, glass.accentViolet),
                    onTap: () => onSelectTrack(track.id),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(LucideIcons.compass, size: 15, color: glass.accentAmber),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  active.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: glass.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                '$doneLessons / $totalLessons',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: glass.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
            child: LinearProgressIndicator(
              value: totalLessons == 0 ? 0.0 : doneLessons / totalLessons,
              minHeight: 6,
              backgroundColor: glass.innerSpecular.withValues(alpha: 0.14),
              color: _parseHex(active.accentColorHex, glass.accentEmerald),
            ),
          ),
        ],
      ),
    );
  }

  Color _parseHex(String hex, Color fallback) {
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) {
      final val = int.tryParse('FF$cleaned', radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }
}

class _TrackPill extends StatelessWidget {
  const _TrackPill({
    required this.label,
    required this.cefr,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String cefr;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassButton(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusPill),
      ),
      tintColor: selected ? accent : null,
      tintOpacity: selected ? 0.28 : 0.0,
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: accent.withValues(alpha: 0.25),
            ),
            child: Text(
              cefr,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: glass.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: glass.textPrimary,
                ),
          ),
        ],
      ),
    );
  }
}
