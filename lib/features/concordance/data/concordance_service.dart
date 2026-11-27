import 'package:flutter/foundation.dart';

import '../../../core/language/russian_stemmer.dart';
import '../../../core/language/russian_tokenizer.dart';
import '../../../core/storage/app_database.dart';
import '../../bible_api/data/starter_seed.dart';

/// A single concordance match with parallel target + bridge verses and the
/// exact surface word form matched.
@immutable
class ConcordanceMatch {
  const ConcordanceMatch({
    required this.verseId,
    required this.bookId,
    required this.bookName,
    required this.chapterNumber,
    required this.verseNumber,
    required this.targetText,
    required this.bridgeText,
    required this.matchedWord,
    required this.wordCount,
  });

  final String verseId;
  final String bookId;
  final String bookName;
  final int chapterNumber;
  final int verseNumber;
  final String targetText;
  final String bridgeText;
  final String matchedWord;
  final int wordCount;
}

/// Offline Concordance service ("Where else does this word appear?") searching
/// downloaded JSON translations in [AppDatabase] using [RussianStemmer].
class ConcordanceService {
  const ConcordanceService(this._db);

  final AppDatabase _db;

  /// Searches for [word] across all locally stored chapters of [targetTranslationId]
  /// (excluding [excludeVerseId]) and pairs matches with [bridgeTranslationId].
  Future<List<ConcordanceMatch>> searchWord({
    required String word,
    required String targetTranslationId,
    required String bridgeTranslationId,
    String? excludeVerseId,
    int maxResults = 8,
  }) async {
    final stem = RussianStemmer.stem(word);
    if (stem.length < 3) return const [];

    var targetChapters = await _db.getAllOfflineChapters(targetTranslationId);
    if (targetChapters.isEmpty) {
      final seed = StarterSeed.getGenesisStarterChapter(targetTranslationId);
      if (seed != null) {
        targetChapters = [seed];
      }
    }

    // Load bridge chapters into a fast lookup map by (bookId, chapterNumber).
    final bridgeChapters = await _db.getAllOfflineChapters(bridgeTranslationId);
    final bridgeByKey = <String, Map<int, String>>{};
    for (final ch in bridgeChapters) {
      bridgeByKey['${ch.bookId}_${ch.chapterNumber}'] = {
        for (final v in ch.verses) v.number: v.text,
      };
    }
    if (bridgeByKey.isEmpty) {
      final bSeed = StarterSeed.getGenesisStarterChapter(bridgeTranslationId);
      if (bSeed != null) {
        bridgeByKey['${bSeed.bookId}_${bSeed.chapterNumber}'] = {
          for (final v in bSeed.verses) v.number: v.text,
        };
      }
    }

    final candidates = <_ScoredMatch>[];

    for (final ch in targetChapters) {
      final bridgeMap = bridgeByKey['${ch.bookId}_${ch.chapterNumber}'];
      for (final verse in ch.verses) {
        if (verse.verseId == excludeVerseId) continue;
        final tokens = RussianTokenizer.tokenizeWords(verse.text);
        String? matchedSurface;
        for (final tok in tokens) {
          if (RussianStemmer.stem(tok.normalized) == stem) {
            matchedSurface = tok.cleanWord;
            break;
          }
        }
        if (matchedSurface == null) continue;

        final bridgeText = bridgeMap?[verse.number] ?? '';
        candidates.add(
          _ScoredMatch(
            match: ConcordanceMatch(
              verseId: verse.verseId,
              bookId: verse.bookId,
              bookName: ch.bookName,
              chapterNumber: ch.chapterNumber,
              verseNumber: verse.number,
              targetText: verse.text,
              bridgeText: bridgeText,
              matchedWord: matchedSurface,
              wordCount: tokens.length,
            ),
            normalizedSurface: RussianTokenizer.normalizeWord(matchedSurface),
          ),
        );
      }
    }

    if (candidates.isEmpty) return const [];

    // Rank to prioritize:
    // 1) Shorter verses (< 18 words)
    // 2) Diversity of grammatical surface forms
    // 3) Diversity across books
    candidates.sort((a, b) {
      final aShort = a.match.wordCount <= 18 ? 0 : 1;
      final bShort = b.match.wordCount <= 18 ? 0 : 1;
      if (aShort != bShort) return aShort.compareTo(bShort);
      return a.match.wordCount.compareTo(b.match.wordCount);
    });

    final selected = <ConcordanceMatch>[];
    final seenForms = <String>{};
    final seenBooks = <String>{};

    // First pass: pick matches introducing new surface forms or new books.
    for (final c in candidates) {
      if (selected.length >= maxResults) break;
      final isNewForm = seenForms.add(c.normalizedSurface);
      final isNewBook = seenBooks.add(c.match.bookId);
      if (isNewForm || isNewBook) {
        selected.add(c.match);
      }
    }

    // Second pass: fill up to maxResults if needed.
    if (selected.length < maxResults) {
      final chosenIds = {for (final m in selected) m.verseId};
      for (final c in candidates) {
        if (selected.length >= maxResults) break;
        if (!chosenIds.contains(c.match.verseId)) {
          selected.add(c.match);
        }
      }
    }

    return selected;
  }
}

class _ScoredMatch {
  const _ScoredMatch({
    required this.match,
    required this.normalizedSurface,
  });

  final ConcordanceMatch match;
  final String normalizedSurface;
}
