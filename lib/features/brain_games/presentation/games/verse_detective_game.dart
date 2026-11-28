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
import '../../data/brain_game_models.dart';
import '../widgets/arcade_effects_game.dart';
import '../widgets/mini_game_scaffold.dart';

class VerseDetectiveGameView extends ConsumerStatefulWidget {
  const VerseDetectiveGameView({
    super.key,
    required this.rounds,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<DetectiveRound> rounds;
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
  ConsumerState<VerseDetectiveGameView> createState() =>
      _VerseDetectiveGameViewState();
}

class _VerseDetectiveGameViewState extends ConsumerState<VerseDetectiveGameView> {
  late ArcadeEffectsGame _effects;
  int _roundIdx = 0;
  bool _imposterFound = false;
  bool _restored = false;
  int _score = 0;
  int _combo = 0;
  int _hits = 0;
  int _attempts = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.thinking;

  DetectiveRound? get _round => widget.rounds.isEmpty
      ? null
      : widget.rounds[_roundIdx % widget.rounds.length];

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.verseDetective.colorA,
      secondaryColor: const Color(0xFFF59E0B),
    );
  }

  void _tapVerseToken(int idx) {
    if (_finished || _imposterFound || _round == null) return;
    _attempts++;
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final center = Vector2(arenaSize.x * 0.5, arenaSize.y * 0.45);

    if (idx == _round!.imposterIndex) {
      _hits++;
      _combo++;
      _score += 12;
      _effects.spawnBurst(center, color: const Color(0xFFF59E0B), count: 20);
      _effects.spawnFloatingText(
        center,
        'IMPOSTER SPOTTED!',
        color: const Color(0xFFFDE047),
      );
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      setState(() {
        _imposterFound = true;
        _emotion = MascotEmotion.happy;
      });
    } else {
      _combo = 0;
      _effects.triggerShake(intensity: 7);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);
    }
  }

  void _pickRepairWord(String option) {
    if (_finished || !_imposterFound || _restored || _round == null) return;
    _attempts++;
    final round = _round!;
    final isRight = option.replaceAll('\u0301', '') ==
        round.correctWord.replaceAll('\u0301', '');
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final center = Vector2(arenaSize.x * 0.5, arenaSize.y * 0.45);

    if (isRight) {
      _hits++;
      _combo++;
      final pts = 18 + (_combo * 2);
      _score += pts;
      _effects.spawnBurst(center, color: const Color(0xFF10B981), count: 26);
      _effects.spawnFloatingText(
        center,
        '+$pts RESTORED!',
        color: const Color(0xFF6EE7B7),
      );
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);

      final restoredSentence = [
        for (var i = 0; i < round.tokens.length; i++)
          i == round.imposterIndex ? round.correctWord : round.tokens[i],
      ].join(' ');
      ref
          .read(audioServiceProvider)
          .speak(restoredSentence, languageCode: 'rus');

      setState(() {
        _restored = true;
        _emotion = MascotEmotion.celebrating;
      });

      Future<void>.delayed(const Duration(milliseconds: 950), () {
        if (!mounted || _finished) return;
        if (_roundIdx + 1 >= widget.rounds.length) {
          _finishGame();
        } else {
          setState(() {
            _roundIdx++;
            _imposterFound = false;
            _restored = false;
            _emotion = MascotEmotion.thinking;
          });
        }
      });
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 7);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() => _emotion = MascotEmotion.encouraging);
    }
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    final acc = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);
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
      _imposterFound = false;
      _restored = false;
      _score = 0;
      _combo = 0;
      _hits = 0;
      _attempts = 0;
      _finished = false;
      _emotion = MascotEmotion.thinking;
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final round = _round;
    final acc = _attempts == 0 ? 1.0 : (_hits / _attempts).clamp(0.0, 1.0);

    return MiniGameScaffold(
      gameType: MiniGameType.verseDetective,
      mascotCharacter: BiblicalCharacterId.ruth,
      score: _score,
      combo: _combo,
      progressFraction: widget.rounds.isEmpty
          ? 1.0
          : (_roundIdx + (_finished ? 1 : 0)) / widget.rounds.length,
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
      child: round == null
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
                        tintColor: MiniGameType.verseDetective.colorA,
                        tintOpacity: 0.16,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.searchCheck,
                                  size: 16,
                                  color: MiniGameType.verseDetective.colorA,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _restored
                                      ? 'Verse restored!'
                                      : (_imposterFound
                                          ? 'Step 2: Pick the true Russian word'
                                          : 'Step 1: Tap the imposter word below'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              round.englishVerse,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: glass.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      GlassContainer(
                        elevated: true,
                        tintColor: _restored
                            ? glass.accentEmerald
                            : (_imposterFound
                                ? glass.accentAmber
                                : glass.accentSapphire),
                        tintOpacity: 0.16,
                        padding: const EdgeInsets.all(18),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: List.generate(round.stressedTokens.length, (i) {
                            final isImposterSlot = i == round.imposterIndex;
                            final displayWord = (_restored && isImposterSlot)
                                ? round.correctWord
                                : round.stressedTokens[i];

                            return GestureDetector(
                              onTap: () => _tapVerseToken(i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: (_restored && isImposterSlot)
                                      ? glass.accentEmerald
                                          .withValues(alpha: 0.35)
                                      : (_imposterFound && isImposterSlot)
                                          ? glass.accentCoral
                                              .withValues(alpha: 0.35)
                                          : glass.innerSpecular
                                              .withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: (_imposterFound && isImposterSlot)
                                        ? (_restored
                                            ? glass.accentEmerald
                                            : glass.accentCoral)
                                        : glass.borderMid,
                                  ),
                                ),
                                child: Text(
                                  displayWord,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const Spacer(),
                      if (_imposterFound && !_restored)
                        Column(
                          children: [
                            for (final opt in round.repairOptions)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: GlassButton(
                                    tintColor:
                                        MiniGameType.verseDetective.colorA,
                                    tintOpacity: 0.24,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    onPressed: () => _pickRepairWord(opt),
                                    child: Center(
                                      child: Text(
                                        opt,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ).animate().fadeIn(duration: 180.ms).slideY(
                              begin: 0.12,
                              end: 0,
                              duration: 180.ms,
                            ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
