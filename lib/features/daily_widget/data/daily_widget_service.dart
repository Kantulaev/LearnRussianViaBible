import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../../../core/language/script_helper.dart';
import '../../bible_api/data/bible_repository.dart';
import '../../bible_api/data/starter_seed.dart';
import 'daily_verse_model.dart';

@immutable
class HydratedDailyVerse {
  const HydratedDailyVerse({
    required this.entry,
    required this.russianText,
    required this.russianStressedText,
    required this.englishText,
  });

  final DailyVerseEntry entry;
  final String russianText;
  final String russianStressedText;
  final String englishText;
}

/// Manages deterministic daily verse selection from `assets/data/daily_verses.json`
/// and native Android/iOS Home Screen Widget synchronization via `home_widget`
/// (safely no-oping on Web, macOS, and Windows).
class DailyWidgetService {
  static const String assetPath = 'assets/data/daily_verses.json';
  static const String androidWidgetName = 'DailyVerseWidgetProvider';
  static const String iOSWidgetName = 'DailyVerseWidget';

  static List<DailyVerseEntry>? _cachedEntries;

  static Future<List<DailyVerseEntry>> loadEntries() async {
    if (_cachedEntries != null) return _cachedEntries!;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['verses'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(DailyVerseEntry.fromJson)
        .toList(growable: false);
    _cachedEntries = list;
    return list;
  }

  /// Selects a deterministic verse for [date] using day-of-year.
  static DailyVerseEntry selectForDate(
    List<DailyVerseEntry> entries, {
    DateTime? date,
  }) {
    if (entries.isEmpty) {
      return const DailyVerseEntry(
        dayIndex: 1,
        verseId: 'GEN_01_01',
        bookUsfm: 'GEN',
        bookNumber: 1,
        chapter: 1,
        verse: 1,
        referenceEn: 'Genesis 1:1',
        referenceRu: 'Бытие 1:1',
        cefrLevel: 'A1',
        theme: 'beginnings',
        focusWords: ['нача́ло', 'не́бо', 'земля́'],
      );
    }
    final d = date ?? DateTime.now();
    final dayOfYear = d.difference(DateTime(d.year, 1, 1)).inDays;
    return entries[dayOfYear % entries.length];
  }

  /// Hydrates the daily verse from local [BibleRepository] (or StarterSeed).
  static Future<HydratedDailyVerse> hydrateVerse({
    required BibleRepository repository,
    required String bridgeTranslationId,
    required String targetTranslationId,
    DailyVerseEntry? entryOverride,
    DateTime? date,
  }) async {
    final entries = await loadEntries();
    final entry = entryOverride ?? selectForDate(entries, date: date);

    String ruText = '';
    String enText = '';

    try {
      final parallel = await repository.getParallelChapter(
        bridgeTranslationId: bridgeTranslationId,
        targetTranslationId: targetTranslationId,
        bookId: entry.bookUsfm,
        chapterNumber: entry.chapter,
      );
      for (final v in parallel.verses) {
        if (v.verseNumber == entry.verse) {
          ruText = v.targetText;
          enText = v.bridgeText;
          break;
        }
      }
    } catch (_) {
      // Fall back to Genesis 1:1 starter seed if the chapter isn't downloaded yet.
    }

    if (ruText.isEmpty || enText.isEmpty) {
      final ruSeed = StarterSeed.getGenesisStarterChapter(targetTranslationId);
      final enSeed = StarterSeed.getGenesisStarterChapter(bridgeTranslationId);
      ruText = ruSeed?.verses.first.text ??
          'В начале сотворил Бог небо и землю.';
      enText = enSeed?.verses.first.text ??
          'In the beginning God created the heavens and the earth.';
    }

    final helper = ScriptHelperRegistry.forLanguage('rus');
    return HydratedDailyVerse(
      entry: entry,
      russianText: ruText,
      russianStressedText: helper.applyStressMarks(ruText),
      englishText: enText,
    );
  }

  /// Syncs the daily verse payload to Android/iOS Home Screen Widgets.
  /// Gracefully no-ops on Web, macOS, and Windows.
  static Future<void> syncToHomeWidget({
    required HydratedDailyVerse verse,
    required int currentStreak,
    bool showStressMarks = true,
  }) async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('verseId', verse.entry.verseId),
        HomeWidget.saveWidgetData<String>('reference', verse.entry.referenceRu),
        HomeWidget.saveWidgetData<String>(
          'russianStressedText',
          showStressMarks ? verse.russianStressedText : verse.russianText,
        ),
        HomeWidget.saveWidgetData<String>('englishText', verse.englishText),
        HomeWidget.saveWidgetData<int>('currentStreak', currentStreak),
      ]);

      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {
      // Ignore if native widget provider isn't registered yet.
    }
  }
}
