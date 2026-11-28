import 'package:material_ui/material_ui.dart';

/// 10 Biblical Ranks automatically unlocked as learners advance through
/// Levels 1–20+.
@immutable
class BiblicalRankTier {
  const BiblicalRankTier({
    required this.id,
    required this.title,
    required this.minLevel,
    required this.maxLevel,
    required this.accentColor,
    required this.verseMotto,
  });

  final String id;
  final String title;
  final int minLevel;
  final int maxLevel;
  final Color accentColor;
  final String verseMotto;
}

abstract final class BiblicalRanks {
  static const List<BiblicalRankTier> tiers = [
    BiblicalRankTier(
      id: 'seeker_of_light',
      title: 'Seeker of Light',
      minLevel: 1,
      maxLevel: 2,
      accentColor: Color(0xFF3A82A8),
      verseMotto: '«Да будет свет!» · Let there be light',
    ),
    BiblicalRankTier(
      id: 'young_shepherd',
      title: 'Young Shepherd',
      minLevel: 3,
      maxLevel: 4,
      accentColor: Color(0xFF2F8F6B),
      verseMotto: '«Господь — Пастырь мой» · The Lord is my shepherd',
    ),
    BiblicalRankTier(
      id: 'keeper_of_scroll',
      title: 'Keeper of the Scroll',
      minLevel: 5,
      maxLevel: 6,
      accentColor: Color(0xFFD9822B),
      verseMotto: '«В начале было Слово» · In the beginning was the Word',
    ),
    BiblicalRankTier(
      id: 'peacemaker',
      title: 'Peacemaker',
      minLevel: 7,
      maxLevel: 8,
      accentColor: Color(0xFF2E8B8B),
      verseMotto: '«Блаженны миротворцы» · Blessed are the peacemakers',
    ),
    BiblicalRankTier(
      id: 'psalmist',
      title: 'Psalmist',
      minLevel: 9,
      maxLevel: 10,
      accentColor: Color(0xFF8265A7),
      verseMotto: '«Всегда радуйтесь» · Always rejoice',
    ),
    BiblicalRankTier(
      id: 'traveler_of_galilee',
      title: 'Traveler of Galilee',
      minLevel: 11,
      maxLevel: 12,
      accentColor: Color(0xFF0EA5E9),
      verseMotto: '«Познаете истину» · You will know the truth',
    ),
    BiblicalRankTier(
      id: 'sower_of_word',
      title: 'Sower of the Word',
      minLevel: 13,
      maxLevel: 14,
      accentColor: Color(0xFF5E8B57),
      verseMotto: '«Несите бремена друг друга» · Carry one another',
    ),
    BiblicalRankTier(
      id: 'voice_of_wisdom',
      title: 'Voice of Wisdom',
      minLevel: 15,
      maxLevel: 16,
      accentColor: Color(0xFFC86D51),
      verseMotto: '«Кроткий ответ» · A gentle answer turns away wrath',
    ),
    BiblicalRankTier(
      id: 'bearer_of_grace',
      title: 'Bearer of Grace',
      minLevel: 17,
      maxLevel: 18,
      accentColor: Color(0xFF9A5B7A),
      verseMotto: '«Любовь никогда не перестаёт» · Love never fails',
    ),
    BiblicalRankTier(
      id: 'master_of_word',
      title: 'Master of the Word',
      minLevel: 19,
      maxLevel: 99,
      accentColor: Color(0xFFD99B26),
      verseMotto: '«Слово Божие живо и действенно» · Living and active Word',
    ),
  ];

  static BiblicalRankTier forLevel(int level) {
    final l = level < 1 ? 1 : level;
    for (final tier in tiers) {
      if (l >= tier.minLevel && l <= tier.maxLevel) {
        return tier;
      }
    }
    return tiers.last;
  }

  static List<BiblicalRankTier> unlockedUpTo(int level) =>
      tiers.where((t) => level >= t.minLevel).toList(growable: false);

  static BiblicalRankTier byId(String? id) {
    for (final t in tiers) {
      if (t.id == id) return t;
    }
    return tiers.first;
  }
}
