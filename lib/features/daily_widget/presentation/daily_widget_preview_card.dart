import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/adaptive_verse_text.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../share_cards/presentation/share_card_studio_sheet.dart';
import '../data/daily_widget_service.dart';

/// In-app Home Screen Widget Studio & Live Preview displayed in Settings.
class DailyWidgetPreviewCard extends ConsumerStatefulWidget {
  const DailyWidgetPreviewCard({super.key});

  @override
  ConsumerState<DailyWidgetPreviewCard> createState() =>
      _DailyWidgetPreviewCardState();
}

class _DailyWidgetPreviewCardState
    extends ConsumerState<DailyWidgetPreviewCard> {
  HydratedDailyVerse? _verse;
  bool _showStress = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int offsetDays = 0}) async {
    final settings = ref.read(appSettingsProvider);
    final repo = ref.read(bibleRepositoryProvider);
    final hydrated = await DailyWidgetService.hydrateVerse(
      repository: repo,
      bridgeTranslationId: settings.bridgeTranslationId,
      targetTranslationId: settings.targetTranslationId,
      date: DateTime.now().add(Duration(days: offsetDays)),
    );
    if (!mounted) return;
    setState(() => _verse = hydrated);
  }

  Future<void> _syncWidget() async {
    if (_verse == null || _syncing) return;
    setState(() => _syncing = true);
    final streak = ref.read(progressionProvider).currentStreak;
    await DailyWidgetService.syncToHomeWidget(
      verse: _verse!,
      currentStreak: streak,
      showStressMarks: _showStress,
    );
    if (mounted) {
      setState(() => _syncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Home Screen Widget synced!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final streak = ref.watch(progressionProvider).currentStreak;
    final v = _verse;

    return GlassCard(
      tintColor: glass.accentSapphire,
      tintOpacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.smartphone,
                  size: 18, color: glass.accentSapphire),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Home Screen Widget (Verse of the Day)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.refreshCw,
                size: 32,
                iconSize: 15,
                tooltip: 'Refresh preview',
                onPressed: () =>
                    _load(offsetDays: DateTime.now().second % 7),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (v == null)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    glass.accentSapphire.withValues(alpha: 0.24),
                    glass.accentViolet.withValues(alpha: 0.18),
                  ],
                ),
                border: Border.all(
                  color: glass.innerSpecular.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${v.entry.referenceRu} · ${v.entry.cefrLevel}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: glass.accentAmber,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const Spacer(),
                      Text(
                        '🔥 $streak',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AdaptiveVerseText(
                    russianText:
                        _showStress ? v.russianStressedText : v.russianText,
                    bridgeText: v.englishText,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GlassButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                tintColor: _showStress ? glass.accentViolet : null,
                tintOpacity: _showStress ? 0.24 : 0.0,
                onPressed: () => setState(() => _showStress = !_showStress),
                child: Text(
                  _showStress ? 'Stress: ON' : 'Stress: OFF',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              GlassButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                tintColor: glass.accentEmerald,
                tintOpacity: 0.22,
                onPressed: v == null
                    ? null
                    : () => context.push('/daily-drill/${v.entry.verseId}'),
                child: Text(
                  '60s Drill',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              GlassButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                tintColor: glass.accentSapphire,
                tintOpacity: 0.22,
                onPressed: v == null
                    ? null
                    : () => showShareCardStudioSheet(
                          context,
                          reference: v.entry.referenceRu,
                          russianText: v.russianText,
                          bridgeText: v.englishText,
                        ),
                child: Text(
                  'Share Card',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              GlassButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                tintColor: glass.accentAmber,
                tintOpacity: 0.22,
                onPressed: _syncing ? null : _syncWidget,
                child: Text(
                  _syncing ? 'Syncing...' : 'Sync Widget',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
