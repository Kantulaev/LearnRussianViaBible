import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/glass_tokens.dart';

/// A single lesson node mapped to a real Bible chapter & verse slice.
@immutable
class CurriculumLesson {
  const CurriculumLesson({
    required this.id,
    required this.unitNumber,
    required this.lessonNumber,
    required this.bookId,
    required this.chapterNumber,
    required this.startVerse,
    required this.endVerse,
    this.xpReward = 25,
    this.isUnitCapstone = false,
  });

  final String id;
  final int unitNumber;
  final int lessonNumber;
  final String bookId;
  final int chapterNumber;
  final int startVerse;
  final int endVerse;
  final int xpReward;
  final bool isUnitCapstone;
}

/// Thematic curriculum unit grouping sequential [CurriculumLesson] nodes.
@immutable
class CurriculumUnit {
  const CurriculumUnit({
    required this.unitNumber,
    required this.bookId,
    required this.chapterNumber,
    required this.lessons,
  });

  final int unitNumber;
  final String bookId;
  final int chapterNumber;
  final List<CurriculumLesson> lessons;

  String localizedTitle(AppLocalizations l10n) {
    return switch (unitNumber) {
      1 => l10n.unitCreation,
      2 => l10n.unitTheWord,
      3 => l10n.unitBeatitudes,
      4 => l10n.unitGoodShepherd,
      _ => l10n.unitCreation,
    };
  }

  Color accentColor(GlassThemeExtension glass) {
    return switch (unitNumber) {
      1 => glass.accentSapphire,
      2 => glass.accentViolet,
      3 => glass.accentAmber,
      4 => glass.accentEmerald,
      _ => glass.accentSapphire,
    };
  }
}

/// Canonical 4-unit Scripture Learning Path curriculum.
abstract final class LearningCurriculum {
  static const List<CurriculumUnit> units = [
    CurriculumUnit(
      unitNumber: 1,
      bookId: 'GEN',
      chapterNumber: 1,
      lessons: [
        CurriculumLesson(
          id: 'u1_l1',
          unitNumber: 1,
          lessonNumber: 1,
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 1,
          endVerse: 5,
          xpReward: 25,
        ),
        CurriculumLesson(
          id: 'u1_l2',
          unitNumber: 1,
          lessonNumber: 2,
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 6,
          endVerse: 10,
          xpReward: 30,
        ),
        CurriculumLesson(
          id: 'u1_l3',
          unitNumber: 1,
          lessonNumber: 3,
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 11,
          endVerse: 15,
          xpReward: 30,
        ),
        CurriculumLesson(
          id: 'u1_l4',
          unitNumber: 1,
          lessonNumber: 4,
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 16,
          endVerse: 23,
          xpReward: 40,
          isUnitCapstone: true,
        ),
      ],
    ),
    CurriculumUnit(
      unitNumber: 2,
      bookId: 'JHN',
      chapterNumber: 1,
      lessons: [
        CurriculumLesson(
          id: 'u2_l1',
          unitNumber: 2,
          lessonNumber: 1,
          bookId: 'JHN',
          chapterNumber: 1,
          startVerse: 1,
          endVerse: 5,
          xpReward: 30,
        ),
        CurriculumLesson(
          id: 'u2_l2',
          unitNumber: 2,
          lessonNumber: 2,
          bookId: 'JHN',
          chapterNumber: 1,
          startVerse: 6,
          endVerse: 10,
          xpReward: 30,
        ),
        CurriculumLesson(
          id: 'u2_l3',
          unitNumber: 2,
          lessonNumber: 3,
          bookId: 'JHN',
          chapterNumber: 1,
          startVerse: 11,
          endVerse: 14,
          xpReward: 35,
        ),
        CurriculumLesson(
          id: 'u2_l4',
          unitNumber: 2,
          lessonNumber: 4,
          bookId: 'JHN',
          chapterNumber: 1,
          startVerse: 15,
          endVerse: 18,
          xpReward: 45,
          isUnitCapstone: true,
        ),
      ],
    ),
    CurriculumUnit(
      unitNumber: 3,
      bookId: 'MAT',
      chapterNumber: 5,
      lessons: [
        CurriculumLesson(
          id: 'u3_l1',
          unitNumber: 3,
          lessonNumber: 1,
          bookId: 'MAT',
          chapterNumber: 5,
          startVerse: 1,
          endVerse: 6,
          xpReward: 35,
        ),
        CurriculumLesson(
          id: 'u3_l2',
          unitNumber: 3,
          lessonNumber: 2,
          bookId: 'MAT',
          chapterNumber: 5,
          startVerse: 7,
          endVerse: 12,
          xpReward: 35,
        ),
        CurriculumLesson(
          id: 'u3_l3',
          unitNumber: 3,
          lessonNumber: 3,
          bookId: 'MAT',
          chapterNumber: 5,
          startVerse: 13,
          endVerse: 16,
          xpReward: 45,
          isUnitCapstone: true,
        ),
      ],
    ),
    CurriculumUnit(
      unitNumber: 4,
      bookId: 'PSA',
      chapterNumber: 23,
      lessons: [
        CurriculumLesson(
          id: 'u4_l1',
          unitNumber: 4,
          lessonNumber: 1,
          bookId: 'PSA',
          chapterNumber: 23,
          startVerse: 1,
          endVerse: 3,
          xpReward: 35,
        ),
        CurriculumLesson(
          id: 'u4_l2',
          unitNumber: 4,
          lessonNumber: 2,
          bookId: 'PSA',
          chapterNumber: 23,
          startVerse: 4,
          endVerse: 6,
          xpReward: 50,
          isUnitCapstone: true,
        ),
      ],
    ),
  ];

  static List<CurriculumLesson> get flatLessons => [
        for (final unit in units) ...unit.lessons,
      ];
}
