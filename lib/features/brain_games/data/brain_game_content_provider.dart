import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'brain_game_models.dart';

/// Offline content pool & procedural challenge generator for all 10
/// Brain Games, drawing from `russian_roots.json`, `biblical_terms_bridge.json`,
/// and curated bilingual Scripture clauses.
class BrainGameContentProvider {
  BrainGameContentProvider({
    List<RootIslandData>? rootIslands,
    List<WordPairItem>? wordPairs,
    List<ClauseMemoryItem>? clauses,
  })  : _rootIslands = rootIslands ?? _defaultRoots,
        _wordPairs = wordPairs ?? _defaultWordPairs,
        _clauses = clauses ?? _defaultClauses;

  final List<RootIslandData> _rootIslands;
  final List<WordPairItem> _wordPairs;
  final List<ClauseMemoryItem> _clauses;

  List<RootIslandData> get rootIslands => _rootIslands;
  List<WordPairItem> get wordPairs => _wordPairs;
  List<ClauseMemoryItem> get clauses => _clauses;

  static Future<BrainGameContentProvider> loadFromAssets() async {
    final roots = <RootIslandData>[];
    final pairs = <WordPairItem>[..._defaultWordPairs];
    final seenRu = pairs.map((p) => p.russian.toLowerCase()).toSet();

    try {
      final rawRoots =
          await rootBundle.loadString('assets/data/russian_roots.json');
      final decoded = jsonDecode(rawRoots) as Map<String, dynamic>;
      final list = decoded['roots'] as List<dynamic>? ?? const [];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final rootId = (item['rootId'] ?? '').toString();
        final rootDisplay = (item['rootDisplay'] ?? '').toString();
        final coreMeaning = (item['coreMeaning'] ?? '').toString();
        final patterns = (item['matchPatterns'] as List<dynamic>? ?? const [])
            .map((e) => e.toString().toLowerCase())
            .toList(growable: false);
        final rawMembers = item['familyMembers'] as List<dynamic>? ?? const [];
        final members = <WordPairItem>[];
        for (final m in rawMembers) {
          if (m is! Map<String, dynamic>) continue;
          final word = (m['word'] ?? '').toString().trim();
          final stressed = (m['stressed'] ?? word).toString().trim();
          final eng = (m['englishMeaning'] ?? '').toString().trim();
          final translit = (m['transliteration'] ?? '').toString().trim();
          if (word.isEmpty || eng.isEmpty) continue;
          final pair = WordPairItem(
            russian: word,
            stressed: stressed.isEmpty ? word : stressed,
            english: eng.split(',').first.trim(),
            transliteration: translit,
            category: 'root:$rootId',
            rootId: rootId,
          );
          members.add(pair);
          if (seenRu.add(word.toLowerCase())) {
            pairs.add(pair);
          }
        }
        if (members.length >= 3) {
          roots.add(
            RootIslandData(
              rootId: rootId,
              rootDisplay: rootDisplay,
              coreMeaning: coreMeaning,
              patterns: patterns,
              members: members,
            ),
          );
        }
      }
    } catch (_) {}

    try {
      final rawBridge =
          await rootBundle.loadString('assets/data/biblical_terms_bridge.json');
      final decoded = jsonDecode(rawBridge) as Map<String, dynamic>;
      final list = decoded['entries'] as List<dynamic>? ?? const [];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final ru = (item['russianLemma'] ?? '').toString().trim();
        final stressed = (item['russianStressed'] ?? ru).toString().trim();
        final eng = (item['englishEquivalent'] ?? '').toString().trim();
        final cat = (item['category'] ?? 'term').toString().trim();
        final translit = (item['transliteration'] ?? '').toString().trim();
        if (ru.isEmpty || eng.isEmpty) continue;
        if (seenRu.add(ru.toLowerCase())) {
          pairs.add(
            WordPairItem(
              russian: ru,
              stressed: stressed.isEmpty ? ru : stressed,
              english: eng.split('/').first.trim(),
              transliteration: translit,
              category: cat,
            ),
          );
        }
      }
    } catch (_) {}

    return BrainGameContentProvider(
      rootIslands: roots.isNotEmpty ? roots : _defaultRoots,
      wordPairs: pairs,
      clauses: _defaultClauses,
    );
  }

  /// Ensures every single game type has a valid non-empty pool of challenges.
  List<dynamic> generateFor(MiniGameType type, {math.Random? random}) {
    final rng = random ?? math.Random();
    switch (type) {
      case MiniGameType.wordRain:
        return generateWordPool(24, random: rng);
      case MiniGameType.scriptureFlip:
        return generateMemoryPairs(6, random: rng);
      case MiniGameType.oddWordOut:
        return generateOddWordRounds(10, random: rng);
      case MiniGameType.echoSniper:
        return generateWordPool(12, random: rng);
      case MiniGameType.rootSorter:
        return generateRootSorterDeck(16, random: rng);
      case MiniGameType.verseBlitz:
        return generateVerseBlitzDeck(24, random: rng);
      case MiniGameType.scrollScramble:
        return generateScrambleWords(10, random: rng);
      case MiniGameType.verseDetective:
        return generateDetectiveRounds(8, random: rng);
      case MiniGameType.vanishingEcho:
        return generateVanishingEchoRounds(6, random: rng);
      case MiniGameType.pathOfLight:
        return generatePathOfLightRounds(6, random: rng);
    }
  }

  List<WordPairItem> generateWordPool(int count, {math.Random? random}) {
    final rng = random ?? math.Random();
    final copy = List<WordPairItem>.from(_wordPairs)..shuffle(rng);
    return copy.take(math.min(count, copy.length)).toList(growable: false);
  }

  List<WordPairItem> pickDecoyWords(
    WordPairItem target,
    int count, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final candidates = _wordPairs
        .where((w) => w.russian.toLowerCase() != target.russian.toLowerCase())
        .toList()
      ..shuffle(rng);
    return candidates.take(count).toList(growable: false);
  }

  List<WordPairItem> generateMemoryPairs(int pairsCount, {math.Random? random}) {
    final rng = random ?? math.Random();
    final uniqueEng = <String>{};
    final shuffled = List<WordPairItem>.from(_wordPairs)..shuffle(rng);
    final selected = <WordPairItem>[];
    for (final p in shuffled) {
      final key = p.english.toLowerCase();
      if (uniqueEng.add(key)) {
        selected.add(p);
        if (selected.length >= pairsCount) break;
      }
    }
    return selected;
  }

  List<OddWordRound> generateOddWordRounds(int count, {math.Random? random}) {
    final rng = random ?? math.Random();
    final rounds = <OddWordRound>[];
    final islands = List<RootIslandData>.from(_rootIslands)..shuffle(rng);

    for (var i = 0; i < count; i++) {
      final island = islands[i % islands.length];
      final family = List<WordPairItem>.from(island.members)..shuffle(rng);
      if (family.length < 3) continue;
      final groupThree = family.take(3).toList();

      final otherCandidates = _wordPairs
          .where((w) => w.rootId != island.rootId)
          .toList()
        ..shuffle(rng);
      final intruder = otherCandidates.first;

      final options = <WordPairItem>[...groupThree, intruder]..shuffle(rng);
      final intruderIndex = options.indexWhere(
        (w) => w.russian == intruder.russian,
      );
      rounds.add(
        OddWordRound(
          options: options,
          intruderIndex: intruderIndex,
          ruleExplanation:
              '3 words share root ${island.rootDisplay} (${island.coreMeaning}); "${intruder.russian}" means "${intruder.english}".',
        ),
      );
    }
    return rounds;
  }

  List<RootSorterCardItem> generateRootSorterDeck(
    int count, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final usable = _rootIslands.where((r) => r.members.length >= 3).toList()
      ..shuffle(rng);
    final left = usable[0];
    final right = usable.length > 1 ? usable[1] : usable[0];

    final deck = <RootSorterCardItem>[];
    for (var i = 0; i < count; i++) {
      final chooseLeft = i.isEven;
      final source = chooseLeft ? left : right;
      final word = source.members[rng.nextInt(source.members.length)];
      deck.add(
        RootSorterCardItem(
          word: word,
          leftRoot: left,
          rightRoot: right,
          belongsLeft: chooseLeft,
        ),
      );
    }
    deck.shuffle(rng);
    return deck;
  }

  List<VerseBlitzCard> generateVerseBlitzDeck(int count, {math.Random? random}) {
    final rng = random ?? math.Random();
    final copy = List<WordPairItem>.from(_wordPairs)..shuffle(rng);
    final cards = <VerseBlitzCard>[];

    for (var i = 0; i < count; i++) {
      final item = copy[i % copy.length];
      final isTrue = rng.nextBool();
      if (isTrue) {
        cards.add(
          VerseBlitzCard(
            russianStressed: item.stressed,
            englishShown: item.english,
            actualEnglish: item.english,
            isTrueMatch: true,
          ),
        );
      } else {
        final decoy = pickDecoyWords(item, 1, random: rng).first;
        cards.add(
          VerseBlitzCard(
            russianStressed: item.stressed,
            englishShown: decoy.english,
            actualEnglish: item.english,
            isTrueMatch: false,
          ),
        );
      }
    }
    return cards;
  }

  List<WordPairItem> generateScrambleWords(int count, {math.Random? random}) {
    final rng = random ?? math.Random();
    final suitable = _wordPairs
        .where((w) => w.russian.length >= 3 && w.russian.length <= 8)
        .where((w) => !w.russian.contains(' ') && !w.russian.contains('-'))
        .toList()
      ..shuffle(rng);
    return suitable.take(math.min(count, suitable.length)).toList();
  }

  List<DetectiveRound> generateDetectiveRounds(int count, {math.Random? random}) {
    final rng = random ?? math.Random();
    final shuffledClauses = List<ClauseMemoryItem>.from(_clauses)..shuffle(rng);
    final rounds = <DetectiveRound>[];

    const imposters = <String>[
      'ка́мень',
      'ры́ба',
      'доро́га',
      'ве́тер',
      'го́род',
      'ча́ша',
      'де́рево',
      'кора́бль',
      'пе́сня',
      'кре́пость',
    ];

    for (var i = 0; i < count; i++) {
      final clause = shuffledClauses[i % shuffledClauses.length];
      final contentIndices = <int>[];
      for (var k = 0; k < clause.russianWords.length; k++) {
        if (clause.russianWords[k].length >= 3) {
          contentIndices.add(k);
        }
      }
      final targetIdx = contentIndices.isNotEmpty
          ? contentIndices[rng.nextInt(contentIndices.length)]
          : 0;
      final originalPlain = clause.russianWords[targetIdx];
      final originalStressed = clause.stressedWords[targetIdx];

      final candidateImposters = imposters
          .where((w) => w.replaceAll('\u0301', '').toLowerCase() != originalPlain.toLowerCase())
          .toList()
        ..shuffle(rng);
      final imposterStressed = candidateImposters[0];
      final imposterPlain = imposterStressed.replaceAll('\u0301', '');
      final decoyRepair = candidateImposters[1];

      final brokenTokens = List<String>.from(clause.russianWords);
      brokenTokens[targetIdx] = imposterPlain;
      final brokenStressed = List<String>.from(clause.stressedWords);
      brokenStressed[targetIdx] = imposterStressed;

      final repairOptions = <String>[
        originalStressed,
        imposterStressed,
        decoyRepair,
      ]..shuffle(rng);

      rounds.add(
        DetectiveRound(
          englishVerse: clause.englishVerse,
          tokens: brokenTokens,
          stressedTokens: brokenStressed,
          imposterIndex: targetIdx,
          correctWord: originalStressed,
          repairOptions: repairOptions,
        ),
      );
    }
    return rounds;
  }

  List<ClauseMemoryItem> generateVanishingEchoRounds(
    int count, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final copy = List<ClauseMemoryItem>.from(_clauses)..shuffle(rng);
    return copy.take(math.min(count, copy.length)).toList(growable: false);
  }

  List<PathOfLightRound> generatePathOfLightRounds(
    int count, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final copy = List<ClauseMemoryItem>.from(_clauses)..shuffle(rng);
    final rounds = <PathOfLightRound>[];

    for (var i = 0; i < count; i++) {
      final clause = copy[i % copy.length];
      final targetWords = clause.stressedWords.take(6).toList();
      final decoyPool = _wordPairs
          .map((w) => w.stressed)
          .where((w) => !targetWords.contains(w))
          .toList()
        ..shuffle(rng);

      final gridEntries = <({String word, int order})>[
        for (var idx = 0; idx < targetWords.length; idx++)
          (word: targetWords[idx], order: idx),
        for (var d = 0; d < 16 - targetWords.length; d++)
          (word: decoyPool[d % decoyPool.length], order: -1),
      ]..shuffle(rng);

      final pathIndices = <int>[];
      for (var order = 0; order < targetWords.length; order++) {
        pathIndices.add(gridEntries.indexWhere((e) => e.order == order));
      }

      rounds.add(
        PathOfLightRound(
          englishVerse: clause.englishVerse,
          targetWords: targetWords,
          gridWords: gridEntries.map((e) => e.word).toList(growable: false),
          targetPathIndices: pathIndices,
        ),
      );
    }
    return rounds;
  }

  static const List<WordPairItem> _defaultWordPairs = [
    WordPairItem(russian: 'Бог', stressed: 'Бог', english: 'God', category: 'concept'),
    WordPairItem(russian: 'свет', stressed: 'свет', english: 'light', rootId: 'svet'),
    WordPairItem(russian: 'небо', stressed: 'не́бо', english: 'heaven', category: 'nature'),
    WordPairItem(russian: 'земля', stressed: 'земля́', english: 'earth', category: 'nature'),
    WordPairItem(russian: 'слово', stressed: 'сло́во', english: 'word', rootId: 'slov'),
    WordPairItem(russian: 'жизнь', stressed: 'жизнь', english: 'life', rootId: 'zhiv'),
    WordPairItem(russian: 'любовь', stressed: 'любо́вь', english: 'love', rootId: 'lyub'),
    WordPairItem(russian: 'мир', stressed: 'мир', english: 'peace', rootId: 'mir'),
    WordPairItem(russian: 'вера', stressed: 'ве́ра', english: 'faith', rootId: 'ver'),
    WordPairItem(russian: 'надежда', stressed: 'наде́жда', english: 'hope', category: 'virtue'),
    WordPairItem(russian: 'истина', stressed: 'и́стина', english: 'truth', category: 'concept'),
    WordPairItem(russian: 'путь', stressed: 'путь', english: 'way / path', category: 'concept'),
    WordPairItem(russian: 'дух', stressed: 'дух', english: 'spirit', rootId: 'dukh'),
    WordPairItem(russian: 'душа', stressed: 'душа́', english: 'soul', rootId: 'dukh'),
    WordPairItem(russian: 'сердце', stressed: 'се́рдце', english: 'heart', category: 'body'),
    WordPairItem(russian: 'вода', stressed: 'вода́', english: 'water', category: 'nature'),
    WordPairItem(russian: 'хлеб', stressed: 'хлеб', english: 'bread', category: 'daily'),
    WordPairItem(russian: 'пастырь', stressed: 'па́стырь', english: 'shepherd', category: 'role'),
    WordPairItem(russian: 'благодать', stressed: 'благода́ть', english: 'grace', rootId: 'blag'),
    WordPairItem(russian: 'спасение', stressed: 'спасе́ние', english: 'salvation', rootId: 'spas'),
    WordPairItem(russian: 'слава', stressed: 'сла́ва', english: 'glory', category: 'worship'),
    WordPairItem(russian: 'молитва', stressed: 'моли́тва', english: 'prayer', category: 'worship'),
    WordPairItem(russian: 'святой', stressed: 'свято́й', english: 'holy', rootId: 'svyat'),
    WordPairItem(russian: 'праведный', stressed: 'пра́ведный', english: 'righteous', rootId: 'prav'),
    WordPairItem(russian: 'Господь', stressed: 'Госпо́дь', english: 'Lord', category: 'concept'),
    WordPairItem(russian: 'начало', stressed: 'нача́ло', english: 'beginning', category: 'concept'),
    WordPairItem(russian: 'мудрость', stressed: 'му́дрость', english: 'wisdom', category: 'virtue'),
    WordPairItem(russian: 'радость', stressed: 'ра́дость', english: 'joy', category: 'virtue'),
  ];

  static const List<RootIslandData> _defaultRoots = [
    RootIslandData(
      rootId: 'svet',
      rootDisplay: '-СВЕТ-',
      coreMeaning: 'light / shine',
      patterns: ['свет', 'свещ', 'свеч'],
      members: [
        WordPairItem(russian: 'свет', stressed: 'свет', english: 'light', rootId: 'svet'),
        WordPairItem(russian: 'светить', stressed: 'свети́ть', english: 'to shine', rootId: 'svet'),
        WordPairItem(russian: 'светильник', stressed: 'свети́льник', english: 'lamp', rootId: 'svet'),
        WordPairItem(russian: 'светлый', stressed: 'све́тлый', english: 'bright', rootId: 'svet'),
      ],
    ),
    RootIslandData(
      rootId: 'blag',
      rootDisplay: '-БЛАГ-',
      coreMeaning: 'good / blessing',
      patterns: ['благ', 'блаж'],
      members: [
        WordPairItem(russian: 'благо', stressed: 'бла́го', english: 'good', rootId: 'blag'),
        WordPairItem(russian: 'благодать', stressed: 'благода́ть', english: 'grace', rootId: 'blag'),
        WordPairItem(russian: 'благословить', stressed: 'благослови́ть', english: 'to bless', rootId: 'blag'),
        WordPairItem(russian: 'благодарить', stressed: 'благодари́ть', english: 'to thank', rootId: 'blag'),
      ],
    ),
    RootIslandData(
      rootId: 'mir',
      rootDisplay: '-МИР-',
      coreMeaning: 'peace / world',
      patterns: ['мир'],
      members: [
        WordPairItem(russian: 'мир', stressed: 'мир', english: 'peace', rootId: 'mir'),
        WordPairItem(russian: 'мирный', stressed: 'ми́рный', english: 'peaceful', rootId: 'mir'),
        WordPairItem(russian: 'примирить', stressed: 'примири́ть', english: 'to reconcile', rootId: 'mir'),
        WordPairItem(russian: 'миротворец', stressed: 'миротво́рец', english: 'peacemaker', rootId: 'mir'),
      ],
    ),
    RootIslandData(
      rootId: 'zhiv',
      rootDisplay: '-ЖИВ-',
      coreMeaning: 'life / live',
      patterns: ['жив', 'жиз'],
      members: [
        WordPairItem(russian: 'жизнь', stressed: 'жизнь', english: 'life', rootId: 'zhiv'),
        WordPairItem(russian: 'живой', stressed: 'живо́й', english: 'living', rootId: 'zhiv'),
        WordPairItem(russian: 'жить', stressed: 'жить', english: 'to live', rootId: 'zhiv'),
        WordPairItem(russian: 'оживить', stressed: 'оживи́ть', english: 'give life', rootId: 'zhiv'),
      ],
    ),
  ];

  static const List<ClauseMemoryItem> _defaultClauses = [
    ClauseMemoryItem(
      englishVerse: 'In the beginning God created heaven and earth',
      russianWords: ['В', 'начале', 'сотворил', 'Бог', 'небо', 'и', 'землю'],
      stressedWords: ['В', 'нача́ле', 'сотвори́л', 'Бог', 'не́бо', 'и', 'зе́млю'],
    ),
    ClauseMemoryItem(
      englishVerse: 'God said: let there be light',
      russianWords: ['И', 'сказал', 'Бог:', 'да', 'будет', 'свет'],
      stressedWords: ['И', 'сказа́л', 'Бог:', 'да', 'бу́дет', 'свет'],
    ),
    ClauseMemoryItem(
      englishVerse: 'The Lord is my shepherd',
      russianWords: ['Господь', 'Пастырь', 'мой', 'я', 'ни', 'в', 'чём'],
      stressedWords: ['Госпо́дь', 'Па́стырь', 'мой', 'я', 'ни', 'в', 'чём'],
    ),
    ClauseMemoryItem(
      englishVerse: 'In the beginning was the Word',
      russianWords: ['В', 'начале', 'было', 'Слово'],
      stressedWords: ['В', 'нача́ле', 'бы́ло', 'Сло́во'],
    ),
    ClauseMemoryItem(
      englishVerse: 'The light shines in the darkness',
      russianWords: ['И', 'свет', 'во', 'тьме', 'светит'],
      stressedWords: ['И', 'свет', 'во', 'тьме', 'све́тит'],
    ),
    ClauseMemoryItem(
      englishVerse: 'I am the way and the truth',
      russianWords: ['Я', 'есмь', 'путь', 'и', 'истина', 'и', 'жизнь'],
      stressedWords: ['Я', 'есмь', 'путь', 'и', 'и́стина', 'и', 'жизнь'],
    ),
    ClauseMemoryItem(
      englishVerse: 'God is love',
      russianWords: ['Бог', 'есть', 'любовь'],
      stressedWords: ['Бог', 'есть', 'любо́вь'],
    ),
    ClauseMemoryItem(
      englishVerse: 'Your word is a lamp for my feet',
      russianWords: ['Слово', 'Твоё', 'светильник', 'ноге', 'моей'],
      stressedWords: ['Сло́во', 'Твоё', 'свети́льник', 'ноге́', 'моей'],
    ),
  ];
}

final brainGameContentProvider = FutureProvider<BrainGameContentProvider>((ref) {
  return BrainGameContentProvider.loadFromAssets();
});
