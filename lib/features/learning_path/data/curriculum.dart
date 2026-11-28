import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/storage/local_bible_index.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';

/// A single lesson node mapped to exact offline Bible [verseRefs] (plus optional
/// chapter/verse-range metadata for Reader/Telemetry integration).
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
    this.title = '',
    this.verseRefs = const [],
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
  final String title;
  final List<CourseVerseRef> verseRefs;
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
    this.title = '',
    this.cefrLabel = 'A1',
    this.accentHex = 0xFF0EA5E9,
    this.mascot = BiblicalCharacterId.lamb,
  });

  final int unitNumber;
  final String bookId;
  final int chapterNumber;
  final List<CurriculumLesson> lessons;
  final String title;
  final String cefrLabel;
  final int accentHex;
  final BiblicalCharacterId mascot;

  String localizedTitle(AppLocalizations l10n) {
    if (title.isNotEmpty) return title;
    return switch (unitNumber) {
      1 => 'First Words & Tiny Verses',
      2 => 'Light, Beginnings & Blessings',
      3 => 'Faith, Joy & Peace',
      4 => 'Time, Words & Kindness',
      5 => 'The Way, Truth & Love',
      6 => 'Trust, Peace & Forgiveness',
      7 => 'Deep Wisdom & Unshakable Hope',
      _ => l10n.unitCreation,
    };
  }

  Color accentColor(dynamic _) => Color(accentHex);
}

/// Canonical 7-Unit, 21-Lesson ultra-gradual Scripture Learning Path
/// (A0 2–4 words -> B2 15–22 words), explicitly avoiding Psalms 3–147.
abstract final class LearningCurriculum {
  static const List<CurriculumUnit> units = [
    // UNIT 1 (A0 — Micro-Verses: 2 to 4 words)
    CurriculumUnit(
      unitNumber: 1,
      bookId: 'JHN',
      chapterNumber: 11,
      title: 'First Words & Tiny Verses',
      cefrLabel: 'A0 · 2–4 words',
      accentHex: 0xFF0EA5E9,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        CurriculumLesson(
          id: 'u1_l1',
          unitNumber: 1,
          lessonNumber: 1,
          title: 'Two-Word Classics',
          bookId: 'JHN',
          chapterNumber: 11,
          startVerse: 35,
          endVerse: 35,
          xpReward: 20,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 11, verse: 35),
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 16),
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 17),
            CourseVerseRef(bookUsfm: 'HEB', bookNumber: 58, chapter: 13, verse: 1),
          ],
        ),
        CurriculumLesson(
          id: 'u1_l2',
          unitNumber: 1,
          lessonNumber: 2,
          title: 'Simple "Do Not..." (Не...)',
          bookId: 'EXO',
          chapterNumber: 20,
          startVerse: 13,
          endVerse: 15,
          xpReward: 20,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'EXO', bookNumber: 2, chapter: 20, verse: 13),
            CourseVerseRef(bookUsfm: 'EXO', bookNumber: 2, chapter: 20, verse: 14),
            CourseVerseRef(bookUsfm: 'EXO', bookNumber: 2, chapter: 20, verse: 15),
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 19),
          ],
        ),
        CurriculumLesson(
          id: 'u1_l3',
          unitNumber: 1,
          lessonNumber: 3,
          title: 'Short Calls',
          bookId: '1TH',
          chapterNumber: 5,
          startVerse: 20,
          endVerse: 25,
          xpReward: 25,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 20),
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 21),
            CourseVerseRef(bookUsfm: '1TH', bookNumber: 52, chapter: 5, verse: 25),
            CourseVerseRef(bookUsfm: 'LUK', bookNumber: 42, chapter: 17, verse: 32),
          ],
        ),
      ],
    ),

    // UNIT 2 (A1-Early — 5 to 7 words)
    CurriculumUnit(
      unitNumber: 2,
      bookId: 'GEN',
      chapterNumber: 1,
      title: 'Light, Beginnings & Blessings',
      cefrLabel: 'A1-Early · 5–7 words',
      accentHex: 0xFF10B981,
      mascot: BiblicalCharacterId.noah,
      lessons: [
        CurriculumLesson(
          id: 'u2_l1',
          unitNumber: 2,
          lessonNumber: 1,
          title: 'In the Beginning',
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 1,
          endVerse: 1,
          xpReward: 25,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'GEN', bookNumber: 1, chapter: 1, verse: 1),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 1, verse: 2),
            CourseVerseRef(bookUsfm: 'PSA', bookNumber: 19, chapter: 150, verse: 6),
            CourseVerseRef(bookUsfm: '1CO', bookNumber: 46, chapter: 16, verse: 14),
          ],
        ),
        CurriculumLesson(
          id: 'u2_l2',
          unitNumber: 2,
          lessonNumber: 2,
          title: 'Short Beatitudes',
          bookId: 'MAT',
          chapterNumber: 5,
          startVerse: 4,
          endVerse: 8,
          xpReward: 25,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 4),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 5),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 7),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 8),
          ],
        ),
        CurriculumLesson(
          id: 'u2_l3',
          unitNumber: 2,
          lessonNumber: 3,
          title: 'Daily Strength',
          bookId: 'PHP',
          chapterNumber: 4,
          startVerse: 13,
          endVerse: 13,
          xpReward: 30,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'PHP', bookNumber: 50, chapter: 4, verse: 13),
            CourseVerseRef(bookUsfm: 'COL', bookNumber: 51, chapter: 3, verse: 2),
            CourseVerseRef(bookUsfm: '1CO', bookNumber: 46, chapter: 16, verse: 13),
            CourseVerseRef(bookUsfm: '1JN', bookNumber: 62, chapter: 5, verse: 21),
          ],
        ),
      ],
    ),

    // UNIT 3 (A1 — 7 to 9 words)
    CurriculumUnit(
      unitNumber: 3,
      bookId: 'ROM',
      chapterNumber: 12,
      title: 'Faith, Joy & Peace',
      cefrLabel: 'A1 · 7–9 words',
      accentHex: 0xFF8B5CF6,
      mascot: BiblicalCharacterId.david,
      lessons: [
        CurriculumLesson(
          id: 'u3_l1',
          unitNumber: 3,
          lessonNumber: 1,
          title: 'Walking in Faith',
          bookId: '2CO',
          chapterNumber: 5,
          startVerse: 7,
          endVerse: 7,
          xpReward: 30,
          verseRefs: [
            CourseVerseRef(bookUsfm: '2CO', bookNumber: 47, chapter: 5, verse: 7),
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 12, verse: 15),
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 12, verse: 21),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 8, verse: 32),
          ],
        ),
        CurriculumLesson(
          id: 'u3_l2',
          unitNumber: 3,
          lessonNumber: 2,
          title: 'Let There Be Light',
          bookId: 'GEN',
          chapterNumber: 1,
          startVerse: 3,
          endVerse: 3,
          xpReward: 30,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'GEN', bookNumber: 1, chapter: 1, verse: 3),
            CourseVerseRef(bookUsfm: 'PHP', bookNumber: 50, chapter: 4, verse: 4),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 1, verse: 4),
            CourseVerseRef(bookUsfm: 'LUK', bookNumber: 42, chapter: 6, verse: 36),
          ],
        ),
        CurriculumLesson(
          id: 'u3_l3',
          unitNumber: 3,
          lessonNumber: 3,
          title: 'Heart & Treasure',
          bookId: 'MAT',
          chapterNumber: 6,
          startVerse: 21,
          endVerse: 21,
          xpReward: 35,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 6, verse: 21),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 3),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 9),
            CourseVerseRef(bookUsfm: '1JN', bookNumber: 62, chapter: 4, verse: 19),
          ],
        ),
      ],
    ),

    // UNIT 4 (A2-Early — 8 to 11 words)
    CurriculumUnit(
      unitNumber: 4,
      bookId: 'ECC',
      chapterNumber: 3,
      title: 'Time, Words & Kindness',
      cefrLabel: 'A2-Early · 8–11 words',
      accentHex: 0xFFF59E0B,
      mascot: BiblicalCharacterId.ruth,
      lessons: [
        CurriculumLesson(
          id: 'u4_l1',
          unitNumber: 4,
          lessonNumber: 1,
          title: 'A Time for Everything',
          bookId: 'ECC',
          chapterNumber: 3,
          startVerse: 1,
          endVerse: 4,
          xpReward: 35,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'ECC', bookNumber: 21, chapter: 3, verse: 1),
            CourseVerseRef(bookUsfm: 'ECC', bookNumber: 21, chapter: 3, verse: 2),
            CourseVerseRef(bookUsfm: 'ECC', bookNumber: 21, chapter: 3, verse: 4),
            CourseVerseRef(bookUsfm: 'HEB', bookNumber: 58, chapter: 13, verse: 8),
          ],
        ),
        CurriculumLesson(
          id: 'u4_l2',
          unitNumber: 4,
          lessonNumber: 2,
          title: 'Gentle Answers',
          bookId: 'PRO',
          chapterNumber: 15,
          startVerse: 1,
          endVerse: 1,
          xpReward: 35,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 10, verse: 12),
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 15, verse: 1),
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 17, verse: 22),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 1, verse: 5),
          ],
        ),
        CurriculumLesson(
          id: 'u4_l3',
          unitNumber: 4,
          lessonNumber: 3,
          title: 'Living in Harmony',
          bookId: 'ROM',
          chapterNumber: 12,
          startVerse: 9,
          endVerse: 12,
          xpReward: 40,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 12, verse: 9),
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 12, verse: 12),
            CourseVerseRef(bookUsfm: 'EPH', bookNumber: 49, chapter: 6, verse: 1),
            CourseVerseRef(bookUsfm: '1PE', bookNumber: 60, chapter: 5, verse: 7),
          ],
        ),
      ],
    ),

    // UNIT 5 (A2 — 10 to 13 words)
    CurriculumUnit(
      unitNumber: 5,
      bookId: 'JHN',
      chapterNumber: 14,
      title: 'The Way, Truth & Love',
      cefrLabel: 'A2 · 10–13 words',
      accentHex: 0xFFEC4899,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        CurriculumLesson(
          id: 'u5_l1',
          unitNumber: 5,
          lessonNumber: 1,
          title: 'The Word & The Shepherd',
          bookId: 'JHN',
          chapterNumber: 1,
          startVerse: 1,
          endVerse: 1,
          xpReward: 40,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 1, verse: 1),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 5, verse: 14),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 10, verse: 11),
          ],
        ),
        CurriculumLesson(
          id: 'u5_l2',
          unitNumber: 5,
          lessonNumber: 2,
          title: 'Love in Action',
          bookId: '1JN',
          chapterNumber: 4,
          startVerse: 8,
          endVerse: 8,
          xpReward: 40,
          verseRefs: [
            CourseVerseRef(bookUsfm: '1JN', bookNumber: 62, chapter: 4, verse: 8),
            CourseVerseRef(bookUsfm: '1JN', bookNumber: 62, chapter: 3, verse: 18),
            CourseVerseRef(bookUsfm: 'LUK', bookNumber: 42, chapter: 6, verse: 31),
            CourseVerseRef(bookUsfm: '1CO', bookNumber: 46, chapter: 13, verse: 13),
          ],
        ),
        CurriculumLesson(
          id: 'u5_l3',
          unitNumber: 5,
          lessonNumber: 3,
          title: 'Ask, Seek, Knock',
          bookId: 'MAT',
          chapterNumber: 7,
          startVerse: 7,
          endVerse: 7,
          xpReward: 45,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 14, verse: 6),
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 7, verse: 7),
            CourseVerseRef(bookUsfm: 'GAL', bookNumber: 48, chapter: 6, verse: 2),
          ],
        ),
      ],
    ),

    // UNIT 6 (B1 — 12 to 16 words)
    CurriculumUnit(
      unitNumber: 6,
      bookId: 'PRO',
      chapterNumber: 3,
      title: 'Trust, Peace & Forgiveness',
      cefrLabel: 'B1 · 12–16 words',
      accentHex: 0xFFF97316,
      mascot: BiblicalCharacterId.ruth,
      lessons: [
        CurriculumLesson(
          id: 'u6_l1',
          unitNumber: 6,
          lessonNumber: 1,
          title: 'Trust & Friendship',
          bookId: 'PRO',
          chapterNumber: 3,
          startVerse: 5,
          endVerse: 6,
          xpReward: 45,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 3, verse: 5),
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 3, verse: 6),
            CourseVerseRef(bookUsfm: 'PRO', bookNumber: 20, chapter: 17, verse: 17),
          ],
        ),
        CurriculumLesson(
          id: 'u6_l2',
          unitNumber: 6,
          lessonNumber: 2,
          title: 'Rest & Forgiveness',
          bookId: 'MAT',
          chapterNumber: 11,
          startVerse: 28,
          endVerse: 28,
          xpReward: 45,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'MAT', bookNumber: 40, chapter: 11, verse: 28),
            CourseVerseRef(bookUsfm: 'EPH', bookNumber: 49, chapter: 4, verse: 32),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 14, verse: 27),
          ],
        ),
        CurriculumLesson(
          id: 'u6_l3',
          unitNumber: 6,
          lessonNumber: 3,
          title: 'Fruit of the Spirit',
          bookId: 'GAL',
          chapterNumber: 5,
          startVerse: 22,
          endVerse: 22,
          xpReward: 50,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: '1CO', bookNumber: 46, chapter: 13, verse: 4),
            CourseVerseRef(bookUsfm: 'GAL', bookNumber: 48, chapter: 5, verse: 22),
            CourseVerseRef(bookUsfm: 'PHP', bookNumber: 50, chapter: 4, verse: 6),
          ],
        ),
      ],
    ),

    // UNIT 7 (B2 — 15 to 22 words)
    CurriculumUnit(
      unitNumber: 7,
      bookId: 'JHN',
      chapterNumber: 3,
      title: 'Deep Wisdom & Unshakable Hope',
      cefrLabel: 'B2 · 15–22 words',
      accentHex: 0xFF6366F1,
      mascot: BiblicalCharacterId.david,
      lessons: [
        CurriculumLesson(
          id: 'u7_l1',
          unitNumber: 7,
          lessonNumber: 1,
          title: 'The Heart of the Gospel',
          bookId: 'JHN',
          chapterNumber: 3,
          startVerse: 16,
          endVerse: 16,
          xpReward: 50,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 3, verse: 16),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 8, verse: 12),
            CourseVerseRef(bookUsfm: 'JHN', bookNumber: 43, chapter: 13, verse: 34),
          ],
        ),
        CurriculumLesson(
          id: 'u7_l2',
          unitNumber: 7,
          lessonNumber: 2,
          title: 'Listening & Renewal',
          bookId: 'JAS',
          chapterNumber: 1,
          startVerse: 5,
          endVerse: 19,
          xpReward: 55,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'JAS', bookNumber: 59, chapter: 1, verse: 5),
            CourseVerseRef(bookUsfm: 'JAS', bookNumber: 59, chapter: 1, verse: 19),
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 12, verse: 2),
          ],
        ),
        CurriculumLesson(
          id: 'u7_l3',
          unitNumber: 7,
          lessonNumber: 3,
          title: 'Wings Like Eagles',
          bookId: 'ISA',
          chapterNumber: 40,
          startVerse: 31,
          endVerse: 31,
          xpReward: 60,
          isUnitCapstone: true,
          verseRefs: [
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 8, verse: 28),
            CourseVerseRef(bookUsfm: 'ROM', bookNumber: 45, chapter: 15, verse: 13),
            CourseVerseRef(bookUsfm: 'ISA', bookNumber: 23, chapter: 40, verse: 31),
          ],
        ),
      ],
    ),
  ];

  static List<CurriculumLesson> get flatLessons =>
      [for (final unit in units) ...unit.lessons];

  static CurriculumUnit? unitForNumber(int unitNumber) {
    for (final u in units) {
      if (u.unitNumber == unitNumber) return u;
    }
    return null;
  }

  static CurriculumLesson? lessonById(String id) {
    for (final l in flatLessons) {
      if (l.id == id) return l;
    }
    return null;
  }
}
