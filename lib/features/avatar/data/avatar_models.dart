import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../learning_path/data/progression_models.dart';
import '../../progression/data/biblical_ranks.dart';

/// 8 strictly Biblical animated heroes available in the Avatar Studio and
/// across the learning experience.
enum BiblicalHeroId {
  lamb(
    id: 'lamb',
    displayName: 'Barnaby the Little Lamb',
    role: 'Gentle Shepherd Companion',
    minLevel: 1,
    requiredUnitNumber: null,
    unlockLabel: 'Unlocked from Level 1',
    boopPhrases: [
      'You’ve got this!',
      'Every verse brings light!',
      'Tap any word to hear it!',
      'Baa-rilliant progress!',
    ],
  ),
  shepherd(
    id: 'shepherd',
    displayName: 'Young Shepherd',
    role: 'Keeper of the Flock',
    minLevel: 1,
    requiredUnitNumber: null,
    unlockLabel: 'Unlocked from Level 1',
    boopPhrases: [
      'Guided beside still waters!',
      'Steady and joyful!',
      'Every Russian word is a step!',
    ],
  ),
  noah(
    id: 'noah',
    displayName: 'Noah',
    role: 'Builder of Faith',
    minLevel: 2,
    requiredUnitNumber: 1,
    unlockLabel: 'Unlocks at Level 2 or Unit 1',
    boopPhrases: [
      'Steady steps build wisdom!',
      'In the beginning — В начале!',
      'Keep your streak sailing!',
    ],
  ),
  ruth(
    id: 'ruth',
    displayName: 'Ruth',
    role: 'Faithful Gleaner',
    minLevel: 4,
    requiredUnitNumber: 2,
    unlockLabel: 'Unlocks at Level 4 or Unit 2',
    boopPhrases: [
      'Kindness in every word!',
      'You’re reading real Scripture!',
      'Try reading it aloud!',
    ],
  ),
  david(
    id: 'david',
    displayName: 'Young David',
    role: 'Sweet Psalmist',
    minLevel: 6,
    requiredUnitNumber: 3,
    unlockLabel: 'Unlocks at Level 6 or Unit 3',
    boopPhrases: [
      'Sing it with joy!',
      'Notice the rhythm in Russian!',
      'Great ear for melody!',
    ],
  ),
  esther(
    id: 'esther',
    displayName: 'Queen Esther',
    role: 'Courage & Grace',
    minLevel: 8,
    requiredUnitNumber: 5,
    unlockLabel: 'Unlocks at Level 8 or Unit 5',
    boopPhrases: [
      'For such a time as this!',
      'Graceful courage wins the day!',
      'Speak truth boldly!',
    ],
  ),
  daniel(
    id: 'daniel',
    displayName: 'Daniel',
    role: 'Wisdom & Prayer',
    minLevel: 11,
    requiredUnitNumber: 7,
    unlockLabel: 'Unlocks at Level 11 or Unit 7',
    boopPhrases: [
      'Faithful three times daily!',
      'Seek wisdom in peace!',
      'Unshakable focus!',
    ],
  ),
  peter(
    id: 'peter',
    displayName: 'Peter the Fisherman',
    role: 'Galilean Rock',
    minLevel: 14,
    requiredUnitNumber: 9,
    unlockLabel: 'Unlocks at Level 14 or Unit 9',
    boopPhrases: [
      'Cast the net into deep waters!',
      'Strong faith, open heart!',
      'Master every Russian verse!',
    ],
  );

  const BiblicalHeroId({
    required this.id,
    required this.displayName,
    required this.role,
    required this.minLevel,
    required this.requiredUnitNumber,
    required this.unlockLabel,
    required this.boopPhrases,
  });

  final String id;
  final String displayName;
  final String role;
  final int minLevel;
  final int? requiredUnitNumber;
  final String unlockLabel;
  final List<String> boopPhrases;

  static BiblicalHeroId fromId(String? raw) {
    for (final v in values) {
      if (v.id == raw) return v;
    }
    return BiblicalHeroId.lamb;
  }

  static BiblicalHeroId forUnit({
    required String bookUsfm,
    int? unitNumber,
  }) {
    final upper = bookUsfm.toUpperCase();
    if (upper == 'PSA' || upper == 'PRO' || upper == 'ECC' || upper == 'ISA') {
      return BiblicalHeroId.david;
    }
    if (upper == 'GEN' || upper == 'EXO' || upper == 'DEU') {
      return BiblicalHeroId.noah;
    }
    if (upper == 'RUT' ||
        upper == 'JHN' ||
        upper == 'LUK' ||
        upper == 'MRK' ||
        upper == 'ACT') {
      return BiblicalHeroId.ruth;
    }
    if (unitNumber == 1) return BiblicalHeroId.noah;
    if (unitNumber == 2) return BiblicalHeroId.ruth;
    if (unitNumber == 3) return BiblicalHeroId.david;
    return BiblicalHeroId.lamb;
  }
}

/// 6 warm Biblical tunic dyes / accent palettes.
enum AvatarTunicDye {
  sunlitLinen(
    id: 'tunic_sunlit_linen',
    label: 'Sunlit Linen',
    primary: Color(0xFFF6ECD9),
    trim: Color(0xFFD99B26),
    minLevel: 1,
    requiredAchievementId: null,
    unlockLabel: 'Starter Palette (Free)',
  ),
  galileanBlue(
    id: 'tunic_galilean_blue',
    label: 'Galilean Blue',
    primary: Color(0xFF3A82A8),
    trim: Color(0xFF93C5FD),
    minLevel: 1,
    requiredAchievementId: null,
    unlockLabel: 'Starter Palette (Free)',
  ),
  oliveMeadow(
    id: 'tunic_olive_meadow',
    label: 'Olive Meadow',
    primary: Color(0xFF2F8F6B),
    trim: Color(0xFFA7F3D0),
    minLevel: 3,
    requiredAchievementId: null,
    unlockLabel: 'Unlocks at Level 3',
  ),
  terracottaClay(
    id: 'tunic_terracotta_clay',
    label: 'Terracotta Clay',
    primary: Color(0xFFC86D51),
    trim: Color(0xFFFDE68A),
    minLevel: 5,
    requiredAchievementId: null,
    unlockLabel: 'Unlocks at Level 5',
  ),
  royalPurple(
    id: 'tunic_royal_purple',
    label: 'Royal Purple',
    primary: Color(0xFF7C5AA6),
    trim: Color(0xFFFBBF24),
    minLevel: 7,
    requiredAchievementId: 'master_of_circle',
    unlockLabel: 'Unlocks at Level 7 or "Master of the Circle"',
  ),
  honeyGold(
    id: 'tunic_honey_gold',
    label: 'Honey Gold',
    primary: Color(0xFFD99B26),
    trim: Color(0xFFFFF8EC),
    minLevel: 10,
    requiredAchievementId: 'word_root_scholar',
    unlockLabel: 'Unlocks at Level 10 or "Word Root Scholar"',
  );

  const AvatarTunicDye({
    required this.id,
    required this.label,
    required this.primary,
    required this.trim,
    required this.minLevel,
    required this.requiredAchievementId,
    required this.unlockLabel,
  });

  final String id;
  final String label;
  final Color primary;
  final Color trim;
  final int minLevel;
  final String? requiredAchievementId;
  final String unlockLabel;

  static AvatarTunicDye fromId(String? raw) {
    for (final v in values) {
      if (v.id == raw) return v;
    }
    return AvatarTunicDye.galileanBlue;
  }
}

/// 8 animated Biblical companion props.
enum AvatarProp {
  shepherdStaff(
    id: 'prop_shepherd_staff',
    label: 'Shepherd’s Staff',
    minLevel: 1,
    requiredAchievementId: null,
    unlockLabel: 'Starter Prop (Free)',
  ),
  whiteDove(
    id: 'prop_white_dove',
    label: 'White Dove',
    minLevel: 1,
    requiredAchievementId: null,
    unlockLabel: 'Starter Prop (Free)',
  ),
  oliveBranch(
    id: 'prop_olive_branch',
    label: 'Olive Branch',
    minLevel: 2,
    requiredAchievementId: null,
    unlockLabel: 'Unlocks at Level 2',
  ),
  clayOilLamp(
    id: 'prop_clay_oil_lamp',
    label: 'Clay Oil Lamp',
    minLevel: 4,
    requiredAchievementId: 'gentle_persistence',
    unlockLabel: 'Unlocks at Level 4 or "Gentle Persistence"',
  ),
  ancientScroll(
    id: 'prop_ancient_scroll',
    label: 'Ancient Scroll',
    minLevel: 5,
    requiredAchievementId: 'scripture_explorer',
    unlockLabel: 'Unlocks at Level 5 or "Scripture Explorer"',
  ),
  goldenHarp(
    id: 'prop_golden_harp',
    label: 'Golden Harp',
    minLevel: 6,
    requiredAchievementId: 'davids_melody',
    unlockLabel: 'Unlocks at Level 6 or "David\'s Melody"',
  ),
  mustardSprout(
    id: 'prop_mustard_sprout',
    label: 'Mustard Sprout',
    minLevel: 8,
    requiredAchievementId: 'memory_keeper',
    unlockLabel: 'Unlocks at Level 8 or "Memory Keeper"',
  ),
  galileanSailboat(
    id: 'prop_galilean_sailboat',
    label: 'Galilean Sailboat',
    minLevel: 9,
    requiredAchievementId: 'sharp_mind',
    unlockLabel: 'Unlocks at Level 9 or "Sharp Mind"',
  );

  const AvatarProp({
    required this.id,
    required this.label,
    required this.minLevel,
    required this.requiredAchievementId,
    required this.unlockLabel,
  });

  final String id;
  final String label;
  final int minLevel;
  final String? requiredAchievementId;
  final String unlockLabel;

  static AvatarProp fromId(String? raw) {
    for (final v in values) {
      if (v.id == raw) return v;
    }
    return AvatarProp.whiteDove;
  }
}

/// 6 animated medallion frames & living background auras.
enum AvatarFrame {
  warmParchmentGlow(
    id: 'frame_warm_parchment',
    label: 'Warm Parchment Glow',
    primary: Color(0xFFF6ECD9),
    secondary: Color(0xFFD9B277),
    minLevel: 1,
    requiredAchievementId: null,
    unlockLabel: 'Starter Aura (Free)',
  ),
  morningSunbeams(
    id: 'frame_morning_sunbeams',
    label: 'Morning Sunbeams',
    primary: Color(0xFFFDE68A),
    secondary: Color(0xFFF59E0B),
    minLevel: 2,
    requiredAchievementId: 'first_light',
    unlockLabel: 'Unlocks at Level 2 or "First Light"',
  ),
  oliveWreath(
    id: 'frame_olive_wreath',
    label: 'Olive Wreath',
    primary: Color(0xFFBBF7D0),
    secondary: Color(0xFF2F8F6B),
    minLevel: 4,
    requiredAchievementId: 'olive_peace',
    unlockLabel: 'Unlocks at Level 4 or "Olive Peace"',
  ),
  starryBethlehemNight(
    id: 'frame_starry_bethlehem',
    label: 'Starry Bethlehem Night',
    primary: Color(0xFF1E3A8A),
    secondary: Color(0xFFFCD34D),
    minLevel: 6,
    requiredAchievementId: 'faithful_path',
    unlockLabel: 'Unlocks at Level 6 or "Faithful Path"',
  ),
  goldenArch(
    id: 'frame_golden_arch',
    label: 'Golden Arch',
    primary: Color(0xFFFEF3C7),
    secondary: Color(0xFFD97706),
    minLevel: 8,
    requiredAchievementId: 'full_arcade',
    unlockLabel: 'Unlocks at Level 8 or "Full Arcade"',
  ),
  candlelightHalo(
    id: 'frame_candlelight_halo',
    label: 'Candlelight Halo',
    primary: Color(0xFFFFEDD5),
    secondary: Color(0xFFEA580C),
    minLevel: 10,
    requiredAchievementId: 'beacon_of_hope',
    unlockLabel: 'Unlocks at Level 10 ("Beacon of Hope")',
  );

  const AvatarFrame({
    required this.id,
    required this.label,
    required this.primary,
    required this.secondary,
    required this.minLevel,
    required this.requiredAchievementId,
    required this.unlockLabel,
  });

  final String id;
  final String label;
  final Color primary;
  final Color secondary;
  final int minLevel;
  final String? requiredAchievementId;
  final String unlockLabel;

  static AvatarFrame fromId(String? raw) {
    for (final v in values) {
      if (v.id == raw) return v;
    }
    return AvatarFrame.warmParchmentGlow;
  }
}

/// Persisted user customization uniting all 5 layers (`hero`, `tunic`, `prop`,
/// `frame`, `selectedRankId`) plus optional display name.
@immutable
class UserAvatarConfig {
  const UserAvatarConfig({
    this.hero = BiblicalHeroId.lamb,
    this.tunic = AvatarTunicDye.galileanBlue,
    this.prop = AvatarProp.whiteDove,
    this.frame = AvatarFrame.warmParchmentGlow,
    this.selectedRankId = 'seeker_of_light',
    this.playerName = '',
  });

  final BiblicalHeroId hero;
  final AvatarTunicDye tunic;
  final AvatarProp prop;
  final AvatarFrame frame;
  final String selectedRankId;
  final String playerName;

  BiblicalRankTier effectiveRank(int level) {
    final chosen = BiblicalRanks.byId(selectedRankId);
    if (level >= chosen.minLevel) return chosen;
    return BiblicalRanks.forLevel(level);
  }

  static bool isHeroUnlocked(
    BiblicalHeroId hero,
    UserProgressionState prog,
  ) {
    if (prog.level >= hero.minLevel ||
        prog.unlockedCosmetics.contains('hero_${hero.id}')) {
      return true;
    }
    if (hero.requiredUnitNumber != null) {
      final unitPrefix = 'u${hero.requiredUnitNumber!.toString().padLeft(2, '0')}_';
      final unitMastered = prog.completedLessons.values.where(
        (r) => r.lessonId.startsWith(unitPrefix) && r.isMastered,
      );
      if (unitMastered.length >= 4 ||
          prog.openedChests.contains('u${hero.requiredUnitNumber}')) {
        return true;
      }
    }
    return false;
  }

  static bool isTunicUnlocked(
    AvatarTunicDye dye,
    UserProgressionState prog,
  ) {
    if (prog.level >= dye.minLevel || prog.unlockedCosmetics.contains(dye.id)) {
      return true;
    }
    final ach = dye.requiredAchievementId;
    return ach != null && prog.unlockedAchievementIds.contains(ach);
  }

  static bool isPropUnlocked(
    AvatarProp prop,
    UserProgressionState prog,
  ) {
    if (prog.level >= prop.minLevel ||
        prog.unlockedCosmetics.contains(prop.id)) {
      return true;
    }
    final ach = prop.requiredAchievementId;
    return ach != null && prog.unlockedAchievementIds.contains(ach);
  }

  static bool isFrameUnlocked(
    AvatarFrame frame,
    UserProgressionState prog,
  ) {
    if (prog.level >= frame.minLevel ||
        prog.unlockedCosmetics.contains(frame.id)) {
      return true;
    }
    final ach = frame.requiredAchievementId;
    return ach != null && prog.unlockedAchievementIds.contains(ach);
  }

  /// Finds the next still-locked cosmetic ID so opening a Unit Treasure Chest
  /// guarantees a fresh unlock.
  static ({String id, String label})? nextLockedCosmeticReward(
    UserProgressionState prog,
  ) {
    for (final h in BiblicalHeroId.values) {
      if (!isHeroUnlocked(h, prog)) {
        return (id: 'hero_${h.id}', label: 'Hero: ${h.displayName}');
      }
    }
    for (final f in AvatarFrame.values) {
      if (!isFrameUnlocked(f, prog)) {
        return (id: f.id, label: 'Frame: ${f.label}');
      }
    }
    for (final p in AvatarProp.values) {
      if (!isPropUnlocked(p, prog)) {
        return (id: p.id, label: 'Prop: ${p.label}');
      }
    }
    for (final t in AvatarTunicDye.values) {
      if (!isTunicUnlocked(t, prog)) {
        return (id: t.id, label: 'Tunic: ${t.label}');
      }
    }
    return null;
  }

  static String? cosmeticDisplayLabel(String id) {
    if (id.startsWith('hero_')) {
      final h = BiblicalHeroId.fromId(id.substring(5));
      return 'Hero · ${h.displayName}';
    }
    for (final t in AvatarTunicDye.values) {
      if (t.id == id) return 'Tunic · ${t.label}';
    }
    for (final p in AvatarProp.values) {
      if (p.id == id) return 'Prop · ${p.label}';
    }
    for (final f in AvatarFrame.values) {
      if (f.id == id) return 'Aura Frame · ${f.label}';
    }
    return null;
  }

  /// Generates a harmonious inspired combination strictly from unlocked items.
  UserAvatarConfig inspireRandom(
    UserProgressionState prog, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final heroes = BiblicalHeroId.values
        .where((h) => isHeroUnlocked(h, prog))
        .toList();
    final tunics = AvatarTunicDye.values
        .where((t) => isTunicUnlocked(t, prog))
        .toList();
    final props =
        AvatarProp.values.where((p) => isPropUnlocked(p, prog)).toList();
    final frames =
        AvatarFrame.values.where((f) => isFrameUnlocked(f, prog)).toList();
    final ranks = BiblicalRanks.unlockedUpTo(prog.level);

    return copyWith(
      hero: heroes.isEmpty ? hero : heroes[rng.nextInt(heroes.length)],
      tunic: tunics.isEmpty ? tunic : tunics[rng.nextInt(tunics.length)],
      prop: props.isEmpty ? prop : props[rng.nextInt(props.length)],
      frame: frames.isEmpty ? frame : frames[rng.nextInt(frames.length)],
      selectedRankId: ranks.isEmpty
          ? selectedRankId
          : ranks[rng.nextInt(ranks.length)].id,
    );
  }

  UserAvatarConfig copyWith({
    BiblicalHeroId? hero,
    AvatarTunicDye? tunic,
    AvatarProp? prop,
    AvatarFrame? frame,
    String? selectedRankId,
    String? playerName,
  }) {
    return UserAvatarConfig(
      hero: hero ?? this.hero,
      tunic: tunic ?? this.tunic,
      prop: prop ?? this.prop,
      frame: frame ?? this.frame,
      selectedRankId: selectedRankId ?? this.selectedRankId,
      playerName: playerName ?? this.playerName,
    );
  }

  factory UserAvatarConfig.fromJson(Map<String, dynamic> json) {
    return UserAvatarConfig(
      hero: BiblicalHeroId.fromId(json['hero']?.toString()),
      tunic: AvatarTunicDye.fromId(json['tunic']?.toString()),
      prop: AvatarProp.fromId(json['prop']?.toString()),
      frame: AvatarFrame.fromId(json['frame']?.toString()),
      selectedRankId:
          (json['selectedRankId'] ?? 'seeker_of_light').toString(),
      playerName: (json['playerName'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'hero': hero.id,
        'tunic': tunic.id,
        'prop': prop.id,
        'frame': frame.id,
        'selectedRankId': selectedRankId,
        'playerName': playerName,
      };

  @override
  bool operator ==(Object other) {
    return other is UserAvatarConfig &&
        other.hero == hero &&
        other.tunic == tunic &&
        other.prop == prop &&
        other.frame == frame &&
        other.selectedRankId == selectedRankId &&
        other.playerName == playerName;
  }

  @override
  int get hashCode =>
      Object.hash(hero, tunic, prop, frame, selectedRankId, playerName);
}
