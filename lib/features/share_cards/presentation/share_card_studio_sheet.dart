import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/language/russian_stress_service.dart';
import '../../../core/language/script_helper.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/adaptive_verse_text.dart';
import '../../../core/widgets/biblical_avatar_rig.dart';
import '../../avatar/providers/avatar_provider.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/share_card_exporter.dart';

enum ShareCardThemePreset {
  sapphireNight(
    label: 'Sapphire Night',
    colors: [Color(0xFF0A142D), Color(0xFF1D2B64), Color(0xFF1A103D)],
    textColor: Colors.white,
    accent: Color(0xFF38BDF8),
  ),
  amberDawn(
    label: 'Amber Dawn',
    colors: [Color(0xFF2B1228), Color(0xFF5D2140), Color(0xFF9C4E1B)],
    textColor: Colors.white,
    accent: Color(0xFFFBBF24),
  ),
  emeraldMist(
    label: 'Emerald Mist',
    colors: [Color(0xFF072227), Color(0xFF0F4C5C), Color(0xFF1B4332)],
    textColor: Colors.white,
    accent: Color(0xFF34D399),
  ),
  glacialPearl(
    label: 'Glacial Pearl',
    colors: [Color(0xFFF1F5F9), Color(0xFFE0F2FE), Color(0xFFFCE7F3)],
    textColor: Color(0xFF0F172A),
    accent: Color(0xFF0284C7),
  );

  const ShareCardThemePreset({
    required this.label,
    required this.colors,
    required this.textColor,
    required this.accent,
  });

  final String label;
  final List<Color> colors;
  final Color textColor;
  final Color accent;
}

/// Opens the Liquid Glass Card Studio modal for exporting high-res 9:16 or 1:1
/// bilingual Scripture artwork.
Future<void> showShareCardStudioSheet(
  BuildContext context, {
  required String reference,
  required String russianText,
  required String bridgeText,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ShareCardStudioSheet(
      reference: reference,
      russianText: russianText,
      bridgeText: bridgeText,
    ),
  );
}

class _ShareCardStudioSheet extends ConsumerStatefulWidget {
  const _ShareCardStudioSheet({
    required this.reference,
    required this.russianText,
    required this.bridgeText,
  });

  final String reference;
  final String russianText;
  final String bridgeText;

  @override
  ConsumerState<_ShareCardStudioSheet> createState() =>
      _ShareCardStudioSheetState();
}

class _ShareCardStudioSheetState
    extends ConsumerState<_ShareCardStudioSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _isStoryAspect = false; // false = 1:1 Square, true = 9:16 Story
  ShareCardThemePreset _preset = ShareCardThemePreset.sapphireNight;
  bool _showStress = true;
  bool _showTranslit = true;
  bool _showStats = true;
  bool _showWatermark = true;
  bool _showAvatarBadge = true;
  bool _busy = false;

  Future<void> _export({required bool share}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await ShareCardExporter.capturePng(_boundaryKey);
      if (bytes == null) return;
      final fileName =
          'learnrussianviabible_${DateTime.now().millisecondsSinceEpoch}.png';
      if (share) {
        await ShareCardExporter.sharePng(
          bytes: bytes,
          fileName: fileName,
          shareText: '${widget.reference} — ${widget.russianText}',
        );
      } else {
        final saved = await ShareCardExporter.savePng(
          bytes: bytes,
          fileName: fileName,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $saved')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final progression = ref.watch(progressionProvider);
    final avatarConfig = ref.watch(avatarConfigProvider);
    final stressService = ref.watch(russianStressServiceProvider);
    final helper = ScriptHelperRegistry.forLanguage('rus');
    final displayRu = _showStress
        ? stressService.addStressToText(
            helper.applyStressMarks(widget.russianText),
          )
        : RussianStressService.stripStress(widget.russianText);
    final translit = helper.transliterate(widget.russianText);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassContainer(
            elevated: true,
            blurSigma: GlassTokens.blurElevated,
            padding: const EdgeInsets.all(18),
            child: ListView(
              controller: scrollController,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.share2,
                        color: glass.accentSapphire, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Card Studio',
                        style: AppTypography.uiHeading(
                          fontSize: 18,
                          color: glass.textPrimary,
                        ),
                      ),
                    ),
                    GlassButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      tintColor: glass.accentSapphire,
                      tintOpacity: 0.2,
                      onPressed: () =>
                          setState(() => _isStoryAspect = !_isStoryAspect),
                      child: Text(_isStoryAspect ? '9:16 Story' : '1:1 Square'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Live Preview wrapped in RepaintBoundary
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _isStoryAspect ? 260 : 320,
                    ),
                    child: AspectRatio(
                      aspectRatio: _isStoryAspect ? 9 / 16 : 1.0,
                      child: RepaintBoundary(
                        key: _boundaryKey,
                        child: ShareableVerseArtwork(
                          reference: widget.reference,
                          russianText: displayRu,
                          bridgeText: widget.bridgeText,
                          transliteration: _showTranslit ? translit : null,
                          preset: _preset,
                          streak: progression.currentStreak,
                          level: progression.level,
                          showStats: _showStats,
                          showWatermark: _showWatermark,
                          avatarConfig: _showAvatarBadge ? avatarConfig : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Theme Presets
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final p in ShareCardThemePreset.values) ...[
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          tintColor: _preset == p ? p.accent : null,
                          tintOpacity: _preset == p ? 0.28 : 0.0,
                          onPressed: () => setState(() => _preset = p),
                          child: Text(
                            p.label,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Customization Toggles
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _StudioChip(
                      label: 'А\u0301 Stress',
                      selected: _showStress,
                      onTap: () => setState(() => _showStress = !_showStress),
                    ),
                    _StudioChip(
                      label: 'Translit',
                      selected: _showTranslit,
                      onTap: () =>
                          setState(() => _showTranslit = !_showTranslit),
                    ),
                    _StudioChip(
                      label: 'Streak & Lv',
                      selected: _showStats,
                      onTap: () => setState(() => _showStats = !_showStats),
                    ),
                    _StudioChip(
                      label: 'Watermark',
                      selected: _showWatermark,
                      onTap: () =>
                          setState(() => _showWatermark = !_showWatermark),
                    ),
                    _StudioChip(
                      label: 'Hero Badge',
                      selected: _showAvatarBadge,
                      onTap: () =>
                          setState(() => _showAvatarBadge = !_showAvatarBadge),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        tintColor: glass.accentSapphire,
                        tintOpacity: 0.3,
                        onPressed: _busy ? null : () => _export(share: true),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(LucideIcons.share2, size: 16),
                            SizedBox(width: 8),
                            Text('Share'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassButton(
                        tintColor: glass.accentEmerald,
                        tintOpacity: 0.26,
                        onPressed: _busy ? null : () => _export(share: false),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(LucideIcons.download, size: 16),
                            SizedBox(width: 8),
                            Text('Save Image'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Overflow-proof Liquid Glass verse card artwork for 9:16 and 1:1 exports.
class ShareableVerseArtwork extends StatelessWidget {
  const ShareableVerseArtwork({
    super.key,
    required this.reference,
    required this.russianText,
    required this.bridgeText,
    this.transliteration,
    required this.preset,
    this.streak = 0,
    this.level = 1,
    this.showStats = true,
    this.showWatermark = true,
    this.avatarConfig,
  });

  final String reference;
  final String russianText;
  final String bridgeText;
  final String? transliteration;
  final ShareCardThemePreset preset;
  final int streak;
  final int level;
  final bool showStats;
  final bool showWatermark;
  final UserAvatarConfig? avatarConfig;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: preset.colors,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: preset.accent.withValues(alpha: 0.22),
                        border: Border.all(
                          color: preset.accent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: preset.textColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (showStats)
                    Text(
                      '🔥 $streak · Lv $level',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: preset.textColor.withValues(alpha: 0.85),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth,
                      ),
                      child: AdaptiveVerseText(
                        russianText: russianText,
                        bridgeText: bridgeText,
                        transliteration: transliteration,
                        russianColor: preset.textColor,
                        bridgeColor: preset.textColor.withValues(alpha: 0.84),
                        translitColor: preset.accent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (showWatermark)
                    Text(
                      'LearnRussianViaBible',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: preset.textColor.withValues(alpha: 0.55),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  if (avatarConfig != null)
                    BiblicalAvatarRig(
                      config: avatarConfig!,
                      size: 32,
                      showFrame: true,
                      syncWithTts: false,
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StudioChip extends StatelessWidget {
  const _StudioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassButton(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tintColor: selected ? glass.accentViolet : null,
      tintOpacity: selected ? 0.24 : 0.0,
      onPressed: onTap,
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
