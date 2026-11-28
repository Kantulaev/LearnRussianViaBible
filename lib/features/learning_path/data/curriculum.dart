import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/storage/local_bible_index.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';

/// A single circular node on the Snake Learning Path mapped to 3 exact offline
/// verses (`v1, v2, v3`) and requiring [totalRounds] completed rounds (`3..5`)
/// for full mastery.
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
    this.totalRounds = 3,
    this.verseRefs = const [],
    this.xpReward = 15,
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
  final int totalRounds;
  final List<CourseVerseRef> verseRefs;
  final int xpReward;
  final bool isUnitCapstone;

  String get referencesSummary {
    if (verseRefs.isEmpty) return '$bookId $chapterNumber:$startVerse';
    return verseRefs
        .map((v) => '${v.bookUsfm} ${v.chapter}:${v.verse}')
        .join(' · ');
  }
}

/// Thematic curriculum unit grouping 4 sequential [CurriculumLesson] nodes + 1
/// milestone treasure chest.
@immutable
class CurriculumUnit {
  const CurriculumUnit({
    required this.unitNumber,
    required this.bookId,
    required this.chapterNumber,
    required this.lessons,
    this.title = '',
    this.cefrLabel = 'A1',
    this.accentHex = 0xFF3A82A8,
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

  String localizedTitle(AppLocalizations l10n) =>
      title.isNotEmpty ? title : l10n.unitCreation;

  Color accentColor(dynamic _) => Color(accentHex);
}

/// Complete 10-Unit, 40-Node, 120-Verse Progressive Bible Curriculum
/// (A0 2–4 words -> B2 21–26 words).
abstract final class LearningCurriculum {
  static CurriculumLesson _node(
    String id,
    int unit,
    int num,
    String title,
    int rounds,
    List<(String, int, int, int)> refs, {
    int xp = 15,
    bool capstone = false,
  }) {
    final first = refs.first;
    final courseRefs = [
      for (final r in refs)
        CourseVerseRef(
          bookUsfm: r.$1,
          bookNumber: r.$2,
          chapter: r.$3,
          verse: r.$4,
        ),
    ];
    return CurriculumLesson(
      id: id,
      unitNumber: unit,
      lessonNumber: num,
      title: title,
      totalRounds: rounds,
      bookId: first.$1,
      chapterNumber: first.$3,
      startVerse: first.$4,
      endVerse: first.$4,
      verseRefs: courseRefs,
      xpReward: xp,
      isUnitCapstone: capstone,
    );
  }

  static final List<CurriculumUnit> units = [
    // UNIT 1 (A0 · 2–4 words · 3 rounds/node)
    CurriculumUnit(
      unitNumber: 1,
      bookId: 'JHN',
      chapterNumber: 11,
      title: 'First Words & Micro-Verses',
      cefrLabel: 'A0 · 2–4 words',
      accentHex: 0xFF3A82A8,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        _node('u01_n01', 1, 1, 'Two-Word Classics', 3, [
          ('JHN', 43, 11, 35),
          ('1TH', 52, 5, 16),
          ('1TH', 52, 5, 17),
        ]),
        _node('u01_n02', 1, 2, 'Simple "Do Not..."', 3, [
          ('EXO', 2, 20, 13),
          ('EXO', 2, 20, 14),
          ('EXO', 2, 20, 15),
        ]),
        _node('u01_n03', 1, 3, 'Short Calls', 3, [
          ('1TH', 52, 5, 19),
          ('1TH', 52, 5, 20),
          ('HEB', 58, 13, 1),
        ]),
        _node('u01_n04', 1, 4, 'Gentle Reminders', 3, [
          ('1TH', 52, 5, 22),
          ('1TH', 52, 5, 25),
          ('LUK', 42, 17, 32),
        ], capstone: true),
      ],
    ),

    // UNIT 2 (A1-Early · 5–7 words · 3 rounds/node)
    CurriculumUnit(
      unitNumber: 2,
      bookId: 'GEN',
      chapterNumber: 1,
      title: 'Light & Beginnings',
      cefrLabel: 'A1-Early · 5–7 words',
      accentHex: 0xFF2F8F6B,
      mascot: BiblicalCharacterId.noah,
      lessons: [
        _node('u02_n01', 2, 1, 'In the Beginning', 3, [
          ('GEN', 1, 1, 1),
          ('JHN', 43, 1, 2),
          ('PSA', 19, 150, 6),
        ]),
        _node('u02_n02', 2, 2, 'First Beatitudes', 3, [
          ('MAT', 40, 5, 4),
          ('MAT', 40, 5, 5),
          ('MAT', 40, 5, 7),
        ]),
        _node('u02_n03', 2, 3, 'Stand Firm in Love', 3, [
          ('1CO', 46, 16, 13),
          ('1CO', 46, 16, 14),
          ('COL', 51, 3, 2),
        ]),
        _node('u02_n04', 2, 4, 'Walking by Faith', 3, [
          ('1JN', 62, 5, 21),
          ('PHP', 50, 4, 13),
          ('2CO', 47, 5, 7),
        ], capstone: true),
      ],
    ),

    // UNIT 3 (A1 · 7–8 words · 4 rounds/node)
    CurriculumUnit(
      unitNumber: 3,
      bookId: 'MAT',
      chapterNumber: 5,
      title: 'Joy & Mercy',
      cefrLabel: 'A1 · 7–8 words',
      accentHex: 0xFFD9822B,
      mascot: BiblicalCharacterId.david,
      lessons: [
        _node('u03_n01', 3, 1, 'Pure in Heart', 4, [
          ('MAT', 40, 5, 8),
          ('MAT', 40, 5, 3),
          ('MAT', 40, 5, 9),
        ], xp: 18),
        _node('u03_n02', 3, 2, 'Overcome With Good', 4, [
          ('ROM', 45, 12, 15),
          ('ROM', 45, 12, 21),
          ('PHP', 50, 4, 4),
        ], xp: 18),
        _node('u03_n03', 3, 3, 'Truth & Gentle Rest', 4, [
          ('JHN', 43, 8, 32),
          ('LUK', 42, 6, 36),
          ('MAT', 40, 11, 30),
        ], xp: 18),
        _node('u03_n04', 3, 4, 'New Every Morning', 4, [
          ('LAM', 25, 3, 23),
          ('ISA', 23, 40, 29),
          ('1PE', 60, 2, 17),
        ], xp: 20, capstone: true),
      ],
    ),

    // UNIT 4 (A1+ · 8–10 words · 4 rounds/node)
    CurriculumUnit(
      unitNumber: 4,
      bookId: 'GEN',
      chapterNumber: 1,
      title: 'Light, Time & Peace',
      cefrLabel: 'A1+ · 8–10 words',
      accentHex: 0xFF8265A7,
      mascot: BiblicalCharacterId.ruth,
      lessons: [
        _node('u04_n01', 4, 1, 'Light in the Darkness', 4, [
          ('GEN', 1, 1, 3),
          ('JHN', 43, 1, 4),
          ('JHN', 43, 1, 5),
        ], xp: 18),
        _node('u04_n02', 4, 2, 'Where Your Heart Is', 4, [
          ('MAT', 40, 6, 21),
          ('1JN', 62, 4, 19),
          ('EXO', 2, 14, 14),
        ], xp: 18),
        _node('u04_n03', 4, 3, 'A Time for Everything', 4, [
          ('ECC', 21, 3, 1),
          ('ECC', 21, 3, 4),
          ('ECC', 21, 3, 8),
        ], xp: 18),
        _node('u04_n04', 4, 4, 'Hope & Patience', 4, [
          ('ROM', 45, 12, 9),
          ('ROM', 45, 12, 12),
          ('HEB', 58, 11, 1),
        ], xp: 20, capstone: true),
      ],
    ),

    // UNIT 5 (A2-Early · 9–10 words · 4 rounds/node)
    CurriculumUnit(
      unitNumber: 5,
      bookId: 'PRO',
      chapterNumber: 15,
      title: 'Wisdom of Proverbs',
      cefrLabel: 'A2-Early · 9–10 words',
      accentHex: 0xFFC86D51,
      mascot: BiblicalCharacterId.david,
      lessons: [
        _node('u05_n01', 5, 1, 'A Gentle Answer', 4, [
          ('PRO', 20, 10, 12),
          ('PRO', 20, 15, 1),
          ('PRO', 20, 27, 17),
        ], xp: 20),
        _node('u05_n02', 5, 2, 'A Joyful Heart', 4, [
          ('PRO', 20, 17, 22),
          ('PRO', 20, 16, 9),
          ('PRO', 20, 18, 10),
        ], xp: 20),
        _node('u05_n03', 5, 3, 'The Word Stands Forever', 4, [
          ('HEB', 58, 13, 8),
          ('1CH', 13, 16, 34),
          ('ISA', 23, 40, 8),
        ], xp: 20),
        _node('u05_n04', 5, 4, 'Carrying One Another', 4, [
          ('EPH', 49, 6, 1),
          ('GAL', 48, 6, 2),
          ('PSA', 19, 1, 6),
        ], xp: 22, capstone: true),
      ],
    ),

    // UNIT 6 (A2 · 10–11 words · 4 rounds/node)
    CurriculumUnit(
      unitNumber: 6,
      bookId: 'JHN',
      chapterNumber: 10,
      title: 'The Good Shepherd & Love',
      cefrLabel: 'A2 · 10–11 words',
      accentHex: 0xFF2E8B8B,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        _node('u06_n01', 6, 1, 'City on a Hill', 4, [
          ('JHN', 43, 10, 11),
          ('MAT', 40, 5, 14),
          ('MAT', 40, 11, 28),
        ], xp: 20),
        _node('u06_n02', 6, 2, 'Cast Your Cares', 4, [
          ('1PE', 60, 5, 7),
          ('LAM', 25, 3, 22),
          ('MRK', 41, 9, 23),
        ], xp: 20),
        _node('u06_n03', 6, 3, 'The Song of Love', 4, [
          ('1CO', 46, 13, 4),
          ('1CO', 46, 13, 5),
          ('1CO', 46, 13, 7),
        ], xp: 20),
        _node('u06_n04', 6, 4, 'Fruit of the Spirit', 4, [
          ('GAL', 48, 5, 22),
          ('COL', 51, 3, 14),
          ('JAS', 59, 1, 22),
        ], xp: 24, capstone: true),
      ],
    ),

    // UNIT 7 (B1-Early · 11–13 words · 4 rounds/node)
    CurriculumUnit(
      unitNumber: 7,
      bookId: 'PRO',
      chapterNumber: 3,
      title: 'Path of Trust',
      cefrLabel: 'B1-Early · 11–13 words',
      accentHex: 0xFFB87D2F,
      mascot: BiblicalCharacterId.noah,
      lessons: [
        _node('u07_n01', 7, 1, 'Guard Your Heart', 4, [
          ('PRO', 20, 3, 5),
          ('PRO', 20, 3, 6),
          ('PRO', 20, 4, 23),
        ], xp: 22),
        _node('u07_n02', 7, 2, 'Ask, Seek, Knock', 4, [
          ('MAT', 40, 7, 7),
          ('MAT', 40, 19, 26),
          ('ISA', 23, 26, 3),
        ], xp: 22),
        _node('u07_n03', 7, 3, 'Love in Action', 4, [
          ('1JN', 62, 4, 8),
          ('1JN', 62, 3, 18),
          ('1CO', 46, 13, 13),
        ], xp: 22),
        _node('u07_n04', 7, 4, 'Word & Spirit', 4, [
          ('JHN', 43, 1, 1),
          ('GEN', 1, 1, 4),
          ('2TI', 55, 1, 7),
        ], xp: 25, capstone: true),
      ],
    ),

    // UNIT 8 (B1 · 13–17 words · 5 rounds/node)
    CurriculumUnit(
      unitNumber: 8,
      bookId: 'LUK',
      chapterNumber: 6,
      title: 'Kindness & Service',
      cefrLabel: 'B1 · 13–17 words',
      accentHex: 0xFF5E8B57,
      mascot: BiblicalCharacterId.ruth,
      lessons: [
        _node('u08_n01', 8, 1, 'A True Friend', 5, [
          ('PRO', 20, 17, 17),
          ('GAL', 48, 6, 9),
          ('HEB', 58, 12, 14),
        ], xp: 24),
        _node('u08_n02', 8, 2, 'The Golden Rule', 5, [
          ('LUK', 42, 6, 31),
          ('COL', 51, 3, 23),
          ('ROM', 45, 8, 31),
        ], xp: 24),
        _node('u08_n03', 8, 3, 'Seek First the Kingdom', 5, [
          ('1PE', 60, 4, 8),
          ('MAT', 40, 6, 33),
          ('DEU', 5, 6, 5),
        ], xp: 24),
        _node('u08_n04', 8, 4, 'Making All Things New', 5, [
          ('JER', 24, 33, 3),
          ('ROM', 45, 5, 8),
          ('REV', 66, 21, 5),
        ], xp: 28, capstone: true),
      ],
    ),

    // UNIT 9 (B2-Early · 17–21 words · 5 rounds/node)
    CurriculumUnit(
      unitNumber: 9,
      bookId: 'EPH',
      chapterNumber: 4,
      title: 'Depth of the Gospel',
      cefrLabel: 'B2-Early · 17–21 words',
      accentHex: 0xFF9A5B7A,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        _node('u09_n01', 9, 1, 'Kindness & Forgiveness', 5, [
          ('EPH', 49, 4, 32),
          ('JAS', 59, 1, 19),
          ('MAT', 40, 11, 29),
        ], xp: 26),
        _node('u09_n02', 9, 2, 'Peace Beyond Understanding', 5, [
          ('PHP', 50, 4, 6),
          ('PHP', 50, 4, 7),
          ('MAT', 40, 5, 16),
        ], xp: 26),
        _node('u09_n03', 9, 3, 'The Way & The Truth', 5, [
          ('JHN', 43, 14, 6),
          ('JHN', 43, 13, 34),
          ('ROM', 45, 8, 28),
        ], xp: 26),
        _node('u09_n04', 9, 4, 'Light of the World', 5, [
          ('JHN', 43, 8, 12),
          ('JHN', 43, 16, 33),
          ('ROM', 45, 15, 13),
        ], xp: 30, capstone: true),
      ],
    ),

    // UNIT 10 (B2 · 21–26 words · 5 rounds/node)
    CurriculumUnit(
      unitNumber: 10,
      bookId: 'JHN',
      chapterNumber: 3,
      title: 'Mastery & Unshakable Hope',
      cefrLabel: 'B2 · 21–26 words',
      accentHex: 0xFF4F6D9A,
      mascot: BiblicalCharacterId.david,
      lessons: [
        _node('u10_n01', 10, 1, 'Heart of the Gospel', 5, [
          ('JHN', 43, 3, 16),
          ('JER', 24, 29, 11),
          ('JAS', 59, 1, 5),
        ], xp: 28),
        _node('u10_n02', 10, 2, 'The Vine & Walking Humbly', 5, [
          ('JHN', 43, 15, 5),
          ('MIC', 33, 6, 8),
          ('1JN', 62, 4, 18),
        ], xp: 28),
        _node('u10_n03', 10, 3, 'Wings Like Eagles', 5, [
          ('ROM', 45, 12, 2),
          ('JHN', 43, 14, 27),
          ('ISA', 23, 40, 31),
        ], xp: 28),
        _node('u10_n04', 10, 4, 'Be Strong & Courageous', 5, [
          ('ISA', 23, 41, 10),
          ('JOS', 6, 1, 9),
          ('REV', 66, 21, 4),
        ], xp: 35, capstone: true),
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
