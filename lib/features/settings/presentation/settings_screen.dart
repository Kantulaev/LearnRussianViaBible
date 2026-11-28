import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/audio/ui_sound_service.dart';
import '../../../core/audio/wav_synth_generator.dart';
import '../../../core/audio/web_audio_unlocker_stub.dart'
    if (dart.library.js_interop) '../../../core/audio/web_audio_unlocker_web.dart';
import '../../../core/config/app_brand.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/app_logo.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/data/starter_seed.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../daily_widget/presentation/daily_widget_preview_card.dart';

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
      // Russian (BTI) is always the fixed target language and has its own
      // dedicated offline card above, so keep the language picker focused
      // on choosing the user's bridge language.
      if (t.id == 'BTI' || t.id == 'BTK') return false;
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
              const _SoundEffectsSettingsCard(),
              const SizedBox(height: 14),
              const _AudioDiagnosticCard(),
              const SizedBox(height: 14),
              const _AboutBrandCard(),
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
              const DailyWidgetPreviewCard(),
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
                    _ActiveLanguagePairPanel(
                      allTranslations: allTranslations,
                      bridgeId: settings.bridgeTranslationId,
                      targetId: settings.targetTranslationId,
                      offlineById: offlineById,
                      formatBytes: _formatBytes,
                      onDownload: downloadController.startDownload,
                      onCancelDownload: downloadController.cancelDownload,
                      onDeleteOffline: (id) => ref
                          .read(offlineTranslationsProvider.notifier)
                          .delete(id),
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
                          child: Text(
                            '${l10n.filterAll} (${allTranslations.where((t) => t.id != 'BTI' && t.id != 'BTK').length})',
                          ),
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
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              mobileNavScrollBottomPadding(context),
            ),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final t = filtered[index];
                final offlineInfo = offlineById[t.id];
                final errorMsg = downloadController.errorFor(t.id);
                final isBridge = settings.bridgeTranslationId == t.id;

                return RepaintBoundary(
                  child: _CompactLanguageTile(
                    key: ValueKey(t.id),
                    translation: t,
                    isSelected: isBridge,
                    offlineInfo: offlineInfo,
                    errorMessage: errorMsg,
                    formatBytes: _formatBytes,
                    onSelect: () =>
                        settingsNotifier.setBridgeTranslation(t.id),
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

class _SoundEffectsSettingsCard extends ConsumerWidget {
  const _SoundEffectsSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final sfx = ref.watch(uiSoundSettingsProvider);
    final sfxNotifier = ref.read(uiSoundSettingsProvider.notifier);

    return GlassCard(
      tintColor: glass.accentEmerald,
      tintOpacity: 0.10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.music, size: 18, color: glass.accentEmerald),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sound Effects',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              GlassButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                tintColor: glass.accentEmerald,
                tintOpacity: 0.24,
                onPressed: () => ref
                    .read(uiSoundServiceProvider)
                    .play(UiSoundEffect.correct),
                child: Text(
                  'Test Chime',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SettingsSwitchRow(
            label: 'Tactile micro-sounds & answer chimes',
            value: sfx.soundEffectsEnabled,
            onChanged: sfxNotifier.setEnabled,
          ),
          if (sfx.soundEffectsEnabled) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Volume',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: glass.textSecondary),
                ),
                Expanded(
                  child: Slider(
                    value: sfx.soundEffectsVolume,
                    onChanged: sfxNotifier.setVolume,
                    activeColor: glass.accentEmerald,
                  ),
                ),
                Text(
                  '${(sfx.soundEffectsVolume * 100).round()}%',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AudioDiagnosticCard extends ConsumerStatefulWidget {
  const _AudioDiagnosticCard();

  @override
  ConsumerState<_AudioDiagnosticCard> createState() =>
      _AudioDiagnosticCardState();
}

class _AudioDiagnosticCardState extends ConsumerState<_AudioDiagnosticCard> {
  String? _statusHint;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassCard(
      tintColor: glass.accentEmerald,
      tintOpacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.volume2, size: 18, color: glass.accentEmerald),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Voice & Safari Audio Check',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              TactileGlassButton(
                color: glass.accentEmerald,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onPressed: () {
                  ref.read(audioServiceProvider).speak(
                        'Мир вам! В начале сотворил Бог небо и землю.',
                        languageCode: 'rus',
                      );
                  setState(() {
                    _statusHint = hasWebRussianVoice
                        ? 'Playing Russian sample. If muted on iPhone, raise media volume & check Silent Mode.'
                        : 'No Russian voice detected in browser — iOS Settings -> Accessibility -> Spoken Content -> Voices -> Russian.';
                  });
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.play, size: 14, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Test Russian Voice',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_statusHint != null) ...[
            const SizedBox(height: 10),
            Text(
              _statusHint!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: glass.textSecondary,
                    height: 1.4,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AboutBrandCard extends StatelessWidget {
  const _AboutBrandCard();

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassCard(
      tintColor: glass.accentAmber,
      tintOpacity: 0.10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogoWidget(size: 46, showShadow: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppBrand.appName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      '${AppBrand.tagline} · v${AppBrand.version}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: glass.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AppBrand.longDescription,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: glass.textSecondary,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            AppBrand.supportEmail,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: glass.accentAmber,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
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

class _ActiveLanguagePairPanel extends ConsumerWidget {
  const _ActiveLanguagePairPanel({
    required this.allTranslations,
    required this.bridgeId,
    required this.targetId,
    required this.offlineById,
    required this.formatBytes,
    required this.onDownload,
    required this.onCancelDownload,
    required this.onDeleteOffline,
  });

  final List<BibleTranslation> allTranslations;
  final String bridgeId;
  final String targetId;
  final Map<String, DownloadedTranslationInfo> offlineById;
  final String Function(int) formatBytes;
  final ValueChanged<BibleTranslation> onDownload;
  final ValueChanged<String> onCancelDownload;
  final ValueChanged<String> onDeleteOffline;

  BibleTranslation? _findById(String id) {
    for (final t in allTranslations) {
      if (t.id == id) return t;
    }
    for (final t in StarterSeed.defaultTranslations) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    final bridge = _findById(bridgeId);
    final target = _findById(targetId) ?? StarterSeed.defaultTranslations.last;
    final targetOffline = offlineById[target.id];
    final targetProgress = ref.watch(
      offlineDownloadControllerProvider.select((m) => m[target.id]),
    );

    return Column(
      children: [
        // Bridge (user's language) + Target (always Russian BTI)
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                  color: glass.accentAmber.withValues(alpha: 0.14),
                  border: Border.all(
                    color: glass.accentAmber.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.bridgeTranslationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: glass.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bridge != null
                          ? '${bridge.displayLanguage} (${bridge.shortName})'
                          : bridgeId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                  color: glass.accentEmerald.withValues(alpha: 0.14),
                  border: Border.all(
                    color: glass.accentEmerald.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.targetTranslationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: glass.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            target.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: glass.textPrimary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _CompactOfflineControls(
                      progress: targetProgress,
                      offlineInfo: targetOffline,
                      formatBytes: formatBytes,
                      onDownload: () => onDownload(target),
                      onCancelDownload: () => onCancelDownload(target.id),
                      onDeleteOffline: () => onDeleteOffline(target.id),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompactLanguageTile extends ConsumerWidget {
  const _CompactLanguageTile({
    super.key,
    required this.translation,
    required this.isSelected,
    required this.offlineInfo,
    required this.errorMessage,
    required this.formatBytes,
    required this.onSelect,
    required this.onDownload,
    required this.onCancelDownload,
    required this.onDeleteOffline,
  });

  final BibleTranslation translation;
  final bool isSelected;
  final DownloadedTranslationInfo? offlineInfo;
  final String? errorMessage;
  final String Function(int) formatBytes;
  final VoidCallback onSelect;
  final VoidCallback onDownload;
  final VoidCallback onCancelDownload;
  final VoidCallback onDeleteOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final downloadProgress = ref.watch(
      offlineDownloadControllerProvider.select((m) => m[translation.id]),
    );

    return GlassCard(
      useBackdropFilter: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      tintColor: isSelected ? glass.accentAmber : null,
      tintOpacity: isSelected ? 0.16 : 0.0,
      onTap: isSelected ? null : onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Selection indicator
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? glass.accentAmber
                      : glass.innerSpecular.withValues(alpha: 0.12),
                  border: Border.all(
                    color: isSelected
                        ? glass.accentAmber
                        : glass.textTertiary.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(LucideIcons.check, size: 13, color: Colors.black)
                    : null,
              ),
              const SizedBox(width: 12),
              // Language & translation short label
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      translation.languageName.isNotEmpty
                          ? translation.languageName
                          : translation.displayLanguage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${translation.shortName} · ${translation.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: glass.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _CompactOfflineControls(
                progress: downloadProgress,
                offlineInfo: offlineInfo,
                formatBytes: formatBytes,
                onDownload: onDownload,
                onCancelDownload: onCancelDownload,
                onDeleteOffline: onDeleteOffline,
              ),
            ],
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 6),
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

class _CompactOfflineControls extends StatelessWidget {
  const _CompactOfflineControls({
    required this.progress,
    required this.offlineInfo,
    required this.formatBytes,
    required this.onDownload,
    required this.onCancelDownload,
    required this.onDeleteOffline,
  });

  final TranslationDownloadProgress? progress;
  final DownloadedTranslationInfo? offlineInfo;
  final String Function(int) formatBytes;
  final VoidCallback onDownload;
  final VoidCallback onCancelDownload;
  final VoidCallback onDeleteOffline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    if (progress != null) {
      final p = progress!;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              value: p.progress >= 0 ? p.progress : null,
              strokeWidth: 2.2,
              color: glass.accentSapphire,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            p.progress >= 0
                ? '${(p.progress * 100).round()}%'
                : formatBytes(p.receivedBytes),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(width: 4),
          GlassIconButton(
            icon: LucideIcons.x,
            size: 30,
            iconSize: 14,
            tooltip: l10n.cancelDownload,
            tintColor: glass.accentCoral,
            onPressed: onCancelDownload,
          ),
        ],
      );
    }

    if (offlineInfo != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
              color: glass.accentEmerald.withValues(alpha: 0.2),
              border: Border.all(
                color: glass.accentEmerald.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              formatBytes(offlineInfo!.sizeBytes),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          const SizedBox(width: 4),
          GlassIconButton(
            icon: LucideIcons.trash2,
            size: 32,
            iconSize: 15,
            tooltip: l10n.deleteOffline,
            tintColor: glass.accentCoral,
            onPressed: onDeleteOffline,
          ),
        ],
      );
    }

    return GlassIconButton(
      icon: LucideIcons.download,
      size: 34,
      iconSize: 16,
      tooltip: l10n.downloadOffline,
      tintColor: glass.accentSapphire,
      onPressed: onDownload,
    );
  }
}
