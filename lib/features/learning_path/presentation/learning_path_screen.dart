import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_brand.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../lesson/data/lesson_models.dart';
import '../../memorizer/providers/memorizer_provider.dart';
import '../../study_tracks/data/study_track_models.dart';
import '../../study_tracks/presentation/study_track_switcher.dart';
import '../../study_tracks/providers/study_tracks_provider.dart';
import '../data/curriculum.dart';
import '../data/progression_models.dart';
import '../providers/progression_provider.dart';
import 'widgets/glass_hud_bar.dart';
import 'widgets/lesson_node_orb.dart';

/// Winding S-curve Duolingo-style Learning Path grouped into thematic Bible Units.
class LearningPathScreen extends ConsumerWidget {
  const LearningPathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = context.glass;
    final progression = ref.watch(progressionProvider);
    final progressionNotifier = ref.read(progressionProvider.notifier);
    final settings = ref.watch(appSettingsProvider);
    final translationsAsync = ref.watch(availableTranslationsProvider);
    final tracksAsync = ref.watch(studyTracksProvider);
    final activeTrackId = ref.watch(activeStudyTrackIdProvider);
    final deck = ref.watch(memorizerDeckProvider);
    final dueCount = deck.where((c) => c.isDue).length;

    final translations = translationsAsync.asData?.value ?? const [];
    final bridgeShort = _shortNameFor(translations, settings.bridgeTranslationId);
    final targetShort = _shortNameFor(translations, settings.targetTranslationId);

    final tracks = tracksAsync.asData?.value ?? const <StudyTrack>[];
    final activeUnits = _resolveUnits(tracks, activeTrackId);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          sliver: SliverToBoxAdapter(
            child: GlassHudBar(
              progression: progression,
              dailyGoal: settings.dailyXpGoal,
              bridgeShortName: bridgeShort,
              targetShortName: targetShort,
              onTapLanguagePair: () => context.go('/settings'),
              onTapHearts: () => _showHeartsDialog(
                context,
                progression: progression,
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.06, end: 0),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    AppBrand.greetingForHour(DateTime.now().hour),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: glass.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (tracks.isNotEmpty) ...[
                  StudyTrackSwitcher(
                    tracks: tracks,
                    activeTrackId: activeTrackId,
                    completedLessonIds: progression.completedLessons.keys.toSet(),
                    onSelectTrack: (id) => ref
                        .read(activeStudyTrackIdProvider.notifier)
                        .selectTrack(id),
                  ),
                  const SizedBox(height: 8),
                ],
                GlassButton(
                  expand: true,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  tintColor: glass.accentViolet,
                  tintOpacity: 0.18,
                  onPressed: () => context.push('/memorizer'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.brain,
                          size: 16, color: glass.accentViolet),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          dueCount > 0
                              ? 'Memory Deck · $dueCount Due Today'
                              : 'Memory Deck (${deck.length} verses)',
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: glass.textPrimary,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final unit in activeUnits) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            sliver: SliverToBoxAdapter(
              child: _UnitHeaderCard(unit: unit),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverToBoxAdapter(
              child: _WindingUnitTrail(
                unit: unit,
                progression: progression,
                progressionNotifier: progressionNotifier,
                onTapLesson: (lesson, state) => _handleNodeTap(
                  context,
                  lesson: lesson,
                  nodeState: state,
                  hearts: progression.hearts,
                ),
              ),
            ),
          ),
        ],
        SliverPadding(
          padding: EdgeInsets.only(bottom: mobileNavScrollBottomPadding(context)),
        ),
      ],
    );
  }

  List<CurriculumUnit> _resolveUnits(
    List<StudyTrack> tracks,
    String activeTrackId,
  ) {
    // Use canonical 7-unit ultra-gradual path mapped cleanly by track slice
    // so every lesson preserves exact offline verseRefs, mascots, and colors.
    switch (activeTrackId) {
      case 'track_a1':
        return LearningCurriculum.units.sublist(0, 3);
      case 'track_a2':
        return LearningCurriculum.units.sublist(3, 5);
      case 'track_b1':
        return LearningCurriculum.units.sublist(5, 6);
      case 'track_b2':
        return LearningCurriculum.units.sublist(6, 7);
      default:
        return LearningCurriculum.units;
    }
  }

  String _shortNameFor(List<dynamic> translations, String id) {
    for (final item in translations) {
      if (item.id == id) {
        return item.shortName as String;
      }
    }
    return id.toUpperCase();
  }

  void _handleNodeTap(
    BuildContext context, {
    required CurriculumLesson lesson,
    required LessonNodeState nodeState,
    required int hearts,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    if (nodeState == LessonNodeState.locked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: glass.isDark
              ? const Color(0xFF1A223D)
              : const Color(0xFF1E293B),
          content: Text(
            l10n.lockedLesson,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
      return;
    }

    if (hearts <= 0) {
      _showOutOfHeartsSheet(context);
      return;
    }

    _showLessonStartSheet(context, lesson: lesson, nodeState: nodeState);
  }

  void _showLessonStartSheet(
    BuildContext context, {
    required CurriculumLesson lesson,
    required LessonNodeState nodeState,
  }) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final unit = LearningCurriculum.units
        .firstWhere((u) => u.unitNumber == lesson.unitNumber);
    final accent = unit.accentColor(glass);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: GlassContainer(
            elevated: true,
            blurSigma: GlassTokens.blurElevated,
            tintColor: accent,
            tintOpacity: 0.16,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.24),
                      ),
                      child: Icon(
                        nodeState == LessonNodeState.legendary
                            ? LucideIcons.crown
                            : LucideIcons.sparkles,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.title.isNotEmpty
                                ? lesson.title
                                : unit.localizedTitle(l10n),
                            style: Theme.of(ctx)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${l10n.lessonNum(lesson.lessonNumber)} · '
                            '${lesson.verseRefs.isNotEmpty ? lesson.verseRefs.map((v) => '${v.bookUsfm} ${v.chapter}:${v.verse}').join(', ') : '${lesson.bookId} ${lesson.chapterNumber}:${lesson.startVerse}–${lesson.endVerse}'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                  color: glass.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(GlassTokens.radiusPill),
                        color: glass.accentAmber.withValues(alpha: 0.22),
                      ),
                      child: Text(
                        '+${lesson.xpReward} XP',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                              color: glass.accentAmber,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GlassButton(
                  expand: true,
                  tintColor: accent,
                  tintOpacity: 0.34,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.push(
                      '/lesson',
                      extra: LessonLaunchArgs(
                        lessonId: lesson.id,
                        title: lesson.title.isNotEmpty
                            ? lesson.title
                            : unit.localizedTitle(l10n),
                        bookId: lesson.bookId,
                        chapterNumber: lesson.chapterNumber,
                        startVerse: lesson.startVerse,
                        endVerse: lesson.endVerse,
                        unitNumber: lesson.unitNumber,
                        verseRefs: lesson.verseRefs,
                        baseXp: lesson.xpReward,
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.play, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        nodeState == LessonNodeState.completed ||
                                nodeState == LessonNodeState.legendary
                            ? l10n.practiceAgain
                            : l10n.startLesson,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showHeartsDialog(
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
          tintColor: glass.accentCoral,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.heart, color: glass.accentCoral, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    '${progression.hearts}/${UserProgressionState.maxHearts}',
                    style: AppTypography.uiHeading(color: glass.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.outOfHeartsBody,
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: glass.textSecondary),
              ),
              const SizedBox(height: 16),
              GlassButton(
                expand: true,
                tintColor: glass.accentSapphire,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go('/profile');
                },
                child: Text(l10n.practiceMistakesButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOutOfHeartsSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: GlassContainer(
          elevated: true,
          tintColor: glass.accentCoral,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.outOfHeartsTitle,
                style: AppTypography.uiHeading(color: glass.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.outOfHeartsBody,
                style: Theme.of(ctx)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: glass.textSecondary),
              ),
              const SizedBox(height: 16),
              GlassButton(
                expand: true,
                tintColor: glass.accentCoral,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go('/profile');
                },
                child: Text(l10n.practiceMistakesButton),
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
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final accent = unit.accentColor(glass);

    return GlassContainer(
      tintColor: accent,
      tintOpacity: 0.18,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      borderRadius: const BorderRadius.all(
        Radius.circular(GlassTokens.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: accent.withValues(alpha: 0.25),
              border: Border.all(
                color: glass.borderHighlight.withValues(alpha: 0.45),
              ),
            ),
            child: Center(
              child: Text(
                '${unit.unitNumber}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: glass.textPrimary,
                    ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.unitTitleFormat(
                    unit.unitNumber,
                    unit.localizedTitle(l10n),
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: glass.textPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  unit.cefrLabel.isNotEmpty
                      ? '${unit.cefrLabel} · ${unit.lessons.length} Lessons'
                      : '${unit.bookId} · ${l10n.chapterNumber(unit.chapterNumber)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: glass.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          BiblicalMascotWidget(
            character: unit.mascot,
            emotion: MascotEmotion.idle,
            size: 54,
            syncWithTts: false,
          ),
        ],
      ),
    );
  }
}

class _WindingUnitTrail extends StatelessWidget {
  const _WindingUnitTrail({
    required this.unit,
    required this.progression,
    required this.progressionNotifier,
    required this.onTapLesson,
  });

  final CurriculumUnit unit;
  final UserProgressionState progression;
  final ProgressionNotifier progressionNotifier;
  final void Function(CurriculumLesson lesson, LessonNodeState state)
      onTapLesson;

  static const double _rowHeight = 148.0;
  static const double _amplitude = 76.0;

  double _offsetXForIndex(int index) {
    // Alternating organic S-curve offset
    return math.sin(index * 1.15) * _amplitude;
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final accent = unit.accentColor(glass);
    final lessons = unit.lessons;
    final totalHeight = lessons.length * _rowHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        final centerX = constraints.maxWidth / 2;

        final points = List.generate(lessons.length, (i) {
          final dx = _offsetXForIndex(i + unit.unitNumber);
          return Offset(centerX + dx, i * _rowHeight + 66);
        });

        return SizedBox(
          height: totalHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _ScurvePathPainter(
                    points: points,
                    color: accent.withValues(alpha: glass.isDark ? 0.36 : 0.28),
                    highlightColor: glass.borderHighlight.withValues(alpha: 0.4),
                  ),
                ),
              ),
              for (var i = 0; i < lessons.length; i++)
                Builder(
                  builder: (context) {
                    final lesson = lessons[i];
                    final state = progressionNotifier.stateForLesson(lesson);
                    final record = progression.completedLessons[lesson.id];
                    final dx = _offsetXForIndex(i + unit.unitNumber);
                    return Positioned(
                      top: i * _rowHeight + 10,
                      left: centerX + dx - 60,
                      width: 120,
                      child: Center(
                        child: LessonNodeOrb(
                          lesson: lesson,
                          nodeState: state,
                          stars: record?.stars ?? 0,
                          accentColor: accent,
                          onTap: () => onTapLesson(lesson, state),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ScurvePathPainter extends CustomPainter {
  const _ScurvePathPainter({
    required this.points,
    required this.color,
    required this.highlightColor,
  });

  final List<Offset> points;
  final Color color;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midY = (p0.dy + p1.dy) / 2;
      path.cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);
    }

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.22);

    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = highlightColor;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, corePaint);
  }

  @override
  bool shouldRepaint(covariant _ScurvePathPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}
