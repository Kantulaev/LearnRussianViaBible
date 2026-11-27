import '../../../core/language/russian_stemmer.dart';
import '../../../core/language/russian_tokenizer.dart';

/// Estimates a CEFR difficulty badge (`A1`, `A2`, `B1`, `B2`) for any Bible
/// chapter based on average words per verse, average word length, and
/// lexical diversity (unique stems / total tokens).
abstract final class ChapterDifficultyScorer {
  static String scoreChapter(List<String> verseTexts) {
    if (verseTexts.isEmpty) return 'A1';

    var totalWords = 0;
    var totalChars = 0;
    final uniqueStems = <String>{};

    for (final text in verseTexts) {
      final words = RussianTokenizer.tokenizeWords(text);
      totalWords += words.length;
      for (final w in words) {
        totalChars += w.cleanWord.length;
        uniqueStems.add(RussianStemmer.stem(w.normalized));
      }
    }

    if (totalWords == 0) return 'A1';

    final avgWordsPerVerse = totalWords / verseTexts.length;
    final avgWordLength = totalChars / totalWords;
    final lexicalDiversity = uniqueStems.length / totalWords;

    // Weighted complexity index calibrated for Russian Biblical prose/poetry.
    final score = (avgWordsPerVerse * 0.45) +
        (avgWordLength * 2.2) +
        (lexicalDiversity * 12.0);

    if (score < 21.5) return 'A1';
    if (score < 25.0) return 'A2';
    if (score < 28.5) return 'B1';
    return 'B2';
  }
}
