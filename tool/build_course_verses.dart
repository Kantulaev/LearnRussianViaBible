import 'dart:convert';
import 'dart:io';

/// Pure-Dart CLI tool to pre-bundle the exact 75 curated BTI (Russian) and BSB
/// (English) course verses into `assets/data/course_verses_bilingual.json` so
/// the entire 7-Unit, 21-Lesson Learning Path runs 100% offline in < 1 ms.
Future<void> main() async {
  const refs = <({String usfm, int book, int ch, int v})>[
    // Unit 1
    (usfm: 'JHN', book: 43, ch: 11, v: 35),
    (usfm: '1TH', book: 52, ch: 5, v: 16),
    (usfm: '1TH', book: 52, ch: 5, v: 17),
    (usfm: 'HEB', book: 58, ch: 13, v: 1),
    (usfm: 'EXO', book: 2, ch: 20, v: 13),
    (usfm: 'EXO', book: 2, ch: 20, v: 14),
    (usfm: 'EXO', book: 2, ch: 20, v: 15),
    (usfm: '1TH', book: 52, ch: 5, v: 19),
    (usfm: '1TH', book: 52, ch: 5, v: 20),
    (usfm: '1TH', book: 52, ch: 5, v: 21),
    (usfm: '1TH', book: 52, ch: 5, v: 25),
    (usfm: 'LUK', book: 42, ch: 17, v: 32),
    // Unit 2
    (usfm: 'GEN', book: 1, ch: 1, v: 1),
    (usfm: 'JHN', book: 43, ch: 1, v: 2),
    (usfm: 'PSA', book: 19, ch: 150, v: 6),
    (usfm: '1CO', book: 46, ch: 16, v: 14),
    (usfm: 'MAT', book: 40, ch: 5, v: 4),
    (usfm: 'MAT', book: 40, ch: 5, v: 5),
    (usfm: 'MAT', book: 40, ch: 5, v: 7),
    (usfm: 'MAT', book: 40, ch: 5, v: 8),
    (usfm: 'PHP', book: 50, ch: 4, v: 13),
    (usfm: 'COL', book: 51, ch: 3, v: 2),
    (usfm: '1CO', book: 46, ch: 16, v: 13),
    (usfm: '1JN', book: 62, ch: 5, v: 21),
    // Unit 3
    (usfm: '2CO', book: 47, ch: 5, v: 7),
    (usfm: 'ROM', book: 45, ch: 12, v: 15),
    (usfm: 'ROM', book: 45, ch: 12, v: 21),
    (usfm: 'JHN', book: 43, ch: 8, v: 32),
    (usfm: 'GEN', book: 1, ch: 1, v: 3),
    (usfm: 'PHP', book: 50, ch: 4, v: 4),
    (usfm: 'JHN', book: 43, ch: 1, v: 4),
    (usfm: 'LUK', book: 42, ch: 6, v: 36),
    (usfm: 'MAT', book: 40, ch: 6, v: 21),
    (usfm: 'MAT', book: 40, ch: 5, v: 3),
    (usfm: 'MAT', book: 40, ch: 5, v: 9),
    (usfm: '1JN', book: 62, ch: 4, v: 19),
    // Unit 4
    (usfm: 'ECC', book: 21, ch: 3, v: 1),
    (usfm: 'ECC', book: 21, ch: 3, v: 2),
    (usfm: 'ECC', book: 21, ch: 3, v: 4),
    (usfm: 'HEB', book: 58, ch: 13, v: 8),
    (usfm: 'PRO', book: 20, ch: 10, v: 12),
    (usfm: 'PRO', book: 20, ch: 15, v: 1),
    (usfm: 'PRO', book: 20, ch: 17, v: 22),
    (usfm: 'JHN', book: 43, ch: 1, v: 5),
    (usfm: 'ROM', book: 45, ch: 12, v: 9),
    (usfm: 'ROM', book: 45, ch: 12, v: 12),
    (usfm: 'EPH', book: 49, ch: 6, v: 1),
    (usfm: '1PE', book: 60, ch: 5, v: 7),
    // Unit 5
    (usfm: 'JHN', book: 43, ch: 1, v: 1),
    (usfm: 'MAT', book: 40, ch: 5, v: 14),
    (usfm: 'JHN', book: 43, ch: 10, v: 11),
    (usfm: '1JN', book: 62, ch: 4, v: 8),
    (usfm: '1JN', book: 62, ch: 3, v: 18),
    (usfm: 'LUK', book: 42, ch: 6, v: 31),
    (usfm: '1CO', book: 46, ch: 13, v: 13),
    (usfm: 'JHN', book: 43, ch: 14, v: 6),
    (usfm: 'MAT', book: 40, ch: 7, v: 7),
    (usfm: 'GAL', book: 48, ch: 6, v: 2),
    // Unit 6
    (usfm: 'PRO', book: 20, ch: 3, v: 5),
    (usfm: 'PRO', book: 20, ch: 3, v: 6),
    (usfm: 'PRO', book: 20, ch: 17, v: 17),
    (usfm: 'MAT', book: 40, ch: 11, v: 28),
    (usfm: 'EPH', book: 49, ch: 4, v: 32),
    (usfm: 'JHN', book: 43, ch: 14, v: 27),
    (usfm: '1CO', book: 46, ch: 13, v: 4),
    (usfm: 'GAL', book: 48, ch: 5, v: 22),
    (usfm: 'PHP', book: 50, ch: 4, v: 6),
    // Unit 7
    (usfm: 'JHN', book: 43, ch: 3, v: 16),
    (usfm: 'JHN', book: 43, ch: 8, v: 12),
    (usfm: 'JHN', book: 43, ch: 13, v: 34),
    (usfm: 'JAS', book: 59, ch: 1, v: 5),
    (usfm: 'JAS', book: 59, ch: 1, v: 19),
    (usfm: 'ROM', book: 45, ch: 12, v: 2),
    (usfm: 'ROM', book: 45, ch: 8, v: 28),
    (usfm: 'ROM', book: 45, ch: 15, v: 13),
    (usfm: 'ISA', book: 23, ch: 40, v: 31),
  ];

  final client = HttpClient();
  final out = <Map<String, dynamic>>[];

  Future<String> fetchOne(String tr, int book, int ch, int v) async {
    final uri = Uri.parse('https://bolls.life/get-verse/$tr/$book/$ch/$v/');
    final req = await client.getUrl(uri);
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return _sanitize((decoded['text'] ?? '').toString());
    }
    return '';
  }

  for (var i = 0; i < refs.length; i++) {
    final r = refs[i];
    final ru = await fetchOne('BTI', r.book, r.ch, r.v);
    final en = await fetchOne('BSB', r.book, r.ch, r.v);
    out.add({
      'usfm': r.usfm,
      'book': r.book,
      'chapter': r.ch,
      'verse': r.v,
      'ru': ru,
      'en': en,
    });
    stdout.writeln('[${i + 1}/${refs.length}] ${r.usfm} ${r.ch}:${r.v} -> $ru');
  }
  client.close();

  final file = File('assets/data/course_verses_bilingual.json');
  await file.writeAsString(jsonEncode({'verses': out}));
  stdout.writeln('Wrote ${out.length} verses to ${file.path} (${await file.length()} bytes).');
}

String _sanitize(String raw) {
  return raw
      .replaceAll(RegExp(r'<S>[^<]*</S>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&laquo;', '«')
      .replaceAll('&raquo;', '»')
      .replaceAll('&mdash;', '—')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
