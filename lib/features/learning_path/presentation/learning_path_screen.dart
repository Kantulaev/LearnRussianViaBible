import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/ui_sound_service.dart';
import '../../../core/audio/wav_synth_generator.dart';
import '../../../core/config/app_brand.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../lesson/data/lesson_models.dart';
import '../../memorizer/providers/memorizer_provider.dart';
import '../data/curriculum.dart';
import '../data/progression_models.dart';
import '../providers/progression_provider.dart';
import 'widgets/glass_hud_bar.dart';
import 'widgets/lesson_node_orb.dart';

/// Tight, Duolingo-style S-curve Snake Learning Path with segmented multi-round
/// mastery nodes (`3..5` rounds), inline anchored node popovers, and unit
/// treasure chests.
class LearningPathScreen extends ConsumerStatefulWidget {
  const LearningPathScreen({super.key});

  @override
  ConsumerState<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends ConsumerState<LearningPathScreen> {
  final GlobalKey _activeNodeKey = GlobalKey();
  final GlobalKey _popoverKey = GlobalKey();
  String? _selectedLessonId;
  int? _selectedLevelUnit; // 1..6 = A0..C1, null = All levels
  bool _didInitialScroll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didInitialScroll) return;
      _didInitialScroll = true;
      final ctx = _activeNodeKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.36,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  static const _levelTags = <(int unit, String shortLabel)>[
    (1, 'A0'),
    (2, 'A1'),
    (3, 'A2'),
    (4, 'B1'),
    (5, 'B2'),
    (6, 'C1'),
  ];

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final progression = ref.watch(progressionProvider);
    final progressionNotifier = ref.read(progressionProvider.notifier);
    final settings = ref.watch(appSettingsProvider);
    final translationsAsync = ref.watch(availableTranslationsProvider);
    final deck = ref.watch(memorizerDeckProvider);
    final dueCount = deck.where((c) => c.isDue).length;

    final translations = translationsAsync.asData?.value ?? const [];
    final bridgeShort = _shortNameFor(translations, settings.bridgeTranslationId);
    final targetShort = _shortNameFor(translations, settings.targetTranslationId);

    final allUnits = LearningCurriculum.units;
    final activeUnits = _selectedLevelUnit == null
        ? allUnits
        : allUnits
            .where((u) => u.unitNumber == _selectedLevelUnit)
            .toList(growable: false);
    final activeUnit = activeUnits.isNotEmpty ? activeUnits.first : null;

    // Identify the primary active node across visible units for auto-scroll.
    String? primaryActiveId;
    for (final unit in activeUnits) {
      for (final lesson in unit.lessons) {
        if (progressionNotifier.stateForLesson(lesson) ==
            LessonNodeState.active) {
          primaryActiveId = lesson.id;
          break;
        }
      }
      if (primaryActiveId != null) break;
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          sliver: SliverToBoxAdapter(
            child: RepaintBoundary(
              child: GlassHudBar(
                progression: progression,
                dailyGoal: settings.dailyXpGoal,
                bridgeShortName: bridgeShort,
                targetShortName: targetShort,
                onTapLanguagePair: () => context.go('/settings'),
                onTapShields: () => _showGraceShieldsDialog(
                  context,
                  progression: progression,
                ),
                onTapAvatar: () => context.go('/profile'),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    AppBrand.greetingForHour(DateTime.now().hour),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: glass.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                // Fast CEFR A0..C1 Level Switcher (keeps 120 FPS & puts C1 1 tap away)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(GlassTokens.radiusPill),
                        ),
                        tintColor: _selectedLevelUnit == null
                            ? glass.accentSapphire
                            : null,
                        tintOpacity: _selectedLevelUnit == null ? 0.28 : 0.0,
                        onPressed: () => setState(() {
                          _selectedLevelUnit = null;
                          _selectedLessonId = null;
                        }),
                        child: Text(
                          'Все (A0–C1)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: glass.textPrimary,
                          ),
                        ),
                      ),
                      for (final tag in _levelTags) ...[
                        const SizedBox(width: 6),
                        GlassButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusPill),
                          ),
                          tintColor: _selectedLevelUnit == tag.$1
                              ? GlassTokens.unitColorFor(tag.$1)
                              : null,
                          tintOpacity:
                              _selectedLevelUnit == tag.$1 ? 0.30 : 0.0,
                          onPressed: () => setState(() {
                            _selectedLevelUnit = tag.$1;
                            _selectedLessonId = null;
                          }),
                          child: Text(
                            tag.$2,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: glass.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        tintColor: glass.accentViolet,
                        tintOpacity: 0.16,
                        onPressed: () => context.push('/memorizer'),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.brain,
                              size: 16,
                              color: glass.accentViolet,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                dueCount > 0
                                    ? 'Memory Deck · $dueCount Due Today'
                                    : 'Memory Deck (${deck.length} verses)',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: glass.textPrimary,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (activeUnit != null) ...[
                      const SizedBox(width: 8),
                      GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        tintColor: glass.accentAmber,
                        tintOpacity: 0.18,
                        onPressed: _jumpToActiveNode,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.compass,
                              size: 15,
                              color: glass.accentAmber,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Continue',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: glass.textPrimary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: activeUnits.length,
          itemBuilder: (context, idx) {
            final unit = activeUnits[idx];
            return RepaintBoundary(
              key: ValueKey('unit_trail_${unit.unitNumber}'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: _UnitHeaderCard(unit: unit),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: _SnakeUnitTrail(
                      unit: unit,
                      progression: progression,
                      progressionNotifier: progressionNotifier,
                      selectedLessonId: _selectedLessonId,
                      primaryActiveId: primaryActiveId,
                      activeNodeKey: _activeNodeKey,
                      popoverKey: _popoverKey,
                      onToggleSelect: (lesson) => _toggleNodePopover(lesson),
                      onLockedTap: (lesson) => _showLockedHint(context, lesson),
                      onLaunchRound: (lesson, roundNumber) => _launchLessonRound(
                        context,
                        lesson: lesson,
                        roundNumber: roundNumber,
                      ),
                      onTapChest: () => _handleChestTap(context, unit),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: mobileNavScrollBottomPadding(context) + 24,
          ),
        ),
      ],
    );
  }

  void _jumpToActiveNode() {
    final ctx = _activeNodeKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.36,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleNodePopover(CurriculumLesson lesson) {
    final nextId = _selectedLessonId == lesson.id ? null : lesson.id;
    setState(() => _selectedLessonId = nextId);
    if (nextId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _popoverKey.currentContext;
        if (ctx != null && mounted) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.72,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _showLockedHint(BuildContext context, CurriculumLesson lesson) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Fill all rings of the previous node to unlock ${lesson.title}!',
          ),
        ),
      );
  }

  void _launchLessonRound(
    BuildContext context, {
    required CurriculumLesson lesson,
    required int roundNumber,
  }) {
    setState(() => _selectedLessonId = null);
    context.push(
      '/lesson',
      extra: LessonLaunchArgs(
        lessonId: lesson.id,
        title: '${lesson.title} · Round $roundNumber/${lesson.totalRounds}',
        bookId: lesson.bookId,
        chapterNumber: lesson.chapterNumber,
        startVerse: lesson.startVerse,
        endVerse: lesson.endVerse,
        unitNumber: lesson.unitNumber,
        roundNumber: roundNumber,
        totalRounds: lesson.totalRounds,
        verseRefs: lesson.verseRefs,
        baseXp: lesson.xpReward,
      ),
    );
  }

  Future<void> _handleChestTap(
    BuildContext context,
    CurriculumUnit unit,
  ) async {
    final notifier = ref.read(progressionProvider.notifier);
    if (notifier.isChestOpened(unit.unitNumber)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Unit ${unit.unitNumber} Treasure Chest (+40 XP & Relic) already claimed!',
            ),
          ),
        );
      return;
    }

    if (!notifier.isUnitMastered(unit)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Complete all 4 nodes in Unit ${unit.unitNumber} to unlock this +40 XP & Avatar Reward Chest.',
            ),
          ),
        );
      return;
    }

    try {
      ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    } catch (_) {}
    final chestResult = await notifier.openUnitChest(unit.unitNumber);
    if (!context.mounted) return;
    final rewardNote = chestResult.unlockedCosmeticLabel != null
        ? ' Unlocked ${chestResult.unlockedCosmeticLabel}!'
        : '';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF2E7D5B),
          content: Text(
            'Unit ${unit.unitNumber} Mastered! +${chestResult.xpAwarded} XP & +1 Grace Shield.$rewardNote',
          ),
        ),
      );
  }

  String _shortNameFor(List<dynamic> translations, String id) {
    for (final item in translations) {
      if (item.id == id) {
        return item.shortName as String;
      }
    }
    return id.toUpperCase();
  }

  void _showGraceShieldsDialog(
    BuildContext context, {
    required UserProgressionState progression,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: GlassContainer(
          elevated: true,
          tintColor: const Color(0xFF2F8F6B),
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.shieldCheck,
                    color: Color(0xFF2F8F6B),
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Sabbath Grace Shields · ${progression.graceShields}',
                      style: AppTypography.uiHeading(
                        fontSize: 18,
                        color: glass.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Grace Shields automatically protect your Daily Streak if life gets busy for a day — zero guilt, zero lockouts. Earn +1 Shield every 7-day streak or from Unit Treasure Chests.',
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: glass.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              GlassButton(
                expand: true,
                tintColor: const Color(0xFF2F8F6B),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go('/profile');
                },
                child: Text(
                  progression.mistakeBank.isNotEmpty
                      ? l10n.practiceMistakesButton
                      : 'View Hall of Grace & Profile',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitHeaderCard extends StatelessWidget {
  const _UnitHeaderCard({required this.unit});

  final CurriculumUnit unit;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final accent = unit.accentColor(glass);

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Color.lerp(
            glass.surfaceFillElevated,
            accent,
            glass.isDark ? 0.16 : 0.12,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          border: Border.all(
            color: accent.withValues(alpha: glass.isDark ? 0.44 : 0.34),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: glass.shadowColor,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(12)),
                color: accent,
              ),
              alignment: Alignment.center,
              child: Text(
                'U${unit.unitNumber}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    unit.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: glass.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${unit.cefrLabel} · ${unit.lessons.length} тем',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: glass.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: glass.surfaceFillTop,
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Text(
                '${unit.lessons.first.totalRounds} раунда',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnakeUnitTrail extends StatelessWidget {
  const _SnakeUnitTrail({
    required this.unit,
    required this.progression,
    required this.progressionNotifier,
    required this.selectedLessonId,
    required this.primaryActiveId,
    required this.activeNodeKey,
    required this.popoverKey,
    required this.onToggleSelect,
    required this.onLockedTap,
    required this.onLaunchRound,
    required this.onTapChest,
  });

  final CurriculumUnit unit;
  final UserProgressionState progression;
  final ProgressionNotifier progressionNotifier;
  final String? selectedLessonId;
  final String? primaryActiveId;
  final GlobalKey activeNodeKey;
  final GlobalKey popoverKey;
  final void Function(CurriculumLesson lesson) onToggleSelect;
  final void Function(CurriculumLesson lesson) onLockedTap;
  final void Function(CurriculumLesson lesson, int roundNumber) onLaunchRound;
  final VoidCallback onTapChest;

  static const double _verticalStep = 104.0;
  static const double _popoverHeight = 204.0;
  static const double _topPad = 60.0;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final accent = unit.accentColor(glass);
    final lessons = unit.lessons;
    final selectedIndex =
        lessons.indexWhere((l) => l.id == selectedLessonId);
    final hasPopover = selectedIndex >= 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(280.0, 580.0);
        final centerX = width / 2;
        final amplitude = width >= 500 ? 88.0 : 64.0;

        // 4 lesson centers + 1 chest center along the sinusoidal wave.
        final pointCount = lessons.length + 1;
        final centers = <Offset>[];
        for (var i = 0; i < pointCount; i++) {
          final offsetX = math.sin(i * 1.15) * amplitude;
          final extraY =
              (hasPopover && i > selectedIndex) ? _popoverHeight : 0.0;
          centers.add(
            Offset(
              centerX + offsetX,
              _topPad + i * _verticalStep + extraY,
            ),
          );
        }

        final completedFlags = [
          for (final l in lessons)
            ProgressionNotifier.completedRoundsFor(progression, l) >=
                l.totalRounds,
          progressionNotifier.isChestOpened(unit.unitNumber),
        ];

        final totalHeight = centers.last.dy + 72.0;
        final chestCenter = centers.last;
        final isUnitMastered = progressionNotifier.isUnitMastered(unit);
        final isChestOpened = progressionNotifier.isChestOpened(unit.unitNumber);

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Connected S-curve path (olive-gold completed, dashed sand upcoming)
                Positioned.fill(
                  child: CustomPaint(
                    painter: SnakePathPainter(
                      centers: centers,
                      completedFlags: completedFlags,
                      accentColor: accent,
                      upcomingTrackColor: glass.borderMid,
                    ),
                  ),
                ),

                // Tucked unit mascot character in the open pocket opposite the chest bend
                Positioned(
                  left: (centerX + 58).clamp(8.0, width - 92),
                  top: chestCenter.dy - 58,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.94,
                      child: BiblicalMascotWidget(
                        character: unit.mascot,
                        emotion: isUnitMastered
                            ? MascotEmotion.celebrating
                            : MascotEmotion.idle,
                        size: 76,
                        syncWithTts: false,
                      ),
                    ),
                  ),
                ),

                // 4 circular lesson nodes with compact side labels
                for (var i = 0; i < lessons.length; i++) ...[
                  Builder(
                    builder: (ctx) {
                      final lesson = lessons[i];
                      final pos = centers[i];
                      final state = progressionNotifier.stateForLesson(lesson);
                      final isSelected = selectedLessonId == lesson.id;
                      final placeLeft = pos.dx > centerX + 10;
                      const pillWidth = 114.0;
                      final rawPillLeft = placeLeft
                          ? pos.dx - 45 - 8 - pillWidth
                          : pos.dx + 45 + 8;
                      final pillLeft =
                          rawPillLeft.clamp(4.0, width - pillWidth - 4.0);

                      return Positioned(
                        left: pillLeft,
                        top: pos.dy - 17,
                        width: pillWidth,
                        child: IgnorePointer(
                          child: Align(
                            alignment: placeLeft
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: glass.surfaceFillElevated.withValues(
                                  alpha: state == LessonNodeState.locked
                                      ? 0.72
                                      : 0.96,
                                ),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(12),
                                ),
                                border: Border.all(
                                  color: isSelected ||
                                          state == LessonNodeState.active
                                      ? accent.withValues(alpha: 0.48)
                                      : glass.borderMid,
                                ),
                              ),
                              child: Text(
                                lesson.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: placeLeft
                                    ? TextAlign.right
                                    : TextAlign.left,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  color: state == LessonNodeState.locked
                                      ? glass.textSecondary
                                      : glass.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    key: lessonAnchorKey(lessons[i]),
                    left: centers[i].dx - 45,
                    top: centers[i].dy - 61,
                    child: SnakeLessonNode(
                      lesson: lessons[i],
                      state: progressionNotifier.stateForLesson(lessons[i]),
                      completedRounds: ProgressionNotifier.completedRoundsFor(
                        progression,
                        lessons[i],
                      ),
                      accentColor: accent,
                      isSelected: selectedLessonId == lessons[i].id,
                      onTap: () => onToggleSelect(lessons[i]),
                      onLockedTap: () => onLockedTap(lessons[i]),
                    ),
                  ),
                ],

                // Unit Milestone Treasure Chest after Node 4
                Positioned(
                  left: chestCenter.dx - 39,
                  top: chestCenter.dy - 33,
                  child: SnakeTreasureChestNode(
                    unitNumber: unit.unitNumber,
                    isUnitMastered: isUnitMastered,
                    isOpened: isChestOpened,
                    accentColor: accent,
                    onTap: onTapChest,
                  ),
                ),

                // Inline anchored popover card directly beneath tapped node
                if (hasPopover)
                  Positioned(
                    key: popoverKey,
                    left: ((width - math.min(340.0, width - 8)) / 2),
                    top: centers[selectedIndex].dy + 54,
                    width: math.min(340.0, width - 8),
                    child: _InlineNodePopoverCard(
                      lesson: lessons[selectedIndex],
                      nodeState: progressionNotifier
                          .stateForLesson(lessons[selectedIndex]),
                      completedRounds: ProgressionNotifier.completedRoundsFor(
                        progression,
                        lessons[selectedIndex],
                      ),
                      accentColor: accent,
                      onStartRound: (round) =>
                          onLaunchRound(lessons[selectedIndex], round),
                      onClose: () => onToggleSelect(lessons[selectedIndex]),
                    ).animate().fadeIn(duration: 180.ms).slideY(
                          begin: -0.06,
                          end: 0,
                          duration: 180.ms,
                        ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Key? lessonAnchorKey(CurriculumLesson lesson) =>
      lesson.id == primaryActiveId ? activeNodeKey : null;
}

class _InlineNodePopoverCard extends StatelessWidget {
  const _InlineNodePopoverCard({
    required this.lesson,
    required this.nodeState,
    required this.completedRounds,
    required this.accentColor,
    required this.onStartRound,
    required this.onClose,
  });

  final CurriculumLesson lesson;
  final LessonNodeState nodeState;
  final int completedRounds;
  final Color accentColor;
  final void Function(int roundNumber) onStartRound;
  final VoidCallback onClose;

  static String _stageTitle(int round, int total) {
    switch (round) {
      case 1:
        return 'Warm-Up Discovery & Listening';
      case 2:
        return 'Guided Practice & Cloze';
      case 3:
        return total == 3
            ? 'Round 3 Finale · Active Assembly'
            : 'Independent Assembly & Detective';
      case 4:
        return total == 4
            ? 'Round 4 Finale · Vanishing Echo'
            : 'Deep Recall & Vanishing Echo';
      default:
        return 'Round 5 Finale · Audio-Only Mastery';
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final total = lesson.totalRounds.clamp(1, 5);
    final isMastered = completedRounds >= total ||
        nodeState == LessonNodeState.completed ||
        nodeState == LessonNodeState.legendary;
    final nextRound = isMastered ? 1 : (completedRounds + 1).clamp(1, total);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: glass.surfaceFillElevated,
        borderRadius: const BorderRadius.all(Radius.circular(22)),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: glass.shadowColor,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: glass.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lesson.referencesSummary,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(LucideIcons.x, size: 18, color: glass.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Segmented round indicator pills
          Row(
            children: [
              for (var r = 1; r <= total; r++) ...[
                Expanded(
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.all(Radius.circular(999)),
                      color: r <= completedRounds
                          ? (isMastered
                              ? const Color(0xFFD99B26)
                              : accentColor)
                          : glass.borderMid,
                    ),
                  ),
                ),
                if (r < total) const SizedBox(width: 5),
              ],
              const SizedBox(width: 10),
              Text(
                isMastered ? '$total/$total Mastered' : 'Round $nextRound/$total',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isMastered
                      ? const Color(0xFFD99B26)
                      : glass.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _stageTitle(nextRound, total),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: glass.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  isMastered ? const Color(0xFFD99B26) : accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
            ),
            onPressed: () => onStartRound(nextRound),
            child: Text(
              isMastered
                  ? 'Practice Round 1 Again (+${lesson.xpReward} XP)'
                  : 'Start Round $nextRound (+${lesson.xpReward} XP)',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws smooth connected S-curve cubic Bezier connectors between nodes,
/// solid olive-gold for completed spans and warm dashed sand for upcoming spans.
class SnakePathPainter extends CustomPainter {
  const SnakePathPainter({
    required this.centers,
    required this.completedFlags,
    required this.accentColor,
    required this.upcomingTrackColor,
  });

  final List<Offset> centers;
  final List<bool> completedFlags;
  final Color accentColor;
  final Color upcomingTrackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    final completedPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF7B9E52),
          Color(0xFFD99B26),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final upcomingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..color = upcomingTrackColor;

    for (var i = 0; i < centers.length - 1; i++) {
      final p1 = centers[i];
      final p2 = centers[i + 1];
      final dy = p2.dy - p1.dy;

      final segment = Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(
          p1.dx,
          p1.dy + dy * 0.48,
          p2.dx,
          p2.dy - dy * 0.48,
          p2.dx,
          p2.dy,
        );

      final isDone = i < completedFlags.length && completedFlags[i];
      if (isDone) {
        canvas.drawPath(segment, completedPaint);
      } else {
        _drawDashedPath(canvas, segment, upcomingPaint, dash: 9, gap: 7);
      }
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant SnakePathPainter oldDelegate) {
    if (oldDelegate.centers.length != centers.length ||
        oldDelegate.completedFlags.length != completedFlags.length) {
      return true;
    }
    for (var i = 0; i < centers.length; i++) {
      if (oldDelegate.centers[i] != centers[i]) return true;
    }
    for (var i = 0; i < completedFlags.length; i++) {
      if (oldDelegate.completedFlags[i] != completedFlags[i]) return true;
    }
    return oldDelegate.accentColor != accentColor;
  }
}
