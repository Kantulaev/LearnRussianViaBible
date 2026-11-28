import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum BrainDomain {
  reflexSpeed(
    id: 'reflex_speed',
    label: 'Reflex & Speed',
    colorValue: 0xFF0EA5E9,
  ),
  memory(
    id: 'memory',
    label: 'Memory',
    colorValue: 0xFF8B5CF6,
  ),
  auditory(
    id: 'auditory',
    label: 'Auditory',
    colorValue: 0xFF10B981,
  ),
  logicRoots(
    id: 'logic_roots',
    label: 'Logic & Roots',
    colorValue: 0xFFF59E0B,
  ),
  spelling(
    id: 'spelling',
    label: 'Spelling',
    colorValue: 0xFFEC4899,
  ),
  readingContext(
    id: 'reading_context',
    label: 'Reading & Context',
    colorValue: 0xFF6366F1,
  );

  const BrainDomain({
    required this.id,
    required this.label,
    required this.colorValue,
  });

  final String id;
  final String label;
  final int colorValue;

  Color get color => Color(colorValue);

  static BrainDomain? fromId(String id) {
    for (final d in values) {
      if (d.id == id) return d;
    }
    return null;
  }
}

enum MiniGameType {
  wordRain(
    id: 'word_rain',
    title: 'Word Rain',
    subtitle: 'Catch falling mana droplets matching the meaning',
    domain: BrainDomain.reflexSpeed,
    icon: LucideIcons.cloudRain,
    gradientHexA: 0xFF0EA5E9,
    gradientHexB: 0xFF2563EB,
  ),
  scriptureFlip(
    id: 'scripture_flip',
    title: 'Scripture Flip',
    subtitle: '3D memory blitz matching Russian & English cards',
    domain: BrainDomain.memory,
    icon: LucideIcons.layers,
    gradientHexA: 0xFF8B5CF6,
    gradientHexB: 0xFF6D28D9,
  ),
  oddWordOut(
    id: 'odd_word_out',
    title: 'Odd Word Out',
    subtitle: 'Spot the intruder among shared roots & themes',
    domain: BrainDomain.logicRoots,
    icon: LucideIcons.sparkles,
    gradientHexA: 0xFFF59E0B,
    gradientHexB: 0xFFEA580C,
  ),
  echoSniper(
    id: 'echo_sniper',
    title: 'Echo Sniper',
    subtitle: 'Hear Russian audio & snipe the drifting target orb',
    domain: BrainDomain.auditory,
    icon: LucideIcons.radio,
    gradientHexA: 0xFF10B981,
    gradientHexB: 0xFF0D9488,
  ),
  rootSorter(
    id: 'root_sorter',
    title: 'Root Bridge Sorter',
    subtitle: 'Swipe words fast into their matching root islands',
    domain: BrainDomain.logicRoots,
    icon: LucideIcons.gitBranch,
    gradientHexA: 0xFFF59E0B,
    gradientHexB: 0xFFD97706,
  ),
  verseBlitz(
    id: 'verse_blitz',
    title: 'Verse Blitz',
    subtitle: '45s neon rush: true or false pairs at high speed',
    domain: BrainDomain.reflexSpeed,
    icon: LucideIcons.zap,
    gradientHexA: 0xFF06B6D4,
    gradientHexB: 0xFF3B82F6,
  ),
  scrollScramble(
    id: 'scroll_scramble',
    title: 'Scroll Scramble',
    subtitle: 'Assemble kinetic Cyrillic runes to spell the word',
    domain: BrainDomain.spelling,
    icon: LucideIcons.wandSparkles,
    gradientHexA: 0xFFEC4899,
    gradientHexB: 0xFFDB2777,
  ),
  verseDetective(
    id: 'verse_detective',
    title: 'Verse Detective',
    subtitle: 'Hunt the imposter word & restore the Scripture verse',
    domain: BrainDomain.readingContext,
    icon: LucideIcons.searchCheck,
    gradientHexA: 0xFF6366F1,
    gradientHexB: 0xFF4F46E5,
  ),
  vanishingEcho(
    id: 'vanishing_echo',
    title: 'Vanishing Echo',
    subtitle: 'Memorize the verse before it dissolves into dust',
    domain: BrainDomain.memory,
    icon: LucideIcons.hourglass,
    gradientHexA: 0xFFA855F7,
    gradientHexB: 0xFF7C3AED,
  ),
  pathOfLight(
    id: 'path_of_light',
    title: 'Path of Light',
    subtitle: 'Ignite golden energy beams across the 4x4 verse grid',
    domain: BrainDomain.readingContext,
    icon: LucideIcons.route,
    gradientHexA: 0xFF4F46E5,
    gradientHexB: 0xFF0EA5E9,
  );

  const MiniGameType({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.domain,
    required this.icon,
    required this.gradientHexA,
    required this.gradientHexB,
  });

  final String id;
  final String title;
  final String subtitle;
  final BrainDomain domain;
  final IconData icon;
  final int gradientHexA;
  final int gradientHexB;

  Color get colorA => Color(gradientHexA);
  Color get colorB => Color(gradientHexB);

  static MiniGameType? fromId(String id) {
    for (final g in values) {
      if (g.id == id) return g;
    }
    return null;
  }
}

@immutable
class WordPairItem {
  const WordPairItem({
    required this.russian,
    required this.stressed,
    required this.english,
    this.transliteration = '',
    this.category = '',
    this.rootId = '',
  });

  final String russian;
  final String stressed;
  final String english;
  final String transliteration;
  final String category;
  final String rootId;
}

@immutable
class RootIslandData {
  const RootIslandData({
    required this.rootId,
    required this.rootDisplay,
    required this.coreMeaning,
    required this.patterns,
    required this.members,
  });

  final String rootId;
  final String rootDisplay;
  final String coreMeaning;
  final List<String> patterns;
  final List<WordPairItem> members;
}

@immutable
class OddWordRound {
  const OddWordRound({
    required this.options,
    required this.intruderIndex,
    required this.ruleExplanation,
  });

  final List<WordPairItem> options;
  final int intruderIndex;
  final String ruleExplanation;
}

@immutable
class RootSorterCardItem {
  const RootSorterCardItem({
    required this.word,
    required this.leftRoot,
    required this.rightRoot,
    required this.belongsLeft,
  });

  final WordPairItem word;
  final RootIslandData leftRoot;
  final RootIslandData rightRoot;
  final bool belongsLeft;
}

@immutable
class VerseBlitzCard {
  const VerseBlitzCard({
    required this.russianStressed,
    required this.englishShown,
    required this.actualEnglish,
    required this.isTrueMatch,
  });

  final String russianStressed;
  final String englishShown;
  final String actualEnglish;
  final bool isTrueMatch;
}

@immutable
class DetectiveRound {
  const DetectiveRound({
    required this.englishVerse,
    required this.tokens,
    required this.stressedTokens,
    required this.imposterIndex,
    required this.correctWord,
    required this.repairOptions,
  });

  final String englishVerse;
  final List<String> tokens;
  final List<String> stressedTokens;
  final int imposterIndex;
  final String correctWord;
  final List<String> repairOptions;
}

@immutable
class ClauseMemoryItem {
  const ClauseMemoryItem({
    required this.englishVerse,
    required this.russianWords,
    required this.stressedWords,
  });

  final String englishVerse;
  final List<String> russianWords;
  final List<String> stressedWords;

  String get plainSentence => russianWords.join(' ');
}

@immutable
class PathOfLightRound {
  const PathOfLightRound({
    required this.englishVerse,
    required this.targetWords,
    required this.gridWords,
    required this.targetPathIndices,
  });

  final String englishVerse;
  final List<String> targetWords;
  final List<String> gridWords; // 16 tiles for 4x4
  final List<int> targetPathIndices;
}

@immutable
class BrainStatsState {
  const BrainStatsState({
    this.skillLevels = const {},
    this.bestScores = const {},
    this.gamesPlayed = const {},
    this.totalArcadeXp = 0,
    this.dailyMixCount = 0,
  });

  final Map<BrainDomain, double> skillLevels;
  final Map<MiniGameType, int> bestScores;
  final Map<MiniGameType, int> gamesPlayed;
  final int totalArcadeXp;
  final int dailyMixCount;

  double skillFor(BrainDomain domain) => skillLevels[domain] ?? 0.0;
  int bestScoreFor(MiniGameType game) => bestScores[game] ?? 0;
  int playsFor(MiniGameType game) => gamesPlayed[game] ?? 0;

  BrainStatsState copyWith({
    Map<BrainDomain, double>? skillLevels,
    Map<MiniGameType, int>? bestScores,
    Map<MiniGameType, int>? gamesPlayed,
    int? totalArcadeXp,
    int? dailyMixCount,
  }) {
    return BrainStatsState(
      skillLevels: skillLevels ?? this.skillLevels,
      bestScores: bestScores ?? this.bestScores,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      totalArcadeXp: totalArcadeXp ?? this.totalArcadeXp,
      dailyMixCount: dailyMixCount ?? this.dailyMixCount,
    );
  }
}
