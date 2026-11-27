import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';

@immutable
class BibleReaderSelection {
  const BibleReaderSelection({
    this.bookId = 'GEN',
    this.chapterNumber = 1,
    this.sideBySide = true,
    this.showTransliteration = true,
    this.showStressMarks = true,
  });

  final String bookId;
  final int chapterNumber;
  final bool sideBySide;
  final bool showTransliteration;
  final bool showStressMarks;

  BibleReaderSelection copyWith({
    String? bookId,
    int? chapterNumber,
    bool? sideBySide,
    bool? showTransliteration,
    bool? showStressMarks,
  }) {
    return BibleReaderSelection(
      bookId: bookId ?? this.bookId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      sideBySide: sideBySide ?? this.sideBySide,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showStressMarks: showStressMarks ?? this.showStressMarks,
    );
  }
}

class BibleReaderSelectionNotifier extends Notifier<BibleReaderSelection> {
  @override
  BibleReaderSelection build() {
    final settings = ref.read(appSettingsProvider);
    return BibleReaderSelection(
      showTransliteration: settings.showTransliteration,
      showStressMarks: settings.showStressMarks,
    );
  }

  void selectBook(String bookId) {
    state = state.copyWith(bookId: bookId.toUpperCase(), chapterNumber: 1);
  }

  void selectChapter(int chapter) {
    state = state.copyWith(chapterNumber: chapter < 1 ? 1 : chapter);
  }

  void toggleLayoutMode() {
    state = state.copyWith(sideBySide: !state.sideBySide);
  }

  void toggleTransliteration() {
    state = state.copyWith(showTransliteration: !state.showTransliteration);
  }

  void toggleStressMarks() {
    state = state.copyWith(showStressMarks: !state.showStressMarks);
  }
}

final bibleReaderSelectionProvider =
    NotifierProvider<BibleReaderSelectionNotifier, BibleReaderSelection>(
  BibleReaderSelectionNotifier.new,
);

/// Books list for the active Target translation (falls back to starter books).
final readerBooksProvider = FutureProvider<List<BibleBook>>((ref) async {
  final settings = ref.watch(appSettingsProvider);
  return ref.watch(bibleRepositoryProvider).getBooks(settings.targetTranslationId);
});

/// Parallel chapter resolved via offline DB -> streamed cache -> HelloAO API -> starter seed.
final parallelReaderChapterProvider =
    FutureProvider<ParallelChapterData>((ref) async {
  final settings = ref.watch(appSettingsProvider);
  final selection = ref.watch(bibleReaderSelectionProvider);

  final chapter = await ref.watch(bibleRepositoryProvider).getParallelChapter(
        bridgeTranslationId: settings.bridgeTranslationId,
        targetTranslationId: settings.targetTranslationId,
        bookId: selection.bookId,
        chapterNumber: selection.chapterNumber,
      );

  // Refresh cache stats after streaming
  ref.invalidate(streamCacheStatsProvider);
  return chapter;
});
