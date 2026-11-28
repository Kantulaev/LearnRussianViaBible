import 'dart:convert';
import 'dart:io';

/// Pure-Dart CLI tool generating the 10-Unit, 40-Node, 120-Verse
/// `assets/data/study_tracks.json` aligned with [LearningCurriculum].
void main() {
  Map<String, dynamic> ref(String usfm, int book, int ch, int v) => {
        'bookUsfm': usfm,
        'bookNumber': book,
        'chapter': ch,
        'verse': v,
      };

  Map<String, dynamic> lesson(
    String id,
    String title,
    String usfm,
    int book,
    int ch,
    int vs,
    int ve,
    int totalRounds,
    List<Map<String, dynamic>> refs,
  ) =>
      {
        'id': id,
        'title': title,
        'bookUsfm': usfm,
        'bookNumber': book,
        'chapter': ch,
        'verseStart': vs,
        'verseEnd': ve,
        'totalRounds': totalRounds,
        'verseRefs': refs,
        'keyVocabulary': <String>[],
      };

  final tracks = [
    {
      'id': 'track_a1',
      'cefrLevel': 'A1',
      'title': 'Foundations & Micro-Verses',
      'subtitle': 'Units 1–3 · 2–8 word classics & Beatitudes',
      'description':
          'Ultra-gradual A0–A1 launch: master 2–4 word Bible gems before stepping into 5–8 word Beatitudes and mercy verses.',
      'accentColorHex': '#3A82A8',
      'estimatedHours': 5,
      'units': [
        {
          'id': 'u01',
          'title': 'First Words & Micro-Verses',
          'subtitle': 'A0 · 2 to 4 words · 3 rounds/node',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 11,
          'grammarFocus': 'Short imperatives, negation (Не...) & 2-word classics',
          'lessons': [
            lesson('u01_n01', 'Two-Word Classics', 'JHN', 43, 11, 35, 35, 3, [
              ref('JHN', 43, 11, 35),
              ref('1TH', 52, 5, 16),
              ref('1TH', 52, 5, 17),
            ]),
            lesson('u01_n02', 'Simple "Do Not..."', 'EXO', 2, 20, 13, 15, 3, [
              ref('EXO', 2, 20, 13),
              ref('EXO', 2, 20, 14),
              ref('EXO', 2, 20, 15),
            ]),
            lesson('u01_n03', 'Short Calls', '1TH', 52, 5, 19, 20, 3, [
              ref('1TH', 52, 5, 19),
              ref('1TH', 52, 5, 20),
              ref('HEB', 58, 13, 1),
            ]),
            lesson('u01_n04', 'Gentle Reminders', '1TH', 52, 5, 22, 25, 3, [
              ref('1TH', 52, 5, 22),
              ref('1TH', 52, 5, 25),
              ref('LUK', 42, 17, 32),
            ]),
          ],
        },
        {
          'id': 'u02',
          'title': 'Light & Beginnings',
          'subtitle': 'A1-Early · 5 to 7 words · 3 rounds/node',
          'bookUsfm': 'GEN',
          'bookNumber': 1,
          'chapter': 1,
          'grammarFocus': 'Nominative adjectives & short Beatitudes',
          'lessons': [
            lesson('u02_n01', 'In the Beginning', 'GEN', 1, 1, 1, 1, 3, [
              ref('GEN', 1, 1, 1),
              ref('JHN', 43, 1, 2),
              ref('PSA', 19, 150, 6),
            ]),
            lesson('u02_n02', 'First Beatitudes', 'MAT', 40, 5, 4, 7, 3, [
              ref('MAT', 40, 5, 4),
              ref('MAT', 40, 5, 5),
              ref('MAT', 40, 5, 7),
            ]),
            lesson('u02_n03', 'Stand Firm in Love', '1CO', 46, 16, 13, 14, 3, [
              ref('1CO', 46, 16, 13),
              ref('1CO', 46, 16, 14),
              ref('COL', 51, 3, 2),
            ]),
            lesson('u02_n04', 'Walking by Faith', '1JN', 62, 5, 21, 21, 3, [
              ref('1JN', 62, 5, 21),
              ref('PHP', 50, 4, 13),
              ref('2CO', 47, 5, 7),
            ]),
          ],
        },
        {
          'id': 'u03',
          'title': 'Joy & Mercy',
          'subtitle': 'A1 · 7 to 8 words · 4 rounds/node',
          'bookUsfm': 'MAT',
          'bookNumber': 40,
          'chapter': 5,
          'grammarFocus': 'Imperative verbs & prepositional phrases',
          'lessons': [
            lesson('u03_n01', 'Pure in Heart', 'MAT', 40, 5, 8, 9, 4, [
              ref('MAT', 40, 5, 8),
              ref('MAT', 40, 5, 3),
              ref('MAT', 40, 5, 9),
            ]),
            lesson('u03_n02', 'Overcome With Good', 'ROM', 45, 12, 15, 21, 4, [
              ref('ROM', 45, 12, 15),
              ref('ROM', 45, 12, 21),
              ref('PHP', 50, 4, 4),
            ]),
            lesson('u03_n03', 'Truth & Gentle Rest', 'JHN', 43, 8, 32, 32, 4, [
              ref('JHN', 43, 8, 32),
              ref('LUK', 42, 6, 36),
              ref('MAT', 40, 11, 30),
            ]),
            lesson('u03_n04', 'New Every Morning', 'LAM', 25, 3, 23, 23, 4, [
              ref('LAM', 25, 3, 23),
              ref('ISA', 23, 40, 29),
              ref('1PE', 60, 2, 17),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_a2',
      'cefrLevel': 'A2',
      'title': 'Wisdom, Light & Devotion',
      'subtitle': 'Units 4–6 · 8–11 word Gospels & Proverbs',
      'description':
          'Build conversational rhythm through Genesis light, Ecclesiastes seasons, Proverbs, and the Good Shepherd.',
      'accentColorHex': '#2F8F6B',
      'estimatedHours': 7,
      'units': [
        {
          'id': 'u04',
          'title': 'Light, Time & Peace',
          'subtitle': 'A1+ · 8 to 10 words · 4 rounds/node',
          'bookUsfm': 'GEN',
          'bookNumber': 1,
          'chapter': 1,
          'grammarFocus': 'Dative nouns & temporal expressions',
          'lessons': [
            lesson('u04_n01', 'Light in the Darkness', 'GEN', 1, 1, 3, 3, 4, [
              ref('GEN', 1, 1, 3),
              ref('JHN', 43, 1, 4),
              ref('JHN', 43, 1, 5),
            ]),
            lesson('u04_n02', 'Where Your Heart Is', 'MAT', 40, 6, 21, 21, 4, [
              ref('MAT', 40, 6, 21),
              ref('1JN', 62, 4, 19),
              ref('EXO', 2, 14, 14),
            ]),
            lesson('u04_n03', 'A Time for Everything', 'ECC', 21, 3, 1, 8, 4, [
              ref('ECC', 21, 3, 1),
              ref('ECC', 21, 3, 4),
              ref('ECC', 21, 3, 8),
            ]),
            lesson('u04_n04', 'Hope & Patience', 'ROM', 45, 12, 9, 12, 4, [
              ref('ROM', 45, 12, 9),
              ref('ROM', 45, 12, 12),
              ref('HEB', 58, 11, 1),
            ]),
          ],
        },
        {
          'id': 'u05',
          'title': 'Wisdom of Proverbs',
          'subtitle': 'A2-Early · 9 to 10 words · 4 rounds/node',
          'bookUsfm': 'PRO',
          'bookNumber': 20,
          'chapter': 15,
          'grammarFocus': 'Parallel contrasts & instrumental case',
          'lessons': [
            lesson('u05_n01', 'A Gentle Answer', 'PRO', 20, 10, 12, 12, 4, [
              ref('PRO', 20, 10, 12),
              ref('PRO', 20, 15, 1),
              ref('PRO', 20, 27, 17),
            ]),
            lesson('u05_n02', 'A Joyful Heart', 'PRO', 20, 17, 22, 22, 4, [
              ref('PRO', 20, 17, 22),
              ref('PRO', 20, 16, 9),
              ref('PRO', 20, 18, 10),
            ]),
            lesson('u05_n03', 'The Word Stands Forever', 'HEB', 58, 13, 8, 8, 4, [
              ref('HEB', 58, 13, 8),
              ref('1CH', 13, 16, 34),
              ref('ISA', 23, 40, 8),
            ]),
            lesson('u05_n04', 'Carrying One Another', 'EPH', 49, 6, 1, 1, 4, [
              ref('EPH', 49, 6, 1),
              ref('GAL', 48, 6, 2),
              ref('PSA', 19, 1, 6),
            ]),
          ],
        },
        {
          'id': 'u06',
          'title': 'The Good Shepherd & Love',
          'subtitle': 'A2 · 10 to 11 words · 4 rounds/node',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 10,
          'grammarFocus': 'Relative pronouns & poetic commas',
          'lessons': [
            lesson('u06_n01', 'City on a Hill', 'JHN', 43, 10, 11, 11, 4, [
              ref('JHN', 43, 10, 11),
              ref('MAT', 40, 5, 14),
              ref('MAT', 40, 11, 28),
            ]),
            lesson('u06_n02', 'Cast Your Cares', '1PE', 60, 5, 7, 7, 4, [
              ref('1PE', 60, 5, 7),
              ref('LAM', 25, 3, 22),
              ref('MRK', 41, 9, 23),
            ]),
            lesson('u06_n03', 'The Song of Love', '1CO', 46, 13, 4, 7, 4, [
              ref('1CO', 46, 13, 4),
              ref('1CO', 46, 13, 5),
              ref('1CO', 46, 13, 7),
            ]),
            lesson('u06_n04', 'Fruit of the Spirit', 'GAL', 48, 5, 22, 22, 4, [
              ref('GAL', 48, 5, 22),
              ref('COL', 51, 3, 14),
              ref('JAS', 59, 1, 22),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_b1',
      'cefrLevel': 'B1',
      'title': 'Path of Trust & Kindness',
      'subtitle': 'Units 7–8 · 11–17 word Epistles & Proverbs',
      'description':
          'Master compound clauses, subordinate conjunctions, and Pauline service vocabulary.',
      'accentColorHex': '#B87D2F',
      'estimatedHours': 6,
      'units': [
        {
          'id': 'u07',
          'title': 'Path of Trust',
          'subtitle': 'B1-Early · 11 to 13 words · 4 rounds/node',
          'bookUsfm': 'PRO',
          'bookNumber': 20,
          'chapter': 3,
          'grammarFocus': 'Imperative purpose & conditional clauses',
          'lessons': [
            lesson('u07_n01', 'Guard Your Heart', 'PRO', 20, 3, 5, 6, 4, [
              ref('PRO', 20, 3, 5),
              ref('PRO', 20, 3, 6),
              ref('PRO', 20, 4, 23),
            ]),
            lesson('u07_n02', 'Ask, Seek, Knock', 'MAT', 40, 7, 7, 7, 4, [
              ref('MAT', 40, 7, 7),
              ref('MAT', 40, 19, 26),
              ref('ISA', 23, 26, 3),
            ]),
            lesson('u07_n03', 'Love in Action', '1JN', 62, 4, 8, 8, 4, [
              ref('1JN', 62, 4, 8),
              ref('1JN', 62, 3, 18),
              ref('1CO', 46, 13, 13),
            ]),
            lesson('u07_n04', 'Word & Spirit', 'JHN', 43, 1, 1, 1, 4, [
              ref('JHN', 43, 1, 1),
              ref('GEN', 1, 1, 4),
              ref('2TI', 55, 1, 7),
            ]),
          ],
        },
        {
          'id': 'u08',
          'title': 'Kindness & Service',
          'subtitle': 'B1 · 13 to 17 words · 5 rounds/node',
          'bookUsfm': 'LUK',
          'bookNumber': 42,
          'chapter': 6,
          'grammarFocus': 'Participles & multi-clause punctuation',
          'lessons': [
            lesson('u08_n01', 'A True Friend', 'PRO', 20, 17, 17, 17, 5, [
              ref('PRO', 20, 17, 17),
              ref('GAL', 48, 6, 9),
              ref('HEB', 58, 12, 14),
            ]),
            lesson('u08_n02', 'The Golden Rule', 'LUK', 42, 6, 31, 31, 5, [
              ref('LUK', 42, 6, 31),
              ref('COL', 51, 3, 23),
              ref('ROM', 45, 8, 31),
            ]),
            lesson('u08_n03', 'Seek First the Kingdom', '1PE', 60, 4, 8, 8, 5, [
              ref('1PE', 60, 4, 8),
              ref('MAT', 40, 6, 33),
              ref('DEU', 5, 6, 5),
            ]),
            lesson('u08_n04', 'Making All Things New', 'JER', 24, 33, 3, 3, 5, [
              ref('JER', 24, 33, 3),
              ref('ROM', 45, 5, 8),
              ref('REV', 66, 21, 5),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_b2',
      'cefrLevel': 'B2',
      'title': 'Depth & Unshakable Hope',
      'subtitle': 'Units 9–10 · 17–26 word Mastery Verses',
      'description':
          'Read foundational Gospel, Romans, Isaiah, and Revelation promises with fluent active recall.',
      'accentColorHex': '#4F6D9A',
      'estimatedHours': 8,
      'units': [
        {
          'id': 'u09',
          'title': 'Depth of the Gospel',
          'subtitle': 'B2-Early · 17 to 21 words · 5 rounds/node',
          'bookUsfm': 'EPH',
          'bookNumber': 49,
          'chapter': 4,
          'grammarFocus': 'Subordinate clauses (чтобы / ибо) & balanced syntax',
          'lessons': [
            lesson('u09_n01', 'Kindness & Forgiveness', 'EPH', 49, 4, 32, 32, 5, [
              ref('EPH', 49, 4, 32),
              ref('JAS', 59, 1, 19),
              ref('MAT', 40, 11, 29),
            ]),
            lesson('u09_n02', 'Peace Beyond Understanding', 'PHP', 50, 4, 6, 7, 5, [
              ref('PHP', 50, 4, 6),
              ref('PHP', 50, 4, 7),
              ref('MAT', 40, 5, 16),
            ]),
            lesson('u09_n03', 'The Way & The Truth', 'JHN', 43, 14, 6, 6, 5, [
              ref('JHN', 43, 14, 6),
              ref('JHN', 43, 13, 34),
              ref('ROM', 45, 8, 28),
            ]),
            lesson('u09_n04', 'Light of the World', 'JHN', 43, 8, 12, 12, 5, [
              ref('JHN', 43, 8, 12),
              ref('JHN', 43, 16, 33),
              ref('ROM', 45, 15, 13),
            ]),
          ],
        },
        {
          'id': 'u10',
          'title': 'Mastery & Unshakable Hope',
          'subtitle': 'B2 · 21 to 26 words · 5 rounds/node',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 3,
          'grammarFocus': 'Full rhetorical flow, memory recall & listening mastery',
          'lessons': [
            lesson('u10_n01', 'Heart of the Gospel', 'JHN', 43, 3, 16, 16, 5, [
              ref('JHN', 43, 3, 16),
              ref('JER', 24, 29, 11),
              ref('JAS', 59, 1, 5),
            ]),
            lesson('u10_n02', 'The Vine & Walking Humbly', 'JHN', 43, 15, 5, 5, 5, [
              ref('JHN', 43, 15, 5),
              ref('MIC', 33, 6, 8),
              ref('1JN', 62, 4, 18),
            ]),
            lesson('u10_n03', 'Wings Like Eagles', 'ROM', 45, 12, 2, 2, 5, [
              ref('ROM', 45, 12, 2),
              ref('JHN', 43, 14, 27),
              ref('ISA', 23, 40, 31),
            ]),
            lesson('u10_n04', 'Be Strong & Courageous', 'ISA', 23, 41, 10, 10, 5, [
              ref('ISA', 23, 41, 10),
              ref('JOS', 6, 1, 9),
              ref('REV', 66, 21, 4),
            ]),
          ],
        },
      ],
    },
  ];

  File('assets/data/study_tracks.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({
      'version': '3.0.0',
      'tracks': tracks,
    }),
  );
  stdout.writeln(
    'Updated assets/data/study_tracks.json with 10 Units / 40 Nodes / 120 Verses.',
  );
}
