import 'dart:convert';
import 'dart:io';

/// Pure-Dart CLI tool bundling all 120 curated BTI (Russian) and BSB (English)
/// verses for the 10-Unit, 40-Node progressive course into
/// `assets/data/course_verses_bilingual.json` for instant <1 ms offline lookup.
Future<void> main() async {
  const refs = <({String usfm, int book, int ch, int v})>[
    // UNIT 1
    (usfm: 'JHN', book: 43, ch: 11, v: 35),
    (usfm: '1TH', book: 52, ch: 5, v: 16),
    (usfm: '1TH', book: 52, ch: 5, v: 17),
    (usfm: 'EXO', book: 2, ch: 20, v: 13),
    (usfm: 'EXO', book: 2, ch: 20, v: 14),
    (usfm: 'EXO', book: 2, ch: 20, v: 15),
    (usfm: '1TH', book: 52, ch: 5, v: 19),
    (usfm: '1TH', book: 52, ch: 5, v: 20),
    (usfm: 'HEB', book: 58, ch: 13, v: 1),
    (usfm: '1TH', book: 52, ch: 5, v: 22),
    (usfm: '1TH', book: 52, ch: 5, v: 25),
    (usfm: 'LUK', book: 42, ch: 17, v: 32),
    // UNIT 2
    (usfm: 'GEN', book: 1, ch: 1, v: 1),
    (usfm: 'JHN', book: 43, ch: 1, v: 2),
    (usfm: 'PSA', book: 19, ch: 150, v: 6),
    (usfm: 'MAT', book: 40, ch: 5, v: 4),
    (usfm: 'MAT', book: 40, ch: 5, v: 5),
    (usfm: 'MAT', book: 40, ch: 5, v: 7),
    (usfm: '1CO', book: 46, ch: 16, v: 13),
    (usfm: '1CO', book: 46, ch: 16, v: 14),
    (usfm: 'COL', book: 51, ch: 3, v: 2),
    (usfm: '1JN', book: 62, ch: 5, v: 21),
    (usfm: 'PHP', book: 50, ch: 4, v: 13),
    (usfm: '2CO', book: 47, ch: 5, v: 7),
    // UNIT 3
    (usfm: 'MAT', book: 40, ch: 5, v: 8),
    (usfm: 'MAT', book: 40, ch: 5, v: 3),
    (usfm: 'MAT', book: 40, ch: 5, v: 9),
    (usfm: 'ROM', book: 45, ch: 12, v: 15),
    (usfm: 'ROM', book: 45, ch: 12, v: 21),
    (usfm: 'PHP', book: 50, ch: 4, v: 4),
    (usfm: 'JHN', book: 43, ch: 8, v: 32),
    (usfm: 'LUK', book: 42, ch: 6, v: 36),
    (usfm: 'MAT', book: 40, ch: 11, v: 30),
    (usfm: 'LAM', book: 25, ch: 3, v: 23),
    (usfm: 'ISA', book: 23, ch: 40, v: 29),
    (usfm: '1PE', book: 60, ch: 2, v: 17),
    // UNIT 4
    (usfm: 'GEN', book: 1, ch: 1, v: 3),
    (usfm: 'JHN', book: 43, ch: 1, v: 4),
    (usfm: 'JHN', book: 43, ch: 1, v: 5),
    (usfm: 'MAT', book: 40, ch: 6, v: 21),
    (usfm: '1JN', book: 62, ch: 4, v: 19),
    (usfm: 'EXO', book: 2, ch: 14, v: 14),
    (usfm: 'ECC', book: 21, ch: 3, v: 1),
    (usfm: 'ECC', book: 21, ch: 3, v: 4),
    (usfm: 'ECC', book: 21, ch: 3, v: 8),
    (usfm: 'ROM', book: 45, ch: 12, v: 9),
    (usfm: 'ROM', book: 45, ch: 12, v: 12),
    (usfm: 'HEB', book: 58, ch: 11, v: 1),
    // UNIT 5
    (usfm: 'PRO', book: 20, ch: 10, v: 12),
    (usfm: 'PRO', book: 20, ch: 15, v: 1),
    (usfm: 'PRO', book: 20, ch: 27, v: 17),
    (usfm: 'PRO', book: 20, ch: 17, v: 22),
    (usfm: 'PRO', book: 20, ch: 16, v: 9),
    (usfm: 'PRO', book: 20, ch: 18, v: 10),
    (usfm: 'HEB', book: 58, ch: 13, v: 8),
    (usfm: '1CH', book: 13, ch: 16, v: 34),
    (usfm: 'ISA', book: 23, ch: 40, v: 8),
    (usfm: 'EPH', book: 49, ch: 6, v: 1),
    (usfm: 'GAL', book: 48, ch: 6, v: 2),
    (usfm: 'PSA', book: 19, ch: 1, v: 6),
    // UNIT 6
    (usfm: 'JHN', book: 43, ch: 10, v: 11),
    (usfm: 'MAT', book: 40, ch: 5, v: 14),
    (usfm: 'MAT', book: 40, ch: 11, v: 28),
    (usfm: '1PE', book: 60, ch: 5, v: 7),
    (usfm: 'LAM', book: 25, ch: 3, v: 22),
    (usfm: 'MRK', book: 41, ch: 9, v: 23),
    (usfm: '1CO', book: 46, ch: 13, v: 4),
    (usfm: '1CO', book: 46, ch: 13, v: 5),
    (usfm: '1CO', book: 46, ch: 13, v: 7),
    (usfm: 'GAL', book: 48, ch: 5, v: 22),
    (usfm: 'COL', book: 51, ch: 3, v: 14),
    (usfm: 'JAS', book: 59, ch: 1, v: 22),
    // UNIT 7
    (usfm: 'PRO', book: 20, ch: 3, v: 5),
    (usfm: 'PRO', book: 20, ch: 3, v: 6),
    (usfm: 'PRO', book: 20, ch: 4, v: 23),
    (usfm: 'MAT', book: 40, ch: 7, v: 7),
    (usfm: 'MAT', book: 40, ch: 19, v: 26),
    (usfm: 'ISA', book: 23, ch: 26, v: 3),
    (usfm: '1JN', book: 62, ch: 4, v: 8),
    (usfm: '1JN', book: 62, ch: 3, v: 18),
    (usfm: '1CO', book: 46, ch: 13, v: 13),
    (usfm: 'JHN', book: 43, ch: 1, v: 1),
    (usfm: 'GEN', book: 1, ch: 1, v: 4),
    (usfm: '2TI', book: 55, ch: 1, v: 7),
    // UNIT 8
    (usfm: 'PRO', book: 20, ch: 17, v: 17),
    (usfm: 'GAL', book: 48, ch: 6, v: 9),
    (usfm: 'HEB', book: 58, ch: 12, v: 14),
    (usfm: 'LUK', book: 42, ch: 6, v: 31),
    (usfm: 'COL', book: 51, ch: 3, v: 23),
    (usfm: 'ROM', book: 45, ch: 8, v: 31),
    (usfm: '1PE', book: 60, ch: 4, v: 8),
    (usfm: 'MAT', book: 40, ch: 6, v: 33),
    (usfm: 'DEU', book: 5, ch: 6, v: 5),
    (usfm: 'JER', book: 24, ch: 33, v: 3),
    (usfm: 'ROM', book: 45, ch: 5, v: 8),
    (usfm: 'REV', book: 66, ch: 21, v: 5),
    // UNIT 9
    (usfm: 'EPH', book: 49, ch: 4, v: 32),
    (usfm: 'JAS', book: 59, ch: 1, v: 19),
    (usfm: 'MAT', book: 40, ch: 11, v: 29),
    (usfm: 'PHP', book: 50, ch: 4, v: 6),
    (usfm: 'PHP', book: 50, ch: 4, v: 7),
    (usfm: 'MAT', book: 40, ch: 5, v: 16),
    (usfm: 'JHN', book: 43, ch: 14, v: 6),
    (usfm: 'JHN', book: 43, ch: 13, v: 34),
    (usfm: 'ROM', book: 45, ch: 8, v: 28),
    (usfm: 'JHN', book: 43, ch: 8, v: 12),
    (usfm: 'JHN', book: 43, ch: 16, v: 33),
    (usfm: 'ROM', book: 45, ch: 15, v: 13),
    // UNIT 10
    (usfm: 'JHN', book: 43, ch: 3, v: 16),
    (usfm: 'JER', book: 24, ch: 29, v: 11),
    (usfm: 'JAS', book: 59, ch: 1, v: 5),
    (usfm: 'JHN', book: 43, ch: 15, v: 5),
    (usfm: 'MIC', book: 33, ch: 6, v: 8),
    (usfm: '1JN', book: 62, ch: 4, v: 18),
    (usfm: 'ROM', book: 45, ch: 12, v: 2),
    (usfm: 'JHN', book: 43, ch: 14, v: 27),
    (usfm: 'ISA', book: 23, ch: 40, v: 31),
    (usfm: 'ISA', book: 23, ch: 41, v: 10),
    (usfm: 'JOS', book: 6, ch: 1, v: 9),
    (usfm: 'REV', book: 66, ch: 21, v: 4),
  ];

  // Reuse already cached verses if present to speed up bundling!
  final existingFile = File('assets/data/course_verses_bilingual.json');
  final existingMap = <String, Map<String, dynamic>>{};
  if (await existingFile.exists()) {
    try {
      final decoded = jsonDecode(await existingFile.readAsString()) as Map<String, dynamic>;
      for (final item in decoded['verses'] as List<dynamic>? ?? const []) {
        if (item is Map<String, dynamic>) {
          existingMap['${item['book']}_${item['chapter']}_${item['verse']}'] = item;
        }
      }
    } catch (_) {}
  }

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
    final key = '${r.book}_${r.ch}_${r.v}';
    final cached = existingMap[key];
    if (cached != null &&
        (cached['ru'] ?? '').toString().isNotEmpty &&
        (cached['en'] ?? '').toString().isNotEmpty) {
      out.add(cached);
      continue;
    }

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

  await existingFile.writeAsString(jsonEncode({'verses': out}));
  stdout.writeln('Bundled ${out.length} verses to ${existingFile.path} (${await existingFile.length()} bytes).');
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
