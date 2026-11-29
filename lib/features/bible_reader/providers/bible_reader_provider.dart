import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bible_api/data/models/bible_models.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../grammar_xray/data/grammar_models.dart';
import '../../learning_path/providers/progression_provider.dart';

@immutable
class BibleReaderSelection {
  const BibleReaderSelection({
    this.bookId = 'GEN',
    this.chapterNumber = 1,
    this.sideBySide = true,
    this.showTransliteration = false,
    this.showStressMarks = true,
    this.xrayEnabled = false,
    this.selectedXRayCase,
  });

  final String bookId;
  final int chapterNumber;
  final bool sideBySide;
  final bool showTransliteration;
  final bool showStressMarks;
  final bool xrayEnabled;
  final RussianCase? selectedXRayCase;

  BibleReaderSelection copyWith({
    String? bookId,
    int? chapterNumber,
    bool? sideBySide,
    bool? showTransliteration,
    bool? showStressMarks,
    bool? xrayEnabled,
    RussianCase? selectedXRayCase,
    bool clearSelectedXRayCase = false,
  }) {
    return BibleReaderSelection(
      bookId: bookId ?? this.bookId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      sideBySide: sideBySide ?? this.sideBySide,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showStressMarks: showStressMarks ?? this.showStressMarks,
      xrayEnabled: xrayEnabled ?? this.xrayEnabled,
      selectedXRayCase: clearSelectedXRayCase
          ? null
          : (selectedXRayCase ?? this.selectedXRayCase),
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
    _trackChapter();
  }

  void selectChapter(int chapter) {
    state = state.copyWith(chapterNumber: chapter < 1 ? 1 : chapter);
    _trackChapter();
  }

  void jumpTo(String bookId, int chapter) {
    state = state.copyWith(
      bookId: bookId.toUpperCase(),
      chapterNumber: chapter < 1 ? 1 : chapter,
    );
    _trackChapter();
  }

  void _trackChapter() {
    Future.microtask(() {
      try {
        ref
            .read(progressionProvider.notifier)
            .recordChapterRead(state.bookId, state.chapterNumber);
      } catch (_) {}
    });
  }

  void toggleLayoutMode() {
    state = state.copyWith(sideBySide: !state.sideBySide);
  }

  void toggleTransliteration() {
    final enabled = !state.showTransliteration;
    state = state.copyWith(showTransliteration: enabled);
    // Persist the choice so it survives app restarts and applies globally.
    ref.read(appSettingsProvider.notifier).setShowTransliteration(enabled);
  }

  void toggleStressMarks() {
    final enabled = !state.showStressMarks;
    state = state.copyWith(showStressMarks: enabled);
    ref.read(appSettingsProvider.notifier).setShowStressMarks(enabled);
  }

  void toggleXRay() {
    state = state.copyWith(
      xrayEnabled: !state.xrayEnabled,
      clearSelectedXRayCase: state.xrayEnabled,
    );
  }

  void selectXRayCase(RussianCase? c) {
    state = state.copyWith(
      selectedXRayCase: c,
      clearSelectedXRayCase: c == null,
    );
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
