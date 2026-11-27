import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';

/// Settings & HelloAO Bible Translation Manager screen.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyOffline = false;

  List<BibleTranslation>? _cachedAll;
  String? _cachedQuery;
  bool? _cachedOnlyOffline;
  int _cachedOfflineCount = -1;
  List<BibleTranslation> _cachedFiltered = const [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BibleTranslation> _filterTranslations(
    List<BibleTranslation> allTranslations,
    Map<String, DownloadedTranslationInfo> offlineById,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    if (identical(_cachedAll, allTranslations) &&
        _cachedQuery == q &&
        _cachedOnlyOffline == _onlyOffline &&
        _cachedOfflineCount == offlineById.length) {
      return _cachedFiltered;
    }

    final result = allTranslations.where((t) {
      if (_onlyOffline && !offlineById.containsKey(t.id)) return false;
      if (q.isEmpty) return true;
      return t.id.toLowerCase().contains(q) ||
          t.name.toLowerCase().contains(q) ||
          t.englishName.toLowerCase().contains(q) ||
          t.shortName.toLowerCase().contains(q) ||
          t.languageName.toLowerCase().contains(q) ||
          (t.languageEnglishName?.toLowerCase().contains(q) ?? false);
    }).toList();

    _cachedAll = allTranslations;
    _cachedQuery = q;
    _cachedOnlyOffline = _onlyOffline;
    _cachedOfflineCount = offlineById.length;
    _cachedFiltered = result;
    return result;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    final catalogAsync = ref.watch(availableTranslationsProvider);
    final offlineAsync = ref.watch(offlineTranslationsProvider);
    final downloadController =
        ref.read(offlineDownloadControllerProvider.notifier);
    final cacheStatsAsync = ref.watch(streamCacheStatsProvider);

    final offlineById = <String, DownloadedTranslationInfo>{
      for (final info in offlineAsync.asData?.value ?? const [])
        info.translationId: info,
    };

    final allTranslations = catalogAsync.asData?.value ?? const <BibleTranslation>[];
    final filtered = _filterTranslations(allTranslations, offlineById);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverList.list(
            children: [
              // Appearance & UI Locale Card
              GlassCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.settings, color: glass.accentViolet),
                        const SizedBox(width: 10),
                        Text(
                          l10n.settingsTitle,
                          style:
                              AppTypography.uiHeading(color: glass.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.themeModeLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: glass.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GlassButton(
                          tintColor: settings.themeMode == ThemeMode.system
                              ? glass.accentSapphire
                              : null,
                          tintOpacity:
                              settings.themeMode == ThemeMode.system ? 0.3 : 0.0,
                          onPressed: () =>
                              settingsNotifier.setThemeMode(ThemeMode.system),
                          child: Text(l10n.themeSystem),
                        ),
                        GlassButton(
                          tintColor: settings.themeMode == ThemeMode.light
                              ? glass.accentAmber
                              : null,
                          tintOpacity:
                              settings.themeMode == ThemeMode.light ? 0.3 : 0.0,
                          onPressed: () =>
                              settingsNotifier.setThemeMode(ThemeMode.light),
                          child: Text(l10n.themeLight),
                        ),
                        GlassButton(
                          tintColor: settings.themeMode == ThemeMode.dark
                              ? glass.accentViolet
                              : null,
                          tintOpacity:
                              settings.themeMode == ThemeMode.dark ? 0.3 : 0.0,
                          onPressed: () =>
                              settingsNotifier.setThemeMode(ThemeMode.dark),
                          child: Text(l10n.themeDark),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.uiLanguageLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: glass.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        GlassButton(
                          tintColor: settings.uiLocaleCode == 'en'
                              ? glass.accentSapphire
                              : null,
                          tintOpacity:
                              settings.uiLocaleCode == 'en' ? 0.3 : 0.0,
                          onPressed: () => settingsNotifier.setUiLocale('en'),
                          child: const Text('English'),
                        ),
                        GlassButton(
                          tintColor: settings.uiLocaleCode == 'ru'
                              ? glass.accentSapphire
                              : null,
                          tintOpacity:
                              settings.uiLocaleCode == 'ru' ? 0.3 : 0.0,
                          onPressed: () => settingsNotifier.setUiLocale('ru'),
                          child: const Text('Русский'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Study & Audio Preferences
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.slidersHorizontal,
                            size: 18, color: glass.accentSapphire),
                        const SizedBox(width: 8),
                        Text(
                          l10n.studyPrefsSection,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _SettingsSwitchRow(
                      label: l10n.defaultTranslitLabel,
                      value: settings.showTransliteration,
                      onChanged: settingsNotifier.setShowTransliteration,
                    ),
                    const SizedBox(height: 6),
                    _SettingsSwitchRow(
                      label: l10n.defaultStressLabel,
                      value: settings.showStressMarks,
                      onChanged: settingsNotifier.setShowStressMarks,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.ttsSpeedLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: glass.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final speed in [0.65, 0.85, 1.0])
                          GlassButton(
                            tintColor: (settings.ttsSpeed - speed).abs() < 0.05
                                ? glass.accentAmber
                                : null,
                            tintOpacity:
                                (settings.ttsSpeed - speed).abs() < 0.05
                                    ? 0.28
                                    : 0.0,
                            onPressed: () =>
                                settingsNotifier.setTtsSpeed(speed),
                            child: Text('${speed.toStringAsFixed(2)}x'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.dailyGoalLabel,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: glass.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final goal in [30, 50, 80, 120])
                          GlassButton(
                            tintColor: settings.dailyXpGoal == goal
                                ? glass.accentEmerald
                                : null,
                            tintOpacity:
                                settings.dailyXpGoal == goal ? 0.28 : 0.0,
                            onPressed: () =>
                                settingsNotifier.setDailyXpGoal(goal),
                            child: Text('$goal XP'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Streamed Chapter Cache Card
              GlassCard(
                tintColor: glass.accentAmber,
                tintOpacity: 0.08,
                child: Row(
                  children: [
                    Icon(LucideIcons.database,
                        color: glass.accentAmber, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.streamCacheTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cacheStatsAsync.when(
                              data: (s) =>
                                  '${_formatBytes(s.sizeBytes)} · ${s.chapterCount}',
                              loading: () => '...',
                              error: (_, _) => '0 KB',
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: glass.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    GlassButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      tintColor: glass.accentCoral,
                      tintOpacity: 0.22,
                      onPressed: () async {
                        await ref
                            .read(bibleRepositoryProvider)
                            .clearStreamCache();
                        ref.invalidate(streamCacheStatsProvider);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.cacheClearedMessage),
                          ),
                        );
                      },
                      child: Text(l10n.clearCacheButton),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Active Language Pair + HelloAO Catalog Header
              GlassCard(
                tintColor: glass.accentSapphire,
                tintOpacity: 0.14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.globe,
                            color: glass.accentSapphire, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.translationsSection,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        GlassIconButton(
                          icon: LucideIcons.refreshCw,
                          size: 38,
                          iconSize: 16,
                          tooltip: l10n.refreshCatalog,
                          onPressed: () => ref
                              .read(availableTranslationsProvider.notifier)
                              .refresh(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ActiveRoleSummary(
                            label: l10n.bridgeTranslationLabel,
                            value: settings.bridgeTranslationId,
                            color: glass.accentAmber,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActiveRoleSummary(
                            label: l10n.targetTranslationLabel,
                            value: settings.targetTranslationId,
                            color: glass.accentEmerald,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: l10n.searchTranslationsHint,
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(LucideIcons.x, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: glass.innerSpecular.withValues(alpha: 0.12),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(GlassTokens.radiusMd),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: !_onlyOffline ? glass.accentSapphire : null,
                          tintOpacity: !_onlyOffline ? 0.28 : 0.0,
                          onPressed: () => setState(() => _onlyOffline = false),
                          child: Text('${l10n.filterAll} (${allTranslations.length})'),
                        ),
                        const SizedBox(width: 8),
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: _onlyOffline ? glass.accentEmerald : null,
                          tintOpacity: _onlyOffline ? 0.28 : 0.0,
                          onPressed: () => setState(() => _onlyOffline = true),
                          child: Text(
                              '${l10n.filterDownloaded} (${offlineById.length})'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Catalog List (Lazy SliverList)
        if (catalogAsync.isLoading && allTranslations.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: glass.accentSapphire),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 112),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final t = filtered[index];
                final offlineInfo = offlineById[t.id];
                final errorMsg = downloadController.errorFor(t.id);
                final isBridge = settings.bridgeTranslationId == t.id;
                final isTarget = settings.targetTranslationId == t.id;

                return RepaintBoundary(
                  child: _TranslationCard(
                    key: ValueKey(t.id),
                    translation: t,
                    isBridge: isBridge,
                    isTarget: isTarget,
                    offlineInfo: offlineInfo,
                    errorMessage: errorMsg,
                    formatBytes: _formatBytes,
                    onSetBridge: () =>
                        settingsNotifier.setBridgeTranslation(t.id),
                    onSetTarget: () =>
                        settingsNotifier.setTargetTranslation(t.id),
                    onDownload: () => downloadController.startDownload(t),
                    onCancelDownload: () =>
                        downloadController.cancelDownload(t.id),
                    onDeleteOffline: () => ref
                        .read(offlineTranslationsProvider.notifier)
                        .delete(t.id),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: glass.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveRoleSummary extends StatelessWidget {
  const _ActiveRoleSummary({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: glass.textSecondary),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: glass.textPrimary,
                ),
          ),
        ],
      ),
    );
  }
}

class _TranslationCard extends ConsumerWidget {
  const _TranslationCard({
    super.key,
    required this.translation,
    required this.isBridge,
    required this.isTarget,
    required this.offlineInfo,
    required this.errorMessage,
    required this.formatBytes,
    required this.onSetBridge,
    required this.onSetTarget,
    required this.onDownload,
    required this.onCancelDownload,
    required this.onDeleteOffline,
  });

  final BibleTranslation translation;
  final bool isBridge;
  final bool isTarget;
  final DownloadedTranslationInfo? offlineInfo;
  final String? errorMessage;
  final String Function(int) formatBytes;
  final VoidCallback onSetBridge;
  final VoidCallback onSetTarget;
  final VoidCallback onDownload;
  final VoidCallback onCancelDownload;
  final VoidCallback onDeleteOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final downloadProgress = ref.watch(
      offlineDownloadControllerProvider.select((m) => m[translation.id]),
    );

    final highlightTint = isTarget
        ? glass.accentEmerald
        : (isBridge ? glass.accentAmber : null);

    return GlassCard(
      useBackdropFilter: false,
      padding: const EdgeInsets.all(14),
      tintColor: highlightTint,
      tintOpacity: highlightTint != null ? 0.14 : 0.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      translation.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                    ),
                    if (translation.englishName != translation.name &&
                        translation.englishName.isNotEmpty)
                      Text(
                        translation.englishName,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: glass.textSecondary),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '${translation.languageName} (${translation.displayLanguage}) · '
                      '${translation.shortName} · '
                      '${l10n.booksAndVersesCount(translation.numberOfBooks, translation.totalNumberOfVerses)}',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: glass.textTertiary),
                    ),
                  ],
                ),
              ),
              if (isBridge)
                _RoleBadge(label: l10n.activeBridgeTag, color: glass.accentAmber),
              if (isTarget)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _RoleBadge(
                    label: l10n.activeTargetTag,
                    color: glass.accentEmerald,
                  ),
                ),
            ],
          ),
          if (translation.licenseNotice != null &&
              translation.licenseNotice!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              translation.licenseNotice!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ],
          const SizedBox(height: 10),

          // Storage & Download Progress Row
          if (downloadProgress != null) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(GlassTokens.radiusPill),
                        child: LinearProgressIndicator(
                          value: downloadProgress.progress >= 0
                              ? downloadProgress.progress
                              : null,
                          minHeight: 8,
                          backgroundColor:
                              glass.innerSpecular.withValues(alpha: 0.14),
                          color: glass.accentSapphire,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        downloadProgress.progress >= 0
                            ? '${(downloadProgress.progress * 100).round()}% (${formatBytes(downloadProgress.receivedBytes)})'
                            : formatBytes(downloadProgress.receivedBytes),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: glass.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                GlassButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  tintColor: glass.accentCoral,
                  tintOpacity: 0.24,
                  onPressed: onCancelDownload,
                  child: Text(l10n.cancelDownload),
                ),
              ],
            ),
          ] else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GlassButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  tintColor: isBridge ? glass.accentAmber : null,
                  tintOpacity: isBridge ? 0.28 : 0.0,
                  onPressed: isBridge ? null : onSetBridge,
                  child: Text(l10n.setAsBridge),
                ),
                GlassButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  tintColor: isTarget ? glass.accentEmerald : null,
                  tintOpacity: isTarget ? 0.28 : 0.0,
                  onPressed: isTarget ? null : onSetTarget,
                  child: Text(l10n.setAsTarget),
                ),
                if (offlineInfo != null) ...[
                  _RoleBadge(
                    label:
                        '${l10n.downloadedOfflineMode} (${formatBytes(offlineInfo!.sizeBytes)})',
                    color: glass.accentEmerald,
                  ),
                  GlassIconButton(
                    icon: LucideIcons.trash2,
                    size: 36,
                    iconSize: 16,
                    tooltip: l10n.deleteOffline,
                    tintColor: glass.accentCoral,
                    onPressed: onDeleteOffline,
                  ),
                ] else ...[
                  _RoleBadge(
                    label: l10n.onlineStreamingMode,
                    color: glass.accentSapphire,
                  ),
                  GlassButton(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    tintColor: glass.accentSapphire,
                    tintOpacity: 0.2,
                    onPressed: onDownload,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.download, size: 14),
                        const SizedBox(width: 6),
                        Text(l10n.downloadOffline),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: glass.accentCoral),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: glass.textPrimary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
