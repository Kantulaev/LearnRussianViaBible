import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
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

class ScrollScrambleGameView extends ConsumerStatefulWidget {
  const ScrollScrambleGameView({
    super.key,
    required this.words,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<WordPairItem> words;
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
  ConsumerState<ScrollScrambleGameView> createState() =>
      _ScrollScrambleGameViewState();
}

class _ScrollScrambleGameViewState extends ConsumerState<ScrollScrambleGameView> {
  late ArcadeEffectsGame _effects;
  int _roundIdx = 0;
  int _score = 0;
  int _combo = 0;
  int _correctRounds = 0;
  int _hintsUsed = 0;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.thinking;

  late List<String> _targetLetters;
  late List<({int id, String char, bool used})> _tilePool;
  final List<({int poolId, String char})> _placed = [];

  WordPairItem? get _item => widget.words.isEmpty
      ? null
      : widget.words[_roundIdx % widget.words.length];

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.scrollScramble.colorA,
      secondaryColor: const Color(0xFFF59E0B),
    );
    _prepareRound();
  }

  void _prepareRound() {
    _placed.clear();
    final item = _item;
    if (item == null) {
      _targetLetters = const [];
      _tilePool = const [];
      return;
    }

    final clean = item.russian.replaceAll('\u0301', '').toLowerCase();
    _targetLetters = clean.split('');
    final chars = List<String>.from(_targetLetters);
    if (_roundIdx >= 3) {
      const decoys = ['а', 'о', 'е', 'т', 'с', 'р', 'к', 'м'];
      final rng = math.Random();
      chars.add(decoys[rng.nextInt(decoys.length)]);
      if (_roundIdx >= 6) {
        chars.add(decoys[rng.nextInt(decoys.length)]);
      }
    }
    chars.shuffle(math.Random());
    _tilePool = [
      for (var i = 0; i < chars.length; i++) (id: i, char: chars[i], used: false),
    ];
  }

  static String _foldYo(String c) => c.toLowerCase().replaceAll('ё', 'е');

  void _pickTile(int poolIdx) {
    if (_finished || _tilePool[poolIdx].used) return;
    if (_placed.length >= _targetLetters.length) return;

    ref.read(uiSoundServiceProvider).playChipPick();
    setState(() {
      final t = _tilePool[poolIdx];
      _tilePool[poolIdx] = (id: t.id, char: t.char, used: true);
      _placed.add((poolId: t.id, char: t.char));
    });

    if (_placed.length == _targetLetters.length) {
      _evaluateWord();
    }
  }

  void _removeSlot(int slotIdx) {
    if (_finished || slotIdx >= _placed.length) return;
    ref.read(uiSoundServiceProvider).playChipReturn();
    setState(() {
      final removed = _placed.removeAt(slotIdx);
      final idx = _tilePool.indexWhere((t) => t.id == removed.poolId);
      if (idx >= 0) {
        final t = _tilePool[idx];
        _tilePool[idx] = (id: t.id, char: t.char, used: false);
      }
    });
  }

  void _useHint() {
    if (_finished || _placed.length >= _targetLetters.length) return;
    final neededChar = _foldYo(_targetLetters[_placed.length]);
    final matchIdx = _tilePool.indexWhere(
      (t) => !t.used && _foldYo(t.char) == neededChar,
    );
    if (matchIdx >= 0) {
      _hintsUsed++;
      _pickTile(matchIdx);
    }
  }

  void _evaluateWord() {
    final userWord = _placed.map((p) => _foldYo(p.char)).join();
    final targetWord = _targetLetters.map(_foldYo).join();
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final center = Vector2(arenaSize.x * 0.5, arenaSize.y * 0.42);

    if (userWord == targetWord) {
      _correctRounds++;
      _combo++;
      final pts = 18 + (_combo * 3);
      _score += pts;
      _effects.spawnBurst(center, color: const Color(0xFFEC4899), count: 26);
      _effects.spawnFloatingText(center, '+$pts', color: const Color(0xFFFDE047));
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      ref
          .read(audioServiceProvider)
          .speak(_item!.russian, languageCode: 'rus');
      setState(() => _emotion = MascotEmotion.celebrating);

      Future<void>.delayed(const Duration(milliseconds: 680), () {
        if (!mounted || _finished) return;
        if (_roundIdx + 1 >= widget.words.length) {
          _finishGame();
        } else {
          setState(() {
            _roundIdx++;
            _emotion = MascotEmotion.thinking;
            _prepareRound();
          });
        }
      });
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 7);
      _effects.spawnBurst(center, color: const Color(0xFFF43F5E), count: 14);
      ref.read(uiSoundServiceProvider).playWrong();
      setState(() {
        _emotion = MascotEmotion.encouraging;
        // Return misplaced tiles back to pool cleanly
        _placed.clear();
        _tilePool = _tilePool
            .map((t) => (id: t.id, char: t.char, used: false))
            .toList();
      });
    }
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    final acc = widget.words.isEmpty
        ? 1.0
        : ((_correctRounds - (_hintsUsed * 0.1)) / widget.words.length)
            .clamp(0.3, 1.0);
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
      _correctRounds = 0;
      _hintsUsed = 0;
      _finished = false;
      _emotion = MascotEmotion.thinking;
      _prepareRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final item = _item;
    final acc = widget.words.isEmpty
        ? 1.0
        : (_correctRounds / math.max(1, _roundIdx + (_finished ? 1 : 0)))
            .clamp(0.0, 1.0);

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent && !_finished) {
          if (event.logicalKey == LogicalKeyboardKey.backspace &&
              _placed.isNotEmpty) {
            _removeSlot(_placed.length - 1);
            return KeyEventResult.handled;
          }
          final ch = event.character;
          if (ch != null && ch.isNotEmpty) {
            final idx = _tilePool.indexWhere(
              (t) => !t.used && _foldYo(t.char) == _foldYo(ch),
            );
            if (idx >= 0) {
              _pickTile(idx);
              return KeyEventResult.handled;
            }
          }
        }
        return KeyEventResult.ignored;
      },
      child: MiniGameScaffold(
        gameType: MiniGameType.scrollScramble,
        mascotCharacter: BiblicalCharacterId.david,
        score: _score,
        combo: _combo,
        progressFraction: widget.words.isEmpty
            ? 1.0
            : (_roundIdx + (_finished ? 1 : 0)) / widget.words.length,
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
        child: item == null
            ? const SizedBox.shrink()
            : Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(child: GameWidget(game: _effects)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                    child: Column(
                      children: [
                        GlassContainer(
                          tintColor: MiniGameType.scrollScramble.colorA,
                          tintOpacity: 0.16,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Spell the Russian word for:',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: glass.textSecondary),
                                    ),
                                    Text(
                                      item.english,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              fontWeight: FontWeight.w900),
                                    ),
                                  ],
                                ),
                              ),
                              GlassIconButton(
                                icon: LucideIcons.lightbulb,
                                size: 38,
                                iconSize: 18,
                                tooltip: 'Hint',
                                onPressed: _useHint,
                              ),
                              const SizedBox(width: 8),
                              GlassIconButton(
                                icon: LucideIcons.volume2,
                                size: 38,
                                iconSize: 18,
                                onPressed: () => ref
                                    .read(audioServiceProvider)
                                    .speak(item.russian, languageCode: 'rus'),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Golden rune slots
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: List.generate(_targetLetters.length, (i) {
                            final filled = i < _placed.length;
                            return GestureDetector(
                              onTap: filled ? () => _removeSlot(i) : null,
                              child: Container(
                                width: 46,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: filled
                                      ? const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.28)
                                      : glass.innerSpecular
                                          .withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: filled
                                        ? const Color(0xFFFBBF24)
                                        : glass.borderMid,
                                    width: filled ? 1.8 : 1.1,
                                  ),
                                ),
                                child: Text(
                                  filled ? _placed[i].char.toUpperCase() : '',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                              ),
                            );
                          }),
                        ),
                        const Spacer(),
                        // Bouncy Cyrillic tile bank
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: List.generate(_tilePool.length, (i) {
                            final tile = _tilePool[i];
                            return Opacity(
                              opacity: tile.used ? 0.25 : 1.0,
                              child: GlassButton(
                                tintColor: MiniGameType.scrollScramble.colorA,
                                tintOpacity: 0.24,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                onPressed:
                                    tile.used ? null : () => _pickTile(i),
                                child: Text(
                                  tile.char.toUpperCase(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(delay: (i * 25).ms, duration: 150.ms);
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
