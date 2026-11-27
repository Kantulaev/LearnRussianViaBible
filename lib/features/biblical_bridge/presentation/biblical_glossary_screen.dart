import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_service.dart';
import '../../../core/theme/liquid_glass.dart';
import '../data/biblical_term_models.dart';
import '../data/biblical_terms_matcher.dart';

/// Searchable Biblical Glossary screen showing Russian names, places, and
/// theological concepts alongside English equivalents and cultural notes.
class BiblicalGlossaryScreen extends StatefulWidget {
  const BiblicalGlossaryScreen({
    super.key,
    required this.audioService,
  });

  final AudioService audioService;

  @override
  State<BiblicalGlossaryScreen> createState() => _BiblicalGlossaryScreenState();
}

class _BiblicalGlossaryScreenState extends State<BiblicalGlossaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  BiblicalTermCategory? _categoryFilter;
  BiblicalTermsMatcher? _matcher;

  @override
  void initState() {
    super.initState();
    BiblicalTermsMatcher.load().then((m) {
      if (mounted) setState(() => _matcher = m);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final entries = _matcher?.entries ?? const <BiblicalTermEntry>[];
    final q = _query.trim().toLowerCase();

    final filtered = entries.where((e) {
      if (_categoryFilter != null && e.category != _categoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return e.russianLemma.toLowerCase().contains(q) ||
          e.englishEquivalent.toLowerCase().contains(q) ||
          e.transliteration.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    sliver: SliverToBoxAdapter(
                      child: GlassContainer(
                        elevated: true,
                        blurSigma: GlassTokens.blurElevated,
                        tintColor: glass.accentAmber,
                        tintOpacity: 0.14,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GlassIconButton(
                                  icon: LucideIcons.arrowLeft,
                                  size: 38,
                                  iconSize: 18,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Biblical Glossary',
                                    style: AppTypography.uiHeading(
                                      color: glass.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${filtered.length}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: glass.accentAmber,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _searchController,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: InputDecoration(
                                hintText: 'Search Russian or English term...',
                                prefixIcon:
                                    const Icon(LucideIcons.search, size: 18),
                                filled: true,
                                fillColor:
                                    glass.innerSpecular.withValues(alpha: 0.12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    GlassTokens.radiusMd,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                _FilterPill(
                                  label: 'All',
                                  selected: _categoryFilter == null,
                                  onTap: () =>
                                      setState(() => _categoryFilter = null),
                                ),
                                for (final cat in BiblicalTermCategory.values)
                                  _FilterPill(
                                    label: cat.name[0].toUpperCase() +
                                        cat.name.substring(1),
                                    selected: _categoryFilter == cat,
                                    onTap: () =>
                                        setState(() => _categoryFilter = cat),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_matcher == null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: glass.accentAmber,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          return RepaintBoundary(
                            child: GlassCard(
                              useBackdropFilter: false,
                              tintColor: glass.accentAmber,
                              tintOpacity: 0.08,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${entry.russianStressed}  ↔  ${entry.englishEquivalent}',
                                          style: AppTypography.scriptureStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: glass.textPrimary,
                                          ),
                                        ),
                                      ),
                                      GlassIconButton(
                                        icon: LucideIcons.volume2,
                                        size: 34,
                                        iconSize: 16,
                                        tintColor: glass.accentAmber,
                                        onPressed: () =>
                                            widget.audioService.speak(
                                          entry.russianLemma,
                                          languageCode: 'rus',
                                          speed: 0.85,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${entry.transliteration} · ${entry.category.name.toUpperCase()}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: glass.accentAmber,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    entry.shortNote,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: glass.textSecondary,
                                          height: 1.4,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      tintColor: selected ? glass.accentAmber : null,
      tintOpacity: selected ? 0.28 : 0.0,
      onPressed: onTap,
      child: Text(label),
    );
  }
}
