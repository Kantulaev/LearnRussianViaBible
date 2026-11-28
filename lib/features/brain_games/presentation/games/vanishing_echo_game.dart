import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_providers.dart';
import '../../../../core/audio/ui_sound_service.dart';
import '../../../../core/audio/wav_synth_generator.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/widgets/biblical_mascot_rig.dart';
import '../../../lesson/domain/flexible_answer_validator.dart';
import '../../data/brain_game_models.dart';
import '../widgets/arcade_effects_game.dart';
import '../widgets/mini_game_scaffold.dart';

class VanishingEchoGameView extends ConsumerStatefulWidget {
  const VanishingEchoGameView({
    super.key,
    required this.clauses,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<ClauseMemoryItem> clauses;
  final bool isDailyMix;
  final int? dailyMixStep;
  final int? dailyMixTotal;
  final Future<({int xpAwarded, bool isNewRecord})> Function(
    int score,
    double accuracy,
  ) onComplete;
  final VoidCallback? onNextMixGame;
  final VoidCallback? onClose;

  @override
  ConsumerState<VanishingEchoGameView> createState() =>
      _VanishingEchoGameViewState();
}

class _VanishingEchoGameViewState extends ConsumerState<VanishingEchoGameView>
    with SingleTickerProviderStateMixin {
  late ArcadeEffectsGame _effects;
  late AnimationController _vanishController;
  int _roundIdx = 0;
  bool _vanished = false;
  int _score = 0;
  int _combo = 0;
  int _correct = 0;
  int _attempts = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  String? _feedback;
  MascotEmotion _emotion = MascotEmotion.thinking;

  late List<({int id, String word, bool used})> _chips;
  final List<({int chipId, String word})> _selected = [];

  ClauseMemoryItem? get _clause => widget.clauses.isEmpty
      ? null
      : widget.clauses[_roundIdx % widget.clauses.length];

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.vanishingEcho.colorA,
      secondaryColor: MiniGameType.vanishingEcho.colorB,
    );
    _vanishController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && !_vanished) {
          final arenaSize =
              _effects.hasLayout ? _effects.size : Vector2(360, 420);
          _effects.spawnBurst(
            Vector2(arenaSize.x * 0.5, arenaSize.y * 0.34),
            color: const Color(0xFFA855F7),
            count: 26,
          );
          setState(() => _vanished = true);
        }
      });
    _prepareRound();
  }

  @override
  void dispose() {
    _vanishController.dispose();
    super.dispose();
  }

  void _prepareRound() {
    _selected.clear();
    _feedback = null;
    _vanished = false;
    final clause = _clause;
    if (clause == null) {
      _chips = const [];
      return;
    }

    final words = List<String>.from(clause.stressedWords)..shuffle(math.Random());
    _chips = [
      for (var i = 0; i < words.length; i++)
        (id: i, word: words[i], used: false),
    ];

    final ms = math.max(3000, 4800 - (_roundIdx * 250));
    _vanishController.duration = Duration(milliseconds: ms);
    _vanishController.forward(from: 0);

    ref.read(audioServiceProvider).speak(
          clause.plainSentence,
          languageCode: 'rus',
        );
  }

  void _tapChip(int idx) {
    if (_finished || !_vanished || _chips[idx].used) return;
    ref.read(uiSoundServiceProvider).playChipPick();
    setState(() {
      final c = _chips[idx];
      _chips[idx] = (id: c.id, word: c.word, used: true);
      _selected.add((chipId: c.id, word: c.word));
    });
  }

  void _removePlaced(int idx) {
    if (_finished) return;
    ref.read(uiSoundServiceProvider).playChipReturn();
    setState(() {
      final rem = _selected.removeAt(idx);
      final i = _chips.indexWhere((c) => c.id == rem.chipId);
      if (i >= 0) {
        final c = _chips[i];
        _chips[i] = (id: c.id, word: c.word, used: false);
      }
    });
  }

  void _checkAnswer() {
    if (_finished || _clause == null || _selected.isEmpty) return;
    _attempts++;
    final userWords = _selected.map((e) => e.word).toList(growable: false);
    final result = FlexibleAnswerValidator.validateWordBank(
      userWords: userWords,
      expectedWords: _clause!.russianWords,
      canonicalAnswer: _clause!.plainSentence,
    );
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final center = Vector2(arenaSize.x * 0.5, arenaSize.y * 0.45);

    if (result.isCorrect) {
      _correct++;
      _combo++;
      final pts = 22 + (_combo * 4);
      _score += pts;
      _effects.spawnBurst(center, color: const Color(0xFF10B981), count: 26);
      _effects.spawnFloatingText(
        center,
        '+$pts',
        color: const Color(0xFF6EE7B7),
      );
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      setState(() {
        _feedback = result.feedbackNote ?? 'Perfect recall!';
        _emotion = MascotEmotion.celebrating;
      });
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 8);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() {
        _feedback = 'Expected: ${_clause!.stressedWords.join(' ')}';
        _emotion = MascotEmotion.encouraging;
      });
    }

    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted || _finished) return;
      if (_roundIdx + 1 >= widget.clauses.length) {
        _finishGame();
      } else {
        setState(() {
          _roundIdx++;
          _emotion = MascotEmotion.thinking;
          _prepareRound();
        });
      }
    });
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    final acc = _attempts == 0 ? 1.0 : (_correct / _attempts).clamp(0.0, 1.0);
    ref.read(uiSoundServiceProvider).play(UiSoundEffect.lessonComplete);
    final res = await widget.onComplete(_score, acc);
    if (!mounted) return;
    setState(() {
      _finished = true;
      _xpAwarded = res.xpAwarded;
      _isNewRecord = res.isNewRecord;
    });
  }

  void _restart() {
    setState(() {
      _roundIdx = 0;
      _score = 0;
      _combo = 0;
      _correct = 0;
      _attempts = 0;
      _finished = false;
      _emotion = MascotEmotion.thinking;
      _prepareRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final clause = _clause;
    final acc = _attempts == 0 ? 1.0 : (_correct / _attempts).clamp(0.0, 1.0);

    return MiniGameScaffold(
      gameType: MiniGameType.vanishingEcho,
      score: _score,
      combo: _combo,
      progressFraction: widget.clauses.isEmpty
          ? 1.0
          : (_roundIdx + (_finished ? 1 : 0)) / widget.clauses.length,
      mascotEmotion: _emotion,
      isFinished: _finished,
      accuracy: acc,
      xpAwarded: _xpAwarded,
      isNewRecord: _isNewRecord,
      isDailyMix: widget.isDailyMix,
      dailyMixStep: widget.dailyMixStep,
      dailyMixTotal: widget.dailyMixTotal,
      onRestart: _restart,
      onNextMixGame: widget.onNextMixGame,
      onClose: widget.onClose,
      child: clause == null
          ? const SizedBox.shrink()
          : Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(child: GameWidget(game: _effects)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassContainer(
                        tintColor: MiniGameType.vanishingEcho.colorA,
                        tintOpacity: 0.16,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              clause.englishVerse,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            AnimatedBuilder(
                              animation: _vanishController,
                              builder: (context, _) {
                                final remaining = 1.0 - _vanishController.value;
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: remaining,
                                    minHeight: 7,
                                    backgroundColor: glass.borderFade,
                                    valueColor: AlwaysStoppedAnimation(
                                      _vanished
                                          ? glass.accentEmerald
                                          : const Color(0xFFA855F7),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (!_vanished)
                        GlassContainer(
                          elevated: true,
                          tintColor: const Color(0xFFA855F7),
                          tintOpacity: 0.22,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Text(
                                'Memorize before it vanishes!',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: glass.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                clause.stressedWords.join(' '),
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 180.ms)
                      else ...[
                        GlassContainer(
                          padding: const EdgeInsets.all(14),
                          child: _selected.isEmpty
                              ? Text(
                                  'Tap the words in order to rebuild the verse',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: glass.textSecondary),
                                )
                              : Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: List.generate(_selected.length, (i) {
                                    return GlassButton(
                                      tintColor:
                                          MiniGameType.vanishingEcho.colorA,
                                      tintOpacity: 0.3,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      onPressed: () => _removePlaced(i),
                                      child: Text(
                                        _selected[i].word,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: List.generate(_chips.length, (i) {
                            final chip = _chips[i];
                            return Opacity(
                              opacity: chip.used ? 0.25 : 1.0,
                              child: GlassButton(
                                tintColor: glass.accentSapphire,
                                tintOpacity: 0.16,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                onPressed: chip.used ? null : () => _tapChip(i),
                                child: Text(
                                  chip.word,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const Spacer(),
                        if (_feedback != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              _feedback!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        GlassButton(
                          tintColor: MiniGameType.vanishingEcho.colorA,
                          tintOpacity: 0.35,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          onPressed: _selected.isEmpty || _feedback != null
                              ? null
                              : _checkAnswer,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.check, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Check Echo',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
