import 'package:flutter/foundation.dart';

/// Four visual warmth states of the Clay Oil Lamp / Grace Flame.
/// Even in `ember` (`3+` mistakes), the flame NEVER goes out and NEVER locks a lesson.
enum GraceFlameState {
  radiant(
    label: 'Radiant',
    shortDesc: 'Steady bright golden flame',
  ),
  steady(
    label: 'Steady',
    shortDesc: 'Warm amber focus',
  ),
  gentle(
    label: 'Gentle',
    shortDesc: 'Soft candlelight glow',
  ),
  ember(
    label: 'Warm Ember',
    shortDesc: 'Quiet ember — always burning, never blocked',
  );

  const GraceFlameState({
    required this.label,
    required this.shortDesc,
  });

  final String label;
  final String shortDesc;
}

@immutable
class GraceFlameSnapshot {
  const GraceFlameSnapshot({
    this.dimStep = 0,
    this.mistakeCount = 0,
    this.recoveredCount = 0,
    this.persistenceBonusXpEarned = 0,
    this.justDimmedTick = 0,
    this.justRekindledTick = 0,
    this.encouragementText,
  });

  final int dimStep;
  final int mistakeCount;
  final int recoveredCount;
  final int persistenceBonusXpEarned;
  final int justDimmedTick;
  final int justRekindledTick;
  final String? encouragementText;

  /// Never locks out or terminates any lesson regardless of mistakes.
  bool get canContinue => true;

  bool get isRadiantFinish => mistakeCount == 0;

  int get radiantFinishBonusXp => isRadiantFinish ? 10 : 0;

  GraceFlameState get flameState {
    if (dimStep <= 0) return GraceFlameState.radiant;
    if (dimStep == 1) return GraceFlameState.steady;
    if (dimStep == 2) return GraceFlameState.gentle;
    return GraceFlameState.ember;
  }

  GraceFlameSnapshot copyWith({
    int? dimStep,
    int? mistakeCount,
    int? recoveredCount,
    int? persistenceBonusXpEarned,
    int? justDimmedTick,
    int? justRekindledTick,
    String? encouragementText,
    bool clearEncouragement = false,
  }) {
    return GraceFlameSnapshot(
      dimStep: dimStep ?? this.dimStep,
      mistakeCount: mistakeCount ?? this.mistakeCount,
      recoveredCount: recoveredCount ?? this.recoveredCount,
      persistenceBonusXpEarned:
          persistenceBonusXpEarned ?? this.persistenceBonusXpEarned,
      justDimmedTick: justDimmedTick ?? this.justDimmedTick,
      justRekindledTick: justRekindledTick ?? this.justRekindledTick,
      encouragementText: clearEncouragement
          ? null
          : (encouragementText ?? this.encouragementText),
    );
  }
}

/// Pure controller managing the zero-lockout **Grace Flame** ("Lamp of Focus")
/// across lessons and Gentle Review recovery steps.
class GraceFlameController extends ChangeNotifier {
  GraceFlameController([GraceFlameSnapshot initial = const GraceFlameSnapshot()])
      : _state = initial;

  GraceFlameSnapshot _state;
  GraceFlameSnapshot get state => _state;

  GraceFlameState get flameState => _state.flameState;
  bool get canContinue => true;
  bool get isRadiantFinish => _state.isRadiantFinish;
  int get mistakeCount => _state.mistakeCount;
  int get recoveredCount => _state.recoveredCount;
  int get persistenceBonusXpEarned => _state.persistenceBonusXpEarned;

  static const int persistenceBonusPerRecovery = 5;
  static const int radiantFinishBonus = 10;

  static const String defaultMistakeEncouragement =
      'No rush—we\'ll revisit this together at the end!';

  /// Dims the flame by one gentle step (stopping warmly at `ember`) and NEVER
  /// ends the session or locks gameplay.
  void recordMistake({String? customEncouragement}) {
    final nextDim = (_state.dimStep + 1).clamp(0, 3);
    _state = _state.copyWith(
      dimStep: nextDim,
      mistakeCount: _state.mistakeCount + 1,
      justDimmedTick: _state.justDimmedTick + 1,
      encouragementText: customEncouragement ?? defaultMistakeEncouragement,
    );
    notifyListeners();
  }

  /// Rekindles the flame brighter when a user fixes a missed step during
  /// Gentle Review, awarding `+5 Persistence XP`.
  int recordGentleRecovery() {
    final nextDim = (_state.dimStep - 1).clamp(0, 3);
    _state = _state.copyWith(
      dimStep: nextDim,
      recoveredCount: _state.recoveredCount + 1,
      persistenceBonusXpEarned:
          _state.persistenceBonusXpEarned + persistenceBonusPerRecovery,
      justRekindledTick: _state.justRekindledTick + 1,
      encouragementText:
          'Lamp rekindled! +$persistenceBonusPerRecovery Persistence XP',
    );
    notifyListeners();
    return persistenceBonusPerRecovery;
  }

  void reset() {
    _state = const GraceFlameSnapshot();
    notifyListeners();
  }
}
