import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:bible_game/core/language/russian_tokenizer.dart';
import 'package:bible_game/core/storage/local_bible_index.dart';
import 'package:bible_game/features/learning_path/data/curriculum.dart';
import 'package:bible_game/features/lesson/domain/lesson_generator.dart';

void main() {
  group('Gradual 7-Unit Offline Course & Punctuation', () {
    test('PunctuationAwareTokenizer keeps commas glued to words with zero standalone commas', () {
      const sample = '«Бодрствуйте, стойте в вере, будьте мужественны, тверды.»';
      final tokens = PunctuationAwareTokenizer.tokenize(sample);
      expect(
        tokens,
        equals([
          'Бодрствуйте,',
          'стойте',
          'в',
          'вере,',
          'будьте',
          'мужественны,',
          'тверды.',
        ]),
      );

      // Internal lookup cleans punctuation & stress cleanly
      expect(PunctuationAwareTokenizer.cleanForLookup('ве́ре,'), equals('вере'));
      expect(PunctuationAwareTokenizer.cleanForLookup('тверды.'), equals('тверды'));
    });

    test('All 7 Units / 21 Lessons resolve offline from LocalBibleIndex with unique exercise types', () {
      expect(LearningCurriculum.units.length, equals(7));
      expect(LearningCurriculum.flatLessons.length, equals(21));

      final raw = File('assets/data/course_verses_bilingual.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final index = LocalBibleIndex();
      for (final item in decoded['verses'] as List<dynamic>) {
        final m = item as Map<String, dynamic>;
        index.putVerse(
          bookUsfm: (m['usfm'] ?? '').toString(),
          bookNumber: (m['book'] as num).toInt(),
          chapter: (m['chapter'] as num).toInt(),
          verse: (m['verse'] as num).toInt(),
          russianText: (m['ru'] ?? '').toString(),
          englishText: (m['en'] ?? '').toString(),
        );
      }

      final generator = LessonGenerator();

      for (final lesson in LearningCurriculum.flatLessons) {
        expect(lesson.verseRefs, isNotEmpty, reason: '${lesson.id} has verseRefs');
        final pairs = index.getParallelVerses(lesson.verseRefs);
        expect(
          pairs.length,
          equals(lesson.verseRefs.length),
          reason: 'All refs in ${lesson.id} must resolve offline',
        );

        final exercises = generator.generateLesson(
          focusVerses: pairs,
          chapterPool: pairs,
          targetLanguageCode: 'rus',
          unitNumber: lesson.unitNumber,
          maxSteps: 6,
        );

        // Hard Uniqueness Constraint: zero duplicate exercise types in a lesson
        final types = exercises.map((e) => e.type).toSet();
        expect(
          types.length,
          equals(exercises.length),
          reason: '${lesson.id} must contain strictly unique exercise types',
        );
      }
    });
  });
}
