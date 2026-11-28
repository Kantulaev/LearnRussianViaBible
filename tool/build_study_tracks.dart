import 'dart:convert';
import 'dart:io';

/// Pure-Dart CLI tool generating the clean 7-Unit, 21-Lesson gradual
/// `assets/data/study_tracks.json` matching the A0 -> B2 Scripture Learning Path.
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
        'verseRefs': refs,
        'keyVocabulary': <String>[],
      };

  final tracks = [
    {
      'id': 'track_a1',
      'cefrLevel': 'A1',
      'title': 'Foundations & Tiny Verses',
      'subtitle': '2–9 word micro-verses, simple calls & beatitudes',
      'description':
          'Ultra-gradual start: master 2–4 word Bible gems before flowing into 5–9 word rhythmic verses.',
      'accentColorHex': '#0EA5E9',
      'estimatedHours': 4,
      'units': [
        {
          'id': 'u1',
          'title': 'First Words & Tiny Verses',
          'subtitle': 'Level A0 · 2 to 4 words',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 11,
          'grammarFocus': 'Short imperatives, negation (Не...) & 2-word classics',
          'lessons': [
            lesson('u1_l1', 'Two-Word Classics', 'JHN', 43, 11, 35, 35, [
              ref('JHN', 43, 11, 35),
              ref('1TH', 52, 5, 16),
              ref('1TH', 52, 5, 17),
              ref('HEB', 58, 13, 1),
            ]),
            lesson('u1_l2', 'Simple "Do Not..." (Не...)', 'EXO', 2, 20, 13, 15, [
              ref('EXO', 2, 20, 13),
              ref('EXO', 2, 20, 14),
              ref('EXO', 2, 20, 15),
              ref('1TH', 52, 5, 19),
            ]),
            lesson('u1_l3', 'Short Calls (3–4 words)', '1TH', 52, 5, 20, 25, [
              ref('1TH', 52, 5, 20),
              ref('1TH', 52, 5, 21),
              ref('1TH', 52, 5, 25),
              ref('LUK', 42, 17, 32),
            ]),
          ],
        },
        {
          'id': 'u2',
          'title': 'Light, Beginnings & Blessings',
          'subtitle': 'Level A1-Early · 5 to 7 words',
          'bookUsfm': 'GEN',
          'bookNumber': 1,
          'chapter': 1,
          'grammarFocus': 'Nominative adjectives & short Beatitudes',
          'lessons': [
            lesson('u2_l1', 'In the Beginning', 'GEN', 1, 1, 1, 1, [
              ref('GEN', 1, 1, 1),
              ref('JHN', 43, 1, 2),
              ref('PSA', 19, 150, 6),
              ref('1CO', 46, 16, 14),
            ]),
            lesson('u2_l2', 'Short Beatitudes', 'MAT', 40, 5, 4, 8, [
              ref('MAT', 40, 5, 4),
              ref('MAT', 40, 5, 5),
              ref('MAT', 40, 5, 7),
              ref('MAT', 40, 5, 8),
            ]),
            lesson('u2_l3', 'Daily Strength', 'PHP', 50, 4, 13, 13, [
              ref('PHP', 50, 4, 13),
              ref('COL', 51, 3, 2),
              ref('1CO', 46, 16, 13),
              ref('1JN', 62, 5, 21),
            ]),
          ],
        },
        {
          'id': 'u3',
          'title': 'Faith, Joy & Peace',
          'subtitle': 'Level A1 · 7 to 9 words',
          'bookUsfm': 'ROM',
          'bookNumber': 45,
          'chapter': 12,
          'grammarFocus': 'Instrumental case & contrast conjunctions (а / но)',
          'lessons': [
            lesson('u3_l1', 'Walking in Faith', '2CO', 47, 5, 7, 7, [
              ref('2CO', 47, 5, 7),
              ref('ROM', 45, 12, 15),
              ref('ROM', 45, 12, 21),
              ref('JHN', 43, 8, 32),
            ]),
            lesson('u3_l2', 'Let There Be Light', 'GEN', 1, 1, 3, 3, [
              ref('GEN', 1, 1, 3),
              ref('PHP', 50, 4, 4),
              ref('JHN', 43, 1, 4),
              ref('LUK', 42, 6, 36),
            ]),
            lesson('u3_l3', 'Heart & Treasure', 'MAT', 40, 6, 21, 21, [
              ref('MAT', 40, 6, 21),
              ref('MAT', 40, 5, 3),
              ref('MAT', 40, 5, 9),
              ref('1JN', 62, 4, 19),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_a2',
      'cefrLevel': 'A2',
      'title': 'Wisdom, Way & Love',
      'subtitle': '8–13 word rhythmic proverbs & Gospel declarations',
      'description':
          'Read connected Scripture clauses naturally with comma awareness.',
      'accentColorHex': '#F59E0B',
      'estimatedHours': 5,
      'units': [
        {
          'id': 'u4',
          'title': 'Time, Words & Kindness',
          'subtitle': 'Level A2-Early · 8 to 11 words',
          'bookUsfm': 'ECC',
          'bookNumber': 21,
          'chapter': 3,
          'grammarFocus': 'Infinitive pairs & proverbial contrasts',
          'lessons': [
            lesson('u4_l1', 'A Time for Everything', 'ECC', 21, 3, 1, 4, [
              ref('ECC', 21, 3, 1),
              ref('ECC', 21, 3, 2),
              ref('ECC', 21, 3, 4),
              ref('HEB', 58, 13, 8),
            ]),
            lesson('u4_l2', 'Gentle Answers', 'PRO', 20, 15, 1, 1, [
              ref('PRO', 20, 10, 12),
              ref('PRO', 20, 15, 1),
              ref('PRO', 20, 17, 22),
              ref('JHN', 43, 1, 5),
            ]),
            lesson('u4_l3', 'Living in Harmony', 'ROM', 45, 12, 9, 12, [
              ref('ROM', 45, 12, 9),
              ref('ROM', 45, 12, 12),
              ref('EPH', 49, 6, 1),
              ref('1PE', 60, 5, 7),
            ]),
          ],
        },
        {
          'id': 'u5',
          'title': 'The Way, Truth & Love',
          'subtitle': 'Level A2 · 10 to 13 words',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 14,
          'grammarFocus': 'Dashes in nominal predicates & imperative sequences',
          'lessons': [
            lesson('u5_l1', 'The Word & The Shepherd', 'JHN', 43, 1, 1, 1, [
              ref('JHN', 43, 1, 1),
              ref('MAT', 40, 5, 14),
              ref('JHN', 43, 10, 11),
            ]),
            lesson('u5_l2', 'Love in Action', '1JN', 62, 4, 8, 8, [
              ref('1JN', 62, 4, 8),
              ref('1JN', 62, 3, 18),
              ref('LUK', 42, 6, 31),
              ref('1CO', 46, 13, 13),
            ]),
            lesson('u5_l3', 'Ask, Seek, Knock', 'MAT', 40, 7, 7, 7, [
              ref('JHN', 43, 14, 6),
              ref('MAT', 40, 7, 7),
              ref('GAL', 48, 6, 2),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_b1',
      'cefrLevel': 'B1',
      'title': 'Trust, Peace & Forgiveness',
      'subtitle': '12–16 word Epistles & Proverbs',
      'description':
          'Master multi-clause Pauline encouragement and Fruit of the Spirit vocabulary.',
      'accentColorHex': '#F97316',
      'estimatedHours': 5,
      'units': [
        {
          'id': 'u6',
          'title': 'Trust, Peace & Forgiveness',
          'subtitle': 'Level B1 · 12 to 16 words',
          'bookUsfm': 'PRO',
          'bookNumber': 20,
          'chapter': 3,
          'grammarFocus': 'Participles & compound clause punctuation',
          'lessons': [
            lesson('u6_l1', 'Trust & Friendship', 'PRO', 20, 3, 5, 6, [
              ref('PRO', 20, 3, 5),
              ref('PRO', 20, 3, 6),
              ref('PRO', 20, 17, 17),
            ]),
            lesson('u6_l2', 'Rest & Forgiveness', 'MAT', 40, 11, 28, 28, [
              ref('MAT', 40, 11, 28),
              ref('EPH', 49, 4, 32),
              ref('JHN', 43, 14, 27),
            ]),
            lesson('u6_l3', 'Fruit of the Spirit', 'GAL', 48, 5, 22, 22, [
              ref('1CO', 46, 13, 4),
              ref('GAL', 48, 5, 22),
              ref('PHP', 50, 4, 6),
            ]),
          ],
        },
      ],
    },
    {
      'id': 'track_b2',
      'cefrLevel': 'B2',
      'title': 'Deep Wisdom & Unshakable Hope',
      'subtitle': '15–22 word Mastery Verses',
      'description':
          'Read foundational Gospel, Romans, James, and Isaiah passages fluently.',
      'accentColorHex': '#6366F1',
      'estimatedHours': 6,
      'units': [
        {
          'id': 'u7',
          'title': 'Deep Wisdom & Unshakable Hope',
          'subtitle': 'Level B2 · 15 to 22 words',
          'bookUsfm': 'JHN',
          'bookNumber': 43,
          'chapter': 3,
          'grammarFocus': 'Subordinate purpose clauses (чтобы / дабы) & rhetorical flow',
          'lessons': [
            lesson('u7_l1', 'The Heart of the Gospel', 'JHN', 43, 3, 16, 16, [
              ref('JHN', 43, 3, 16),
              ref('JHN', 43, 8, 12),
              ref('JHN', 43, 13, 34),
            ]),
            lesson('u7_l2', 'Listening & Renewal', 'JAS', 59, 1, 5, 19, [
              ref('JAS', 59, 1, 5),
              ref('JAS', 59, 1, 19),
              ref('ROM', 45, 12, 2),
            ]),
            lesson('u7_l3', 'Wings Like Eagles', 'ISA', 23, 40, 31, 31, [
              ref('ROM', 45, 8, 28),
              ref('ROM', 45, 15, 13),
              ref('ISA', 23, 40, 31),
            ]),
          ],
        },
      ],
    },
  ];

  File('assets/data/study_tracks.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({
      'version': '2.0.0',
      'tracks': tracks,
    }),
  );
  stdout.writeln('Updated assets/data/study_tracks.json with 7 Units / 21 Lessons.');
}
