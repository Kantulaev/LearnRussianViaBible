import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_service.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/root_models.dart';

/// Interactive Liquid Glass Hub-and-Spoke / Grid Root Family Explorer sheet.
Future<void> showRootExplorerSheet(
  BuildContext context, {
  required RussianRootEntry root,
  required AudioService audioService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RootExplorerSheet(
      root: root,
      audioService: audioService,
    ),
  );
}

class _RootExplorerSheet extends ConsumerStatefulWidget {
  const _RootExplorerSheet({
    required this.root,
    required this.audioService,
  });

  final RussianRootEntry root;
  final AudioService audioService;

  @override
  ConsumerState<_RootExplorerSheet> createState() => _RootExplorerSheetState();
}

class _RootExplorerSheetState extends ConsumerState<_RootExplorerSheet> {
  final Set<String> _savedWords = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      try {
        ref.read(progressionProvider.notifier).recordRootExplored(widget.root.rootId);
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final members = widget.root.familyMembers;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassContainer(
            elevated: true,
            blurSigma: GlassTokens.blurElevated,
            tintColor: glass.accentViolet,
            tintOpacity: 0.16,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: ListView(
              controller: scrollController,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: glass.textTertiary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Central Glowing Root Orb
                Center(
                  child: GlassContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                    tintColor: glass.accentViolet,
                    tintOpacity: 0.28,
                    child: Column(
                      children: [
                        Text(
                          widget.root.rootDisplay,
                          style: AppTypography.scriptureStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Core meaning: ${widget.root.coreMeaning}',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: glass.accentAmber,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Derived Word Family Cards
                for (final member in members)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      useBackdropFilter: false,
                      padding: const EdgeInsets.all(14),
                      onTap: () => widget.audioService.speak(
                        member.word,
                        languageCode: 'rus',
                        speed: 0.85,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  member.stressed,
                                  style: AppTypography.scriptureStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: glass.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    GlassTokens.radiusPill,
                                  ),
                                  color: glass.accentSapphire
                                      .withValues(alpha: 0.2),
                                ),
                                child: Text(
                                  member.partOfSpeech,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: glass.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GlassIconButton(
                                icon: _savedWords.contains(member.word)
                                    ? LucideIcons.bookmarkCheck
                                    : LucideIcons.bookmark,
                                size: 32,
                                iconSize: 15,
                                tintColor: _savedWords.contains(member.word)
                                    ? glass.accentEmerald
                                    : glass.accentViolet,
                                onPressed: () {
                                  setState(() {
                                    if (_savedWords.contains(member.word)) {
                                      _savedWords.remove(member.word);
                                    } else {
                                      _savedWords.add(member.word);
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${member.transliteration} — ${member.englishMeaning}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: glass.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 8),
                          _MorphemeBreakdownBar(
                            breakdown: member.morphemeBreakdown,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MorphemeBreakdownBar extends StatelessWidget {
  const _MorphemeBreakdownBar({required this.breakdown});

  final String breakdown;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final parts = breakdown
        .split('+')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final palette = [
      glass.accentSapphire,
      glass.accentViolet,
      glass.accentEmerald,
      glass.accentAmber,
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: palette[i % palette.length].withValues(alpha: 0.2),
              border: Border.all(
                color: palette[i % palette.length].withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              parts[i],
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          if (i < parts.length - 1)
            Text(
              '+',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: glass.textTertiary),
            ),
        ],
      ],
    );
  }
}
