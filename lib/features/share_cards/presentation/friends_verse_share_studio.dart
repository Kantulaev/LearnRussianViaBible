import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/language/russian_stress_service.dart';
import '../../../core/storage/preferences_service.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_avatar_rig.dart';
import '../../avatar/providers/avatar_provider.dart';
import '../../bible_api/data/bolls_api_client.dart';
import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/share_card_exporter.dart';

/// Wallpaper and mood presets for [FriendsVerseShareStudio].
enum VersePhotoWallpaper {
  sapphireNight(
    label: 'Сапфир',
    colors: [Color(0xFF0A1429), Color(0xFF142D57), Color(0xFF1F4B7E)],
    textColor: Color(0xFFF8FAFC),
    accent: Color(0xFFF5C451),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.rings,
  ),
  oliveDawn(
    label: 'Рассвет',
    colors: [Color(0xFF281529), Color(0xFF6B2D3E), Color(0xFFC97343)],
    textColor: Color(0xFFFFF8F1),
    accent: Color(0xFFFFD48B),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.sunbeams,
  ),
  galileeEmerald(
    label: 'Галилея',
    colors: [Color(0xFF072220), Color(0xFF0F443D), Color(0xFF1B6B5A)],
    textColor: Color(0xFFF2FDF8),
    accent: Color(0xFF6EE7B7),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.botanical,
  ),
  parchmentGold(
    label: 'Пергамент',
    colors: [Color(0xFFFDF8EC), Color(0xFFF4E8CD), Color(0xFFEAD9B3)],
    textColor: Color(0xFF261C12),
    accent: Color(0xFFAD7B24),
    isLightPaper: true,
    patternKind: VersePhotoPatternKind.filigree,
  ),
  amethystStars(
    label: 'Вифлеем',
    colors: [Color(0xFF140E2A), Color(0xFF2B1D56), Color(0xFF473080)],
    textColor: Color(0xFFF6F3FF),
    accent: Color(0xFFE9D5FF),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.stars,
  ),
  seaOfPeace(
    label: 'Тихие воды',
    colors: [Color(0xFF091E32), Color(0xFF0E3E63), Color(0xFF186A96)],
    textColor: Color(0xFFF0F9FF),
    accent: Color(0xFF7DD3FC),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.waves,
  ),
  cedarWarm(
    label: 'Кедр',
    colors: [Color(0xFF1F140E), Color(0xFF3E2618), Color(0xFF5D3A24)],
    textColor: Color(0xFFFEF7EE),
    accent: Color(0xFFFBBF24),
    isLightPaper: false,
    patternKind: VersePhotoPatternKind.filigree,
  ),
  lilyLinen(
    label: 'Лилия',
    colors: [Color(0xFFF7FAF7), Color(0xFFE9F2EC), Color(0xFFDCEBE2)],
    textColor: Color(0xFF142A21),
    accent: Color(0xFF2B7A58),
    isLightPaper: true,
    patternKind: VersePhotoPatternKind.botanical,
  );

  const VersePhotoWallpaper({
    required this.label,
    required this.colors,
    required this.textColor,
    required this.accent,
    required this.isLightPaper,
    required this.patternKind,
  });

  final String label;
  final List<Color> colors;
  final Color textColor;
  final Color accent;
  final bool isLightPaper;
  final VersePhotoPatternKind patternKind;
}

/// Decorative pattern variants rendered behind a verse photo card.
enum VersePhotoPatternKind { rings, sunbeams, botanical, filigree, stars, waves }

/// Export canvas aspect ratio options.
enum VersePhotoFormat {
  square('1:1', 1.0, 296),
  portrait('4:5', 4 / 5, 276),
  story('9:16', 9 / 16, 226),
  wide('16:9', 16 / 9, 344);

  const VersePhotoFormat(this.label, this.aspectRatio, this.previewMaxWidth);
  final String label;
  final double aspectRatio;
  final double previewMaxWidth;
}

enum _StudioControlTab { text, style, format }

const List<ParallelVersePair> _fallbackVerses = [
  ParallelVersePair(
    verseId: 'JHN_01_05',
    bookId: 'JHN',
    chapterNumber: 1,
    verseNumber: 5,
    bridgeText: 'The light shines in the darkness, and the darkness has not overcome it.',
    targetText: 'И свет во тьме светит, и тьма не объяла его.',
  ),
  ParallelVersePair(
    verseId: 'PSA_23_01',
    bookId: 'PSA',
    chapterNumber: 23,
    verseNumber: 1,
    bridgeText: 'The LORD is my shepherd; I shall not want.',
    targetText: 'Господь — Пастырь мой; я ни в чём не буду нуждаться.',
  ),
  ParallelVersePair(
    verseId: 'PHP_04_13',
    bookId: 'PHP',
    chapterNumber: 4,
    verseNumber: 13,
    bridgeText: 'I can do all things through him who strengthens me.',
    targetText: 'Всё могу в укрепляющем меня Иисусе Христе.',
  ),
  ParallelVersePair(
    verseId: '1CO_16_14',
    bookId: '1CO',
    chapterNumber: 16,
    verseNumber: 14,
    bridgeText: 'Let all that you do be done in love.',
    targetText: 'Всё у вас да будет с любовью.',
  ),
  ParallelVersePair(
    verseId: 'LAM_03_23',
    bookId: 'LAM',
    chapterNumber: 3,
    verseNumber: 23,
    bridgeText: 'They are new every morning; great is your faithfulness.',
    targetText: 'Обновляется каждое утро; велика верность Твоя.',
  ),
  ParallelVersePair(
    verseId: 'ISA_40_29',
    bookId: 'ISA',
    chapterNumber: 40,
    verseNumber: 29,
    bridgeText: 'He gives power to the faint, and to him who has no might he increases strength.',
    targetText: 'Он даёт утомлённому силу, и изнемогшему дарует крепость.',
  ),
];

/// Customizable 66-book Bible verse photo-card studio placed inside [FriendsScreen].
class FriendsVerseShareStudio extends ConsumerStatefulWidget {
  const FriendsVerseShareStudio({
    super.key,
    this.autoRollOnMount = true,
  });

  final bool autoRollOnMount;

  @override
  ConsumerState<FriendsVerseShareStudio> createState() =>
      _FriendsVerseShareStudioState();
}

class _FriendsVerseShareStudioState
    extends ConsumerState<FriendsVerseShareStudio> {
  final GlobalKey _boundaryKey = GlobalKey();
  final math.Random _rng = math.Random();

  ParallelVersePair _current = _fallbackVerses.first;
  int _fallbackIndex = 0;
  bool _loadingVerse = false;
  bool _busyExport = false;

  _StudioControlTab _tab = _StudioControlTab.text;
  VersePhotoWallpaper _wallpaper = VersePhotoWallpaper.sapphireNight;
  VersePhotoFormat _format = VersePhotoFormat.square;

  bool _showTranslation = true;
  bool _showStress = true;
  bool _showCommas = true;
  bool _showQuotes = false;
  bool _centerAlign = true;
  bool _showPattern = true;
  bool _showAvatarAndStats = true;
  bool _showWatermark = true;
  String _fontFamily = 'Lora';
  double _baseFontSize = 19.0;

  @override
  void initState() {
    super.initState();
    if (widget.autoRollOnMount) {
      Future.microtask(_rollRandomVerse);
    }
  }

  Future<void> _rollRandomVerse() async {
    if (!mounted) return;
    setState(() => _loadingVerse = true);

    ParallelVersePair? picked;
    try {
      final settings = ref.read(appSettingsProvider);
      final repo = ref.read(bibleRepositoryProvider);
      picked = await repo.getRandomParallelVerse(
        bridgeTranslationId: settings.bridgeTranslationId,
        targetTranslationId: settings.targetTranslationId,
      );
    } catch (_) {
      // Fallback safely when offline or uninitialized in lightweight tests.
    }

    if (!mounted) return;
    setState(() {
      if (picked != null && picked.targetText.trim().isNotEmpty) {
        _current = picked;
      } else {
        _fallbackIndex = (_fallbackIndex + 1 + _rng.nextInt(3)) %
            _fallbackVerses.length;
        _current = _fallbackVerses[_fallbackIndex];
      }
      _loadingVerse = false;
    });
  }

  String _formatReference(ParallelVersePair pair) {
    final ruBook = BollsApiClient.canonicalBooks
        .where((b) => b.id == pair.bookId)
        .map((b) => b.ru)
        .firstOrNull;
    final label = ruBook ?? pair.bookId;
    return '$label ${pair.chapterNumber}:${pair.verseNumber}';
  }

  static String _applyCommaOption(String text, {required bool keepCommas}) {
    if (keepCommas) return text;
    return text
        .replaceAll(RegExp(r'\s*[,，]\s*'), ' ')
        .replaceAll(RegExp(r' {2,}'), ' ')
        .trim();
  }

  String _prepareRussianText(RussianStressService stressService) {
    var text = _current.targetText.trim();
    text = _applyCommaOption(text, keepCommas: _showCommas);
    text = _showStress
        ? stressService.addStressToText(text)
        : RussianStressService.stripStress(text);
    if (_showQuotes) {
      text = '«$text»';
    }
    return text;
  }

  String? _prepareBridgeText() {
    if (!_showTranslation) return null;
    final raw = _current.bridgeText.trim();
    if (raw.isEmpty) return null;
    return _applyCommaOption(raw, keepCommas: _showCommas);
  }

  Future<void> _export({required bool share}) async {
    if (_busyExport) return;
    setState(() => _busyExport = true);
    try {
      final bytes = await ShareCardExporter.capturePng(
        _boundaryKey,
        pixelRatio: 3.0,
      );
      if (bytes == null) {
        throw StateError('Не удалось создать изображение карточки');
      }
      final refLabel = _formatReference(_current);
      final safeName =
          'verse_${_current.bookId.toLowerCase()}_${_current.chapterNumber}_${_current.verseNumber}.png';
      if (share) {
        await ShareCardExporter.sharePng(
          bytes: bytes,
          fileName: safeName,
          shareText:
              '$refLabel\n${RussianStressService.stripStress(_current.targetText)}\n\nLearnRussianViaBible',
        );
      } else {
        final msg = await ShareCardExporter.savePng(
          bytes: bytes,
          fileName: safeName,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Открытка сохранена: $msg')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyExport = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final stressService = ref.watch(russianStressServiceProvider);
    final settings = ref.watch(appSettingsProvider);
    final translations = ref.watch(availableTranslationsProvider).asData?.value;
    final avatarConfig = ref.watch(avatarConfigProvider);
    final progression = ref.watch(progressionProvider);
    final audio = ref.read(audioServiceProvider);

    final bridgeLang = translations
            ?.where((t) => t.id == settings.bridgeTranslationId)
            .map((t) => t.language)
            .firstOrNull ??
        'eng';
    final bridgeFontFamily = ReaderFontRegistry.resolveFontFamily(
      savedFamily: settings.bridgeFontFamily,
      languageCode: bridgeLang,
      translationId: settings.bridgeTranslationId,
    );

    final reference = _formatReference(_current);
    final displayRu = _prepareRussianText(stressService);
    final displayBridge = _prepareBridgeText();

    return GlassCard(
      padding: const EdgeInsets.all(16),
      tintColor: glass.accentGold,
      tintOpacity: glass.isDark ? 0.08 : 0.06,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [glass.accentGold, glass.accentSapphire],
                  ),
                ),
                child: const Icon(
                  LucideIcons.imagePlus,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Открытка со стихом',
                      style: AppTypography.uiHeading(
                        fontSize: 16,
                        color: glass.textPrimary,
                      ),
                    ),
                    Text(
                      '66 книг Библии • $reference',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: glass.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: LucideIcons.volume2,
                size: 36,
                iconSize: 17,
                tintColor: glass.accentSapphire,
                onPressed: () => audio.speakAutoSpeed(
                  RussianStressService.stripStress(_current.targetText),
                  languageCode: 'rus',
                ),
              ),
              const SizedBox(width: 6),
              GlassButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                tintColor: glass.accentGold,
                tintOpacity: 0.24,
                onPressed: _loadingVerse ? null : _rollRandomVerse,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_loadingVerse)
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: glass.textPrimary,
                        ),
                      )
                    else
                      Icon(
                        LucideIcons.shuffle,
                        size: 14,
                        color: glass.textPrimary,
                      ),
                    const SizedBox(width: 5),
                    Text(
                      'Новый',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: glass.textPrimary,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Live RepaintBoundary Preview Card
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _format.previewMaxWidth),
              child: AspectRatio(
                aspectRatio: _format.aspectRatio,
                child: RepaintBoundary(
                  key: _boundaryKey,
                  child: _VersePhotoArtwork(
                    reference: reference,
                    russianText: displayRu,
                    bridgeText: displayBridge,
                    wallpaper: _wallpaper,
                    russianFontFamily: _fontFamily,
                    bridgeFontFamily: bridgeFontFamily,
                    baseFontSize: _baseFontSize,
                    centerAlign: _centerAlign,
                    showPattern: _showPattern,
                    showAvatarAndStats: _showAvatarAndStats,
                    showWatermark: _showWatermark,
                    streak: progression.currentStreak,
                    level: progression.level,
                    avatarConfig: avatarConfig,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Compact Customization Tabs
          Row(
            children: [
              _StudioTabPill(
                icon: LucideIcons.slidersHorizontal,
                label: 'Текст',
                selected: _tab == _StudioControlTab.text,
                onTap: () => setState(() => _tab = _StudioControlTab.text),
              ),
              const SizedBox(width: 6),
              _StudioTabPill(
                icon: LucideIcons.palette,
                label: 'Обои',
                selected: _tab == _StudioControlTab.style,
                onTap: () => setState(() => _tab = _StudioControlTab.style),
              ),
              const SizedBox(width: 6),
              _StudioTabPill(
                icon: LucideIcons.type,
                label: 'Шрифт',
                selected: _tab == _StudioControlTab.format,
                onTap: () => setState(() => _tab = _StudioControlTab.format),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_tab == _StudioControlTab.text) ...[
            // Language mode row
            Row(
              children: [
                Expanded(
                  child: _StudioToggleChip(
                    label: 'Только русский',
                    selected: !_showTranslation,
                    onTap: () => setState(() => _showTranslation = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StudioToggleChip(
                    label: 'Русский + перевод',
                    selected: _showTranslation,
                    onTap: () => setState(() => _showTranslation = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StudioToggleChip(
                  label: 'Ударения (А\u0301)',
                  selected: _showStress,
                  onTap: () => setState(() => _showStress = !_showStress),
                ),
                _StudioToggleChip(
                  label: _showCommas ? 'Запятые: Вкл' : 'Без запятых',
                  selected: _showCommas,
                  onTap: () => setState(() => _showCommas = !_showCommas),
                ),
                _StudioToggleChip(
                  label: _centerAlign ? 'По центру' : 'По левому краю',
                  selected: _centerAlign,
                  onTap: () => setState(() => _centerAlign = !_centerAlign),
                ),
                _StudioToggleChip(
                  label: 'Кавычки «»',
                  selected: _showQuotes,
                  onTap: () => setState(() => _showQuotes = !_showQuotes),
                ),
              ],
            ),
          ] else if (_tab == _StudioControlTab.style) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final w in VersePhotoWallpaper.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _wallpaper = w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: _wallpaper == w
                                ? w.accent.withValues(alpha: 0.22)
                                : glass.surfaceFillTop,
                            border: Border.all(
                              color: _wallpaper == w ? w.accent : glass.borderMid,
                              width: _wallpaper == w ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: w.colors),
                                  border: Border.all(color: w.accent, width: 1),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                w.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: glass.textPrimary,
                                      fontWeight: _wallpaper == w
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StudioToggleChip(
                  label: 'Декор. узор',
                  selected: _showPattern,
                  onTap: () => setState(() => _showPattern = !_showPattern),
                ),
                _StudioToggleChip(
                  label: 'Аватар и серия',
                  selected: _showAvatarAndStats,
                  onTap: () => setState(
                      () => _showAvatarAndStats = !_showAvatarAndStats),
                ),
                _StudioToggleChip(
                  label: 'Подпись приложения',
                  selected: _showWatermark,
                  onTap: () => setState(() => _showWatermark = !_showWatermark),
                ),
              ],
            ),
          ] else ...[
            // Aspect formats
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in VersePhotoFormat.values)
                  _StudioToggleChip(
                    label: f.label,
                    selected: _format == f,
                    onTap: () => setState(() => _format = f),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Fonts
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in ReaderFontRegistry.cyrillicAndLatin)
                  GlassButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    tintColor:
                        _fontFamily == opt.id ? glass.accentSapphire : null,
                    tintOpacity: _fontFamily == opt.id ? 0.28 : 0.0,
                    onPressed: () => setState(() => _fontFamily = opt.id),
                    child: Text(
                      opt.label,
                      style: AppTypography.readerFontStyle(
                        opt.id,
                        fontSize: 13,
                        fontWeight: _fontFamily == opt.id
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: glass.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  'Размер: ${_baseFontSize.round()} pt',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: glass.textSecondary,
                      ),
                ),
                Expanded(
                  child: Slider(
                    value: _baseFontSize,
                    min: 14,
                    max: 27,
                    divisions: 13,
                    activeColor: glass.accentSapphire,
                    onChanged: (v) => setState(() => _baseFontSize = v),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),

          // Share & Download Buttons
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  tintColor: glass.accentSapphire,
                  tintOpacity: 0.28,
                  onPressed: _busyExport ? null : () => _export(share: true),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.share2,
                        size: 16,
                        color: glass.textPrimary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Поделиться',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: glass.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassButton(
                  tintColor: glass.accentEmerald,
                  tintOpacity: 0.26,
                  onPressed: _busyExport ? null : () => _export(share: false),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.download,
                        size: 16,
                        color: glass.textPrimary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Скачать PNG',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: glass.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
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

class _VersePhotoArtwork extends StatelessWidget {
  const _VersePhotoArtwork({
    required this.reference,
    required this.russianText,
    required this.bridgeText,
    required this.wallpaper,
    required this.russianFontFamily,
    required this.bridgeFontFamily,
    required this.baseFontSize,
    required this.centerAlign,
    required this.showPattern,
    required this.showAvatarAndStats,
    required this.showWatermark,
    required this.streak,
    required this.level,
    required this.avatarConfig,
  });

  final String reference;
  final String russianText;
  final String? bridgeText;
  final VersePhotoWallpaper wallpaper;
  final String russianFontFamily;
  final String bridgeFontFamily;
  final double baseFontSize;
  final bool centerAlign;
  final bool showPattern;
  final bool showAvatarAndStats;
  final bool showWatermark;
  final int streak;
  final int level;
  final UserAvatarConfig avatarConfig;

  @override
  Widget build(BuildContext context) {
    final textAlign = centerAlign ? TextAlign.center : TextAlign.left;
    final align = centerAlign ? Alignment.center : Alignment.centerLeft;
    final crossAlign =
        centerAlign ? CrossAxisAlignment.center : CrossAxisAlignment.start;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: wallpaper.colors,
          ),
          border: Border.all(
            color: wallpaper.accent.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showPattern)
              CustomPaint(
                painter: _VerseCardBackdropPainter(wallpaper: wallpaper),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    crossAxisAlignment: crossAlign,
                    children: [
                      // Reference + Streak badge row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: wallpaper.accent.withValues(
                                  alpha: wallpaper.isLightPaper ? 0.16 : 0.18,
                                ),
                                border: Border.all(
                                  color: wallpaper.accent.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                reference,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: wallpaper.isLightPaper
                                      ? wallpaper.textColor
                                      : wallpaper.accent,
                                  letterSpacing: 0.35,
                                ),
                              ),
                            ),
                          ),
                          if (showAvatarAndStats) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: (wallpaper.isLightPaper
                                        ? Colors.black
                                        : Colors.white)
                                    .withValues(alpha: 0.08),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.flame,
                                    size: 12,
                                    color: wallpaper.accent,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '$streak • Lv $level',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: wallpaper.textColor
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Scaled Verse Body — guarantees zero overflow on every format
                      Expanded(
                        child: Align(
                          alignment: align,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: align,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: constraints.maxWidth,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: crossAlign,
                                children: [
                                  Text(
                                    russianText,
                                    textAlign: textAlign,
                                    style: AppTypography.readerFontStyle(
                                      russianFontFamily,
                                      fontSize: baseFontSize,
                                      fontWeight: FontWeight.w600,
                                      height: 1.42,
                                      color: wallpaper.textColor,
                                    ),
                                  ),
                                  if (bridgeText != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      width: 44,
                                      height: 1.5,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(2),
                                        color: wallpaper.accent
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      bridgeText!,
                                      textAlign: textAlign,
                                      style: AppTypography.readerFontStyle(
                                        bridgeFontFamily,
                                        fontSize: (baseFontSize * 0.72)
                                            .clamp(11.5, 19.0),
                                        fontWeight: FontWeight.w400,
                                        height: 1.42,
                                        color: wallpaper.textColor
                                            .withValues(alpha: 0.84),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Footer Watermark + Avatar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (showWatermark)
                            Flexible(
                              child: Text(
                                'LearnRussianViaBible',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: wallpaper.textColor
                                      .withValues(alpha: 0.58),
                                ),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          if (showAvatarAndStats) ...[
                            const SizedBox(width: 8),
                            BiblicalAvatarRig(
                              config: avatarConfig,
                              size: 32,
                              showFrame: true,
                              syncWithTts: false,
                            ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseCardBackdropPainter extends CustomPainter {
  const _VerseCardBackdropPainter({required this.wallpaper});

  final VersePhotoWallpaper wallpaper;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = wallpaper.accent.withValues(
        alpha: wallpaper.isLightPaper ? 0.16 : 0.12,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final fillPaint = Paint()
      ..color = wallpaper.accent.withValues(
        alpha: wallpaper.isLightPaper ? 0.09 : 0.08,
      );

    switch (wallpaper.patternKind) {
      case VersePhotoPatternKind.rings:
        canvas.drawCircle(
          Offset(size.width * 0.88, size.height * 0.14),
          size.width * 0.34,
          strokePaint,
        );
        canvas.drawCircle(
          Offset(size.width * 0.88, size.height * 0.14),
          size.width * 0.22,
          strokePaint,
        );
        canvas.drawCircle(
          Offset(size.width * 0.12, size.height * 0.86),
          size.width * 0.25,
          fillPaint,
        );
      case VersePhotoPatternKind.sunbeams:
        final origin = Offset(size.width * 0.82, size.height * 0.08);
        for (var i = 0; i < 6; i++) {
          final angle = 2.0 + i * 0.24;
          canvas.drawLine(
            origin,
            Offset(
              origin.dx + math.cos(angle) * size.width * 0.9,
              origin.dy + math.sin(angle) * size.height * 0.9,
            ),
            strokePaint,
          );
        }
      case VersePhotoPatternKind.botanical:
        final path = Path()
          ..moveTo(0, size.height * 0.78)
          ..quadraticBezierTo(
            size.width * 0.32,
            size.height * 0.56,
            size.width * 0.55,
            size.height,
          )
          ..moveTo(size.width, size.height * 0.22)
          ..quadraticBezierTo(
            size.width * 0.68,
            size.height * 0.42,
            size.width * 0.45,
            0,
          );
        canvas.drawPath(path, strokePaint);
      case VersePhotoPatternKind.filigree:
        final rect = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(18)),
          strokePaint,
        );
      case VersePhotoPatternKind.stars:
        const points = [
          Offset(0.16, 0.22),
          Offset(0.84, 0.18),
          Offset(0.76, 0.48),
          Offset(0.22, 0.74),
          Offset(0.86, 0.80),
        ];
        for (final p in points) {
          final c = Offset(size.width * p.dx, size.height * p.dy);
          canvas.drawCircle(c, 2.2, fillPaint);
          canvas.drawLine(
            Offset(c.dx - 6, c.dy),
            Offset(c.dx + 6, c.dy),
            strokePaint,
          );
          canvas.drawLine(
            Offset(c.dx, c.dy - 6),
            Offset(c.dx, c.dy + 6),
            strokePaint,
          );
        }
      case VersePhotoPatternKind.waves:
        for (var i = 0; i < 3; i++) {
          final y = size.height * (0.68 + i * 0.09);
          final p = Path()
            ..moveTo(0, y)
            ..cubicTo(
              size.width * 0.33,
              y - 16,
              size.width * 0.66,
              y + 16,
              size.width,
              y - 4,
            );
          canvas.drawPath(p, strokePaint);
        }
    }
  }

  @override
  bool shouldRepaint(_VerseCardBackdropPainter oldDelegate) =>
      oldDelegate.wallpaper != wallpaper;
}

class _StudioTabPill extends StatelessWidget {
  const _StudioTabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? glass.accentSapphire.withValues(alpha: 0.24)
                : glass.surfaceFillTop,
            border: Border.all(
              color: selected ? glass.accentSapphire : glass.borderMid,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? glass.accentSapphire : glass.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color:
                          selected ? glass.textPrimary : glass.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioToggleChip extends StatelessWidget {
  const _StudioToggleChip({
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      tintColor: selected ? glass.accentViolet : null,
      tintOpacity: selected ? 0.24 : 0.0,
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            Icon(LucideIcons.check, size: 12, color: glass.accentViolet),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: glass.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
