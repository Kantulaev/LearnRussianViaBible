import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/storage/local_bible_index.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';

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
  final int totalRounds;
  final List<CourseVerseRef> verseRefs;
  final int xpReward;
  final bool isUnitCapstone;

  String get referencesSummary {
    if (verseRefs.isEmpty) return '$bookId $chapterNumber:$startVerse';
    if (verseRefs.length <= 3) {
      return verseRefs.map((v) => '${v.bookUsfm} ${v.chapter}:${v.verse}').join(' · ');
    }
    return '${verseRefs.first.bookUsfm} ${verseRefs.first.chapter}:${verseRefs.first.verse} · ${verseRefs.length} стихов';
  }
}

@immutable
class CurriculumUnit {
  const CurriculumUnit({
    required this.unitNumber,
    required this.bookId,
    required this.chapterNumber,
    required this.lessons,
    this.title = '',
    this.cefrLabel = 'A0',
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

/// Complete 6-Level (A0–C1), 33-Node, 365-Unique-Verse Progressive Bible Curriculum.
abstract final class LearningCurriculum {
  static CurriculumLesson _node(
    String id,
    int unit,
    int num,
    String title,
    int rounds,
    List<(String, int, int, int)> refs, {
    int xp = 25,
    bool capstone = false,
  }) {
    final first = refs.first;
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
      verseRefs: [
        for (final r in refs)
          CourseVerseRef(bookUsfm: r.$1, bookNumber: r.$2, chapter: r.$3, verse: r.$4),
      ],
      xpReward: xp,
      isUnitCapstone: capstone,
    );
  }

  static final List<CurriculumUnit> units = [
    CurriculumUnit(
      unitNumber: 1,
      bookId: 'JHN',
      chapterNumber: 11,
      title: 'Уровень A0 — Первые слова и микростихи',
      cefrLabel: 'A0 · 2–6 слов',
      accentHex: 0xFF3A82A8,
      mascot: BiblicalCharacterId.lamb,
      lessons: [
        _node('u01_n01', 1, 1, 'Самые короткие стихи (2–3 слова)', 3, [
          ('JHN', 43, 11, 35),
          ('1TH', 52, 5, 16),
          ('1TH', 52, 5, 17),
          ('EXO', 2, 20, 13),
          ('EXO', 2, 20, 14),
          ('EXO', 2, 20, 15),
          ('1TH', 52, 5, 19),
          ('1TH', 52, 5, 20),
          ('LUK', 42, 17, 32),
          ('HEB', 58, 13, 1),
        ], xp: 25),
        _node('u01_n02', 1, 2, 'Простые заповеди и призывы (4–5 слов)', 3, [
          ('JHN', 43, 6, 48),
          ('JHN', 43, 10, 30),
          ('1TH', 52, 5, 21),
          ('1TH', 52, 5, 25),
          ('1TH', 52, 5, 26),
          ('EPH', 49, 4, 27),
          ('JHN', 43, 14, 15),
          ('MAT', 40, 7, 1),
          ('JAS', 59, 4, 10),
          ('PHP', 50, 2, 14),
        ], xp: 25),
        _node('u01_n03', 1, 3, 'Короткие благословения (5–6 слов)', 3, [
          ('1TH', 52, 5, 22),
          ('1CO', 46, 16, 14),
          ('COL', 51, 3, 2),
          ('1JN', 62, 5, 21),
          ('PSA', 19, 150, 6),
          ('JHN', 43, 1, 2),
          ('EPH', 49, 5, 1),
          ('1TI', 54, 6, 6),
          ('NUM', 4, 6, 24),
          ('MAT', 40, 5, 4),
        ], xp: 25),
        _node('u01_n04', 1, 4, 'Первые полные фразы (6–7 слов)', 3, [
          ('GEN', 1, 1, 1),
          ('MAT', 40, 5, 5),
          ('MAT', 40, 5, 7),
          ('MAT', 40, 5, 8),
          ('1CO', 46, 16, 13),
          ('EPH', 49, 2, 9),
          ('1TH', 52, 5, 24),
          ('2TH', 53, 3, 13),
          ('JHN', 43, 15, 17),
          ('MRK', 41, 13, 37),
        ], xp: 25, capstone: true),
      ],
    ),
    CurriculumUnit(
      unitNumber: 2,
      bookId: 'GEN',
      chapterNumber: 1,
      title: 'Уровень A1 — Простые предложения и базовая лексика',
      cefrLabel: 'A1 · 7–9 слов',
      accentHex: 0xFF2F8F6B,
      mascot: BiblicalCharacterId.noah,
      lessons: [
        _node('u02_n01', 2, 1, 'Вера, свет и начало', 3, [
          ('GEN', 1, 1, 3),
          ('GEN', 1, 1, 5),
          ('JHN', 43, 1, 4),
          ('2CO', 47, 5, 7),
          ('PHP', 50, 4, 13),
          ('MRK', 41, 11, 22),
          ('LUK', 42, 18, 27),
          ('JHN', 43, 17, 17),
          ('LUK', 42, 1, 37),
          ('PSA', 19, 150, 1),
          ('PSA', 19, 150, 2),
        ], xp: 30),
        _node('u02_n02', 2, 2, 'Блаженства и радость', 3, [
          ('MAT', 40, 5, 3),
          ('MAT', 40, 5, 6),
          ('MAT', 40, 5, 9),
          ('PHP', 50, 4, 4),
          ('ROM', 45, 12, 15),
          ('ROM', 45, 12, 14),
          ('ROM', 45, 12, 11),
          ('ROM', 45, 12, 12),
          ('ROM', 45, 12, 21),
          ('MAT', 40, 11, 30),
          ('LUK', 42, 6, 36),
        ], xp: 30),
        _node('u02_n03', 2, 3, 'Семья, дом и простые советы', 3, [
          ('MAT', 40, 6, 11),
          ('MAT', 40, 6, 21),
          ('1JN', 62, 4, 19),
          ('HEB', 58, 13, 8),
          ('1PE', 60, 1, 16),
          ('1PE', 60, 2, 17),
          ('1PE', 60, 4, 9),
          ('JUD', 65, 1, 2),
          ('JAS', 59, 1, 20),
          ('1TI', 54, 6, 8),
          ('1CO', 46, 15, 33),
        ], xp: 30),
        _node('u02_n04', 2, 4, 'Мир, время и доверие', 3, [
          ('ECC', 21, 3, 1),
          ('ECC', 21, 3, 2),
          ('ECC', 21, 3, 3),
          ('ECC', 21, 3, 4),
          ('ECC', 21, 3, 6),
          ('ECC', 21, 3, 7),
          ('ECC', 21, 3, 8),
          ('EXO', 2, 14, 14),
          ('DEU', 5, 6, 4),
          ('LAM', 25, 3, 23),
          ('LAM', 25, 3, 24),
        ], xp: 30),
        _node('u02_n05', 2, 5, 'Короткие наставления апостолов', 3, [
          ('PHP', 50, 1, 21),
          ('PHP', 50, 4, 5),
          ('COL', 51, 1, 17),
          ('COL', 51, 3, 18),
          ('COL', 51, 4, 2),
          ('EPH', 49, 6, 10),
          ('1TH', 52, 5, 28),
          ('TIT', 56, 2, 11),
          ('JAS', 59, 4, 7),
          ('JHN', 43, 8, 32),
          ('1CO', 46, 15, 57),
        ], xp: 30),
        _node('u02_n06', 2, 6, 'Первые короткие Притчи', 3, [
          ('PRO', 20, 1, 7),
          ('PRO', 20, 10, 12),
          ('PRO', 20, 11, 2),
          ('PRO', 20, 13, 3),
          ('PRO', 20, 15, 1),
          ('PRO', 20, 15, 13),
          ('PRO', 20, 16, 3),
          ('PRO', 20, 16, 9),
          ('PRO', 20, 16, 18),
          ('PRO', 20, 27, 17),
        ], xp: 30, capstone: true),
      ],
    ),
    CurriculumUnit(
      unitNumber: 3,
      bookId: 'JHN',
      chapterNumber: 1,
      title: 'Уровень A2 — Разговорные фразы и притчи',
      cefrLabel: 'A2 · 9–13 слов',
      accentHex: 0xFFD9822B,
      mascot: BiblicalCharacterId.david,
      lessons: [
        _node('u03_n01', 3, 1, 'Свет, жизнь и слова Иисуса', 4, [
          ('JHN', 43, 1, 1),
          ('JHN', 43, 1, 5),
          ('JHN', 43, 6, 47),
          ('JHN', 43, 10, 11),
          ('JHN', 43, 10, 14),
          ('JHN', 43, 14, 1),
          ('JHN', 43, 15, 12),
          ('JHN', 43, 15, 14),
          ('MAT', 40, 5, 14),
          ('MAT', 40, 11, 28),
          ('MRK', 41, 4, 9),
          ('MRK', 41, 9, 23),
        ], xp: 35),
        _node('u03_n02', 3, 2, 'Забота, покой и ободрение', 4, [
          ('1PE', 60, 5, 7),
          ('1PE', 60, 5, 6),
          ('LAM', 25, 3, 22),
          ('LAM', 25, 3, 25),
          ('LAM', 25, 3, 26),
          ('LAM', 25, 3, 27),
          ('ISA', 23, 40, 8),
          ('ISA', 23, 40, 29),
          ('ISA', 23, 26, 4),
          ('ISA', 23, 12, 2),
          ('NUM', 4, 6, 25),
          ('NUM', 4, 6, 26),
        ], xp: 35),
        _node('u03_n03', 3, 3, 'Любовь и общение с людьми', 4, [
          ('1CO', 46, 13, 4),
          ('1CO', 46, 13, 5),
          ('1CO', 46, 13, 6),
          ('1CO', 46, 13, 7),
          ('1CO', 46, 13, 13),
          ('1JN', 62, 4, 8),
          ('1JN', 62, 3, 18),
          ('1JN', 62, 4, 11),
          ('COL', 51, 3, 14),
          ('COL', 51, 3, 19),
          ('ROM', 45, 12, 9),
          ('ROM', 45, 13, 10),
        ], xp: 35),
        _node('u03_n04', 3, 4, 'Практическая мудрость Притч', 4, [
          ('PRO', 20, 3, 5),
          ('PRO', 20, 3, 6),
          ('PRO', 20, 3, 7),
          ('PRO', 20, 4, 23),
          ('PRO', 20, 9, 10),
          ('PRO', 20, 10, 4),
          ('PRO', 20, 10, 9),
          ('PRO', 20, 10, 22),
          ('PRO', 20, 12, 25),
          ('PRO', 20, 14, 30),
          ('PRO', 20, 15, 3),
          ('PRO', 20, 15, 17),
        ], xp: 35),
        _node('u03_n05', 3, 5, 'Дружба, речь и характер (Притчи)', 4, [
          ('PRO', 20, 15, 18),
          ('PRO', 20, 15, 33),
          ('PRO', 20, 16, 24),
          ('PRO', 20, 17, 17),
          ('PRO', 20, 17, 22),
          ('PRO', 20, 18, 10),
          ('PRO', 20, 18, 21),
          ('PRO', 20, 19, 11),
          ('PRO', 20, 19, 21),
          ('PRO', 20, 21, 23),
          ('PRO', 20, 22, 1),
          ('PRO', 20, 27, 1),
        ], xp: 35),
        _node('u03_n06', 3, 6, 'Жизнь в вере и верности', 4, [
          ('HEB', 58, 11, 1),
          ('JAS', 59, 1, 22),
          ('JAS', 59, 2, 17),
          ('JAS', 59, 3, 18),
          ('JAS', 59, 4, 17),
          ('1PE', 60, 3, 11),
          ('GAL', 48, 6, 2),
          ('EPH', 49, 6, 1),
          ('PHP', 50, 2, 4),
          ('2TH', 53, 3, 3),
          ('1CH', 13, 16, 34),
          ('PSA', 19, 1, 6),
        ], xp: 35, capstone: true),
      ],
    ),
    CurriculumUnit(
      unitNumber: 4,
      bookId: 'MAT',
      chapterNumber: 5,
      title: 'Уровень B1 — Повествование и развернутые мысли',
      cefrLabel: 'B1 · 13–18 слов',
      accentHex: 0xFF8265A7,
      mascot: BiblicalCharacterId.peter,
      lessons: [
        _node('u04_n01', 4, 1, 'Нагорная проповедь и притчи Евангелий', 4, [
          ('MAT', 40, 5, 16),
          ('MAT', 40, 6, 33),
          ('MAT', 40, 6, 34),
          ('MAT', 40, 7, 7),
          ('MAT', 40, 7, 12),
          ('MAT', 40, 11, 29),
          ('MAT', 40, 19, 26),
          ('MAT', 40, 22, 37),
          ('MAT', 40, 22, 39),
          ('LUK', 42, 6, 31),
          ('LUK', 42, 6, 38),
          ('LUK', 42, 11, 28),
        ], xp: 40),
        _node('u04_n02', 4, 2, 'Слова надежды из Евангелия от Иоанна', 4, [
          ('JHN', 43, 1, 12),
          ('JHN', 43, 3, 17),
          ('JHN', 43, 4, 24),
          ('JHN', 43, 8, 12),
          ('JHN', 43, 10, 27),
          ('JHN', 43, 13, 34),
          ('JHN', 43, 13, 35),
          ('JHN', 43, 14, 6),
          ('JHN', 43, 15, 9),
          ('JHN', 43, 16, 33),
          ('ACT', 44, 16, 31),
          ('MRK', 41, 10, 45),
        ], xp: 40),
        _node('u04_n03', 4, 3, 'Характер, труд и прощение (Послания)', 4, [
          ('GAL', 48, 5, 22),
          ('GAL', 48, 5, 23),
          ('GAL', 48, 6, 7),
          ('GAL', 48, 6, 9),
          ('EPH', 49, 2, 8),
          ('EPH', 49, 4, 26),
          ('EPH', 49, 4, 32),
          ('PHP', 50, 2, 3),
          ('PHP', 50, 4, 6),
          ('PHP', 50, 4, 7),
          ('COL', 51, 3, 23),
          ('COL', 51, 4, 6),
        ], xp: 40),
        _node('u04_n04', 4, 4, 'Стойкость и любовь на деле', 4, [
          ('ROM', 45, 5, 8),
          ('ROM', 45, 8, 28),
          ('ROM', 45, 8, 31),
          ('ROM', 45, 12, 10),
          ('ROM', 45, 12, 18),
          ('1CO', 46, 10, 31),
          ('2TI', 55, 1, 7),
          ('HEB', 58, 12, 14),
          ('HEB', 58, 13, 2),
          ('HEB', 58, 13, 16),
          ('1PE', 60, 4, 8),
          ('1JN', 62, 2, 6),
        ], xp: 40),
        _node('u04_n05', 4, 5, 'Мудрость и глубина Ветхого Завета', 4, [
          ('GEN', 1, 1, 4),
          ('GEN', 1, 1, 27),
          ('GEN', 1, 1, 31),
          ('EXO', 2, 33, 14),
          ('DEU', 5, 6, 5),
          ('DEU', 5, 31, 8),
          ('NEH', 16, 8, 10),
          ('JOB', 18, 28, 28),
          ('JOB', 18, 42, 2),
          ('ECC', 21, 4, 9),
          ('ECC', 21, 4, 10),
          ('ECC', 21, 7, 8),
        ], xp: 40),
        _node('u04_n06', 4, 6, 'Пророки: свет, мир и обновление', 4, [
          ('ISA', 23, 26, 3),
          ('ISA', 23, 30, 15),
          ('ISA', 23, 41, 13),
          ('ISA', 23, 55, 6),
          ('ISA', 23, 55, 8),
          ('ISA', 23, 60, 1),
          ('JER', 24, 17, 7),
          ('JER', 24, 29, 12),
          ('JER', 24, 29, 13),
          ('JER', 24, 31, 3),
          ('JER', 24, 33, 3),
          ('REV', 66, 21, 5),
        ], xp: 40, capstone: true),
      ],
    ),
    CurriculumUnit(
      unitNumber: 5,
      bookId: 'JHN',
      chapterNumber: 3,
      title: 'Уровень B2 — Богатая грамматика и метафоры',
      cefrLabel: 'B2 · 18–24 слова',
      accentHex: 0xFFEC4899,
      mascot: BiblicalCharacterId.esther,
      lessons: [
        _node('u05_n01', 5, 1, 'Сердце Евангелия и жизнь во Христе', 5, [
          ('JHN', 43, 3, 16),
          ('JHN', 43, 14, 27),
          ('JHN', 43, 15, 5),
          ('JHN', 43, 1, 14),
          ('MAT', 40, 6, 26),
          ('MAT', 40, 28, 20),
          ('LUK', 42, 6, 37),
          ('MRK', 41, 10, 27),
          ('ACT', 44, 1, 8),
          ('ACT', 44, 20, 35),
          ('REV', 66, 3, 20),
        ], xp: 45),
        _node('u05_n02', 5, 2, 'Обновление ума и внутренняя сила', 5, [
          ('ROM', 45, 12, 2),
          ('ROM', 45, 15, 13),
          ('ROM', 45, 8, 1),
          ('ROM', 45, 8, 18),
          ('1CO', 46, 13, 1),
          ('1CO', 46, 13, 8),
          ('2CO', 47, 5, 17),
          ('2CO', 47, 9, 7),
          ('2CO', 47, 12, 9),
          ('GAL', 48, 2, 20),
          ('EPH', 49, 2, 10),
        ], xp: 45),
        _node('u05_n03', 5, 3, 'Зрелость, мудрость и речь', 5, [
          ('EPH', 49, 4, 29),
          ('PHP', 50, 1, 6),
          ('PHP', 50, 4, 8),
          ('PHP', 50, 4, 19),
          ('COL', 51, 3, 12),
          ('COL', 51, 3, 13),
          ('COL', 51, 3, 15),
          ('COL', 51, 3, 17),
          ('JAS', 59, 1, 5),
          ('JAS', 59, 1, 17),
          ('JAS', 59, 1, 19),
        ], xp: 45),
        _node('u05_n04', 5, 4, 'Испытания, надежда и верность', 5, [
          ('JAS', 59, 1, 12),
          ('JAS', 59, 3, 17),
          ('JAS', 59, 4, 8),
          ('1PE', 60, 1, 25),
          ('1PE', 60, 3, 8),
          ('1PE', 60, 5, 8),
          ('1JN', 62, 1, 9),
          ('1JN', 62, 3, 1),
          ('1JN', 62, 4, 18),
          ('3JN', 64, 1, 4),
          ('HEB', 58, 4, 16),
        ], xp: 45),
        _node('u05_n05', 5, 5, 'Поэзия и образы Притч', 5, [
          ('PRO', 20, 3, 3),
          ('PRO', 20, 3, 13),
          ('PRO', 20, 4, 18),
          ('PRO', 20, 11, 25),
          ('PRO', 20, 12, 18),
          ('PRO', 20, 14, 29),
          ('PRO', 20, 16, 32),
          ('PRO', 20, 22, 6),
          ('PRO', 20, 25, 11),
          ('PRO', 20, 29, 25),
          ('PRO', 20, 31, 30),
        ], xp: 45),
        _node('u05_n06', 5, 6, 'Великие обетования Ветхого Завета', 5, [
          ('GEN', 1, 50, 20),
          ('EXO', 2, 15, 2),
          ('DEU', 5, 31, 6),
          ('JOS', 6, 1, 9),
          ('RUT', 8, 1, 16),
          ('JER', 24, 29, 11),
          ('ISA', 23, 40, 31),
          ('ISA', 23, 41, 10),
          ('MIC', 33, 6, 8),
          ('ZEP', 36, 3, 17),
          ('REV', 66, 21, 4),
        ], xp: 45, capstone: true),
      ],
    ),
    CurriculumUnit(
      unitNumber: 6,
      bookId: 'ROM',
      chapterNumber: 8,
      title: 'Уровень C1 — Мастерство и поэтика Писания',
      cefrLabel: 'C1 · 24+ слова',
      accentHex: 0xFF4F46E5,
      mascot: BiblicalCharacterId.shepherd,
      lessons: [
        _node('u06_n01', 6, 1, 'Великие гимны и богословие Посланий', 5, [
          ('ROM', 45, 8, 38),
          ('ROM', 45, 8, 39),
          ('ROM', 45, 11, 33),
          ('ROM', 45, 12, 1),
          ('1CO', 46, 2, 9),
          ('1CO', 46, 10, 13),
          ('2CO', 47, 4, 17),
          ('2CO', 47, 4, 18),
          ('EPH', 49, 3, 20),
          ('COL', 51, 1, 16),
        ], xp: 55),
        _node('u06_n02', 6, 2, 'Причастия и сложный синтаксис НЗ', 5, [
          ('HEB', 58, 4, 12),
          ('HEB', 58, 11, 6),
          ('HEB', 58, 12, 1),
          ('HEB', 58, 12, 2),
          ('1PE', 60, 2, 9),
          ('2PE', 61, 1, 5),
          ('2PE', 61, 3, 9),
          ('1TI', 54, 4, 12),
          ('2TI', 55, 3, 16),
          ('1JN', 62, 2, 15),
        ], xp: 55),
        _node('u06_n03', 6, 3, 'Возвышенная пророческая поэзия Исаии', 5, [
          ('ISA', 23, 1, 18),
          ('ISA', 23, 40, 28),
          ('ISA', 23, 43, 2),
          ('ISA', 23, 43, 19),
          ('ISA', 23, 46, 4),
          ('ISA', 23, 53, 5),
          ('ISA', 23, 54, 10),
          ('ISA', 23, 55, 9),
          ('ISA', 23, 55, 11),
          ('ISA', 23, 58, 11),
        ], xp: 55),
        _node('u06_n04', 6, 4, 'Глубокие образы пророков и Писаний', 5, [
          ('JER', 24, 17, 8),
          ('JER', 24, 32, 17),
          ('EZK', 26, 36, 26),
          ('DAN', 27, 2, 20),
          ('DAN', 27, 2, 21),
          ('MIC', 33, 7, 18),
          ('HAB', 35, 3, 18),
          ('HAB', 35, 3, 19),
          ('NAM', 34, 1, 7),
          ('MAL', 39, 3, 10),
        ], xp: 55),
        _node('u06_n05', 6, 5, 'Классические развернутые стихи Библии', 5, [
          ('GEN', 1, 28, 15),
          ('EXO', 2, 34, 6),
          ('DEU', 5, 7, 9),
          ('JOS', 6, 1, 8),
          ('JOS', 6, 24, 15),
          ('PSA', 19, 1, 1),
          ('PSA', 19, 1, 3),
          ('ECC', 21, 3, 11),
          ('ECC', 21, 12, 13),
          ('JOB', 18, 19, 25),
        ], xp: 55, capstone: true),
      ],
    ),
  ];

  static List<CurriculumLesson> get flatLessons =>
      [for (final unit in units) ...unit.lessons];

  static CurriculumLesson? findLesson(String id) {
    for (final l in flatLessons) {
      if (l.id == id) return l;
    }
    return null;
  }
}
