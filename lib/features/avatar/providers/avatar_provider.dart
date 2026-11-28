import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/app_database.dart';
import '../../bible_api/providers/bible_providers.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/avatar_models.dart';

/// Optional synchronous initial avatar configuration loaded in `main.dart`.
final initialAvatarConfigProvider = Provider<UserAvatarConfig>((ref) {
  return const UserAvatarConfig();
});

/// Manages the player's customized Biblical hero, tunic dye, animated prop,
/// aura frame, and Biblical Rank display title with Sembast + SharedPreferences persistence.
class AvatarConfigNotifier extends Notifier<UserAvatarConfig> {
  static const String storageKey = 'avatar_config_v1';

  @override
  UserAvatarConfig build() => ref.read(initialAvatarConfigProvider);

  AppDatabase? get _dbOrNull {
    try {
      return ref.read(appDatabaseProvider);
    } catch (_) {
      return null;
    }
  }

  SharedPreferences? get _prefsOrNull {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save(UserAvatarConfig next) async {
    state = next;
    final jsonMap = next.toJson();
    final db = _dbOrNull;
    if (db != null) {
      await db.saveProgressJson(storageKey, jsonMap);
    }
    final prefs = _prefsOrNull;
    if (prefs != null) {
      await prefs.setString(storageKey, jsonEncode(jsonMap));
    }
  }

  Future<void> setHero(BiblicalHeroId hero) async {
    await _save(state.copyWith(hero: hero));
  }

  Future<void> setTunic(AvatarTunicDye tunic) async {
    await _save(state.copyWith(tunic: tunic));
  }

  Future<void> setProp(AvatarProp prop) async {
    await _save(state.copyWith(prop: prop));
  }

  Future<void> setFrame(AvatarFrame frame) async {
    await _save(state.copyWith(frame: frame));
  }

  Future<void> setRankTitle(String rankId) async {
    await _save(state.copyWith(selectedRankId: rankId));
  }

  Future<void> setPlayerName(String name) async {
    await _save(state.copyWith(playerName: name.trim()));
  }

  /// Equips any cosmetic ID returned by level-up, achievements, or Unit Chests.
  Future<void> equipById(String cosmeticId) async {
    if (cosmeticId.startsWith('hero_')) {
      final h = BiblicalHeroId.fromId(cosmeticId.substring(5));
      await setHero(h);
      return;
    }
    for (final t in AvatarTunicDye.values) {
      if (t.id == cosmeticId) {
        await setTunic(t);
        return;
      }
    }
    for (final p in AvatarProp.values) {
      if (p.id == cosmeticId) {
        await setProp(p);
        return;
      }
    }
    for (final f in AvatarFrame.values) {
      if (f.id == cosmeticId) {
        await setFrame(f);
        return;
      }
    }
  }

  Future<void> inspireCompanion({math.Random? random}) async {
    final prog = ref.read(progressionProvider);
    final inspired = state.inspireRandom(prog, random: random);
    await _save(inspired);
  }
}

final avatarConfigProvider =
    NotifierProvider<AvatarConfigNotifier, UserAvatarConfig>(
  AvatarConfigNotifier.new,
);
