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

class RootSorterGameView extends ConsumerStatefulWidget {
  const RootSorterGameView({
    super.key,
    required this.deck,
    this.isDailyMix = false,
    this.dailyMixStep,
    this.dailyMixTotal,
    required this.onComplete,
    this.onNextMixGame,
    this.onClose,
  });

  final List<RootSorterCardItem> deck;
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
  ConsumerState<RootSorterGameView> createState() => _RootSorterGameViewState();
}

class _RootSorterGameViewState extends ConsumerState<RootSorterGameView> {
  late ArcadeEffectsGame _effects;
  int _index = 0;
  int _score = 0;
  int _combo = 0;
  int _correct = 0;
  double _dragOffset = 0;
  String? _feedbackBanner;
  bool _feedbackPositive = false;
  bool _locked = false;
  bool _finished = false;
  int _xpAwarded = 0;
  bool _isNewRecord = false;
  MascotEmotion _emotion = MascotEmotion.idle;

  @override
  void initState() {
    super.initState();
    _effects = ArcadeEffectsGame(
      accentColor: MiniGameType.rootSorter.colorA,
      secondaryColor: MiniGameType.rootSorter.colorB,
    );
  }

  RootSorterCardItem? get _current =>
      widget.deck.isEmpty ? null : widget.deck[_index % widget.deck.length];

  void _chooseSide(bool choseLeft) {
    if (_locked || _finished || _current == null) return;
    _locked = true;
    final card = _current!;
    final isRight = card.belongsLeft == choseLeft;
    final arenaSize = _effects.hasLayout ? _effects.size : Vector2(360, 420);
    final burstPos = Vector2(
      choseLeft ? arenaSize.x * 0.25 : arenaSize.x * 0.75,
      arenaSize.y * 0.65,
    );

    if (isRight) {
      _correct++;
      _combo++;
      final pts = 12 * (1 + (_combo ~/ 3));
      _score += pts;
      _effects.spawnBurst(burstPos, color: const Color(0xFF10B981), count: 20);
      _effects.spawnFloatingText(burstPos, '+$pts', color: Colors.white);
      _effects.setFeverMode(_combo >= 5);
      ref.read(uiSoundServiceProvider).playCorrectForCombo(_combo);
      ref.read(audioServiceProvider).speak(card.word.russian, languageCode: 'rus');
      setState(() {
        _feedbackBanner = '${card.word.stressed} → ${card.word.english}';
        _feedbackPositive = true;
        _emotion = MascotEmotion.happy;
      });
    } else {
      _combo = 0;
      _effects.setFeverMode(false);
      _effects.triggerShake(intensity: 8);
      _effects.spawnBurst(burstPos, color: const Color(0xFFF43F5E), count: 14);
      ref.read(uiSoundServiceProvider).playWrong();
      final actualRoot =
          card.belongsLeft ? card.leftRoot.rootDisplay : card.rightRoot.rootDisplay;
      setState(() {
        _feedbackBanner = 'Belongs to $actualRoot';
        _feedbackPositive = false;
        _emotion = MascotEmotion.encouraging;
      });
    }

    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (!mounted || _finished) return;
      if (_index + 1 >= widget.deck.length) {
        _finish();
      } else {
        setState(() {
          _index++;
          _dragOffset = 0;
          _feedbackBanner = null;
          _locked = false;
          _emotion = MascotEmotion.idle;
        });
      }
    });
  }

  Future<void> _finish() async {
    if (_finished) return;
    final acc = widget.deck.isEmpty
        ? 1.0
        : (_correct / widget.deck.length).clamp(0.0, 1.0);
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
      _index = 0;
      _score = 0;
      _combo = 0;
      _correct = 0;
      _dragOffset = 0;
      _feedbackBanner = null;
      _locked = false;
      _finished = false;
      _emotion = MascotEmotion.idle;
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final card = _current;
    final acc = widget.deck.isEmpty
        ? 1.0
        : (_correct / math.max(1, _index + (_finished ? 1 : 0))).clamp(0.0, 1.0);

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent && !_finished) {
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _chooseSide(true);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _chooseSide(false);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: MiniGameScaffold(
        gameType: MiniGameType.rootSorter,
        mascotCharacter: BiblicalCharacterId.noah,
        score: _score,
        combo: _combo,
        progressFraction:
            widget.deck.isEmpty ? 1.0 : (_index + (_finished ? 1 : 0)) / widget.deck.length,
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
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(child: GameWidget(game: _effects)),
            ),
            if (card != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  children: [
                    Text(
                      'Swipe or tap the matching root island (← / →)',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: glass.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onHorizontalDragUpdate: (d) {
                        if (!_locked) {
                          setState(() => _dragOffset += d.delta.dx);
                        }
                      },
                      onHorizontalDragEnd: (_) {
                        if (_dragOffset < -55) {
                          _chooseSide(true);
                        } else if (_dragOffset > 55) {
                          _chooseSide(false);
                        } else {
                          setState(() => _dragOffset = 0);
                        }
                      },
                      child: Transform.translate(
                        offset: Offset(_dragOffset * 0.45, 0),
                        child: Transform.rotate(
                          angle: (_dragOffset / 500).clamp(-0.22, 0.22),
                          child: GlassContainer(
                            elevated: true,
                            tintColor: _dragOffset < -30
                                ? const Color(0xFFF59E0B)
                                : (_dragOffset > 30
                                    ? const Color(0xFF0EA5E9)
                                    : glass.accentAmber),
                            tintOpacity: 0.22,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 30,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _HighlightedRootWord(
                                  stressedWord: card.word.stressed,
                                  patterns: card.belongsLeft
                                      ? card.leftRoot.patterns
                                      : card.rightRoot.patterns,
                                  highlightColor: glass.accentAmber,
                                  revealHighlight: _feedbackBanner != null,
                                ),
                                const SizedBox(height: 8),
                                if (_feedbackBanner != null)
                                  Text(
                                    _feedbackBanner!,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: _feedbackPositive
                                          ? glass.accentEmerald
                                          : glass.accentCoral,
                                    ),
                                  ).animate().fadeIn(duration: 150.ms)
                                else
                                  Text(
                                    card.word.english,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: glass.textSecondary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: _RootIslandButton(
                            root: card.leftRoot,
                            accent: const Color(0xFFF59E0B),
                            isLeft: true,
                            highlighted: _dragOffset < -40,
                            onTap: () => _chooseSide(true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _RootIslandButton(
                            root: card.rightRoot,
                            accent: const Color(0xFF0EA5E9),
                            isLeft: false,
                            highlighted: _dragOffset > 40,
                            onTap: () => _chooseSide(false),
                          ),
                        ),
                      ],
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

class _HighlightedRootWord extends StatelessWidget {
  const _HighlightedRootWord({
    required this.stressedWord,
    required this.patterns,
    required this.highlightColor,
    required this.revealHighlight,
  });

  final String stressedWord;
  final List<String> patterns;
  final Color highlightColor;
  final bool revealHighlight;

  @override
  Widget build(BuildContext context) {
    final plainLower = stressedWord.replaceAll('\u0301', '').toLowerCase();
    var matchStart = -1;
    var matchLen = 0;

    if (revealHighlight) {
      for (final p in patterns) {
        final idx = plainLower.indexOf(p);
        if (idx >= 0) {
          matchStart = idx;
          matchLen = p.length;
          break;
        }
      }
    }

    if (matchStart < 0) {
      return Text(
        stressedWord,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
        textAlign: TextAlign.center,
      );
    }

    // Highlight matching root characters cleanly
    final baseStyle = Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w900,
        );
    final prefix = plainLower.substring(0, matchStart);
    final mid = plainLower.substring(matchStart, matchStart + matchLen);
    final suffix = plainLower.substring(matchStart + matchLen);

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: prefix),
          TextSpan(
            text: mid,
            style: baseStyle?.copyWith(color: highlightColor),
          ),
          TextSpan(text: suffix),
        ],
      ),
    );
  }
}

class _RootIslandButton extends StatelessWidget {
  const _RootIslandButton({
    required this.root,
    required this.accent,
    required this.isLeft,
    required this.highlighted,
    required this.onTap,
  });

  final RootIslandData root;
  final Color accent;
  final bool isLeft;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassButton(
      tintColor: accent,
      tintOpacity: highlighted ? 0.42 : 0.22,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      onPressed: onTap,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLeft) Icon(LucideIcons.arrowLeft, size: 16, color: accent),
              if (isLeft) const SizedBox(width: 6),
              Text(
                root.rootDisplay,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
              ),
              if (!isLeft) const SizedBox(width: 6),
              if (!isLeft) Icon(LucideIcons.arrowRight, size: 16, color: accent),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            root.coreMeaning,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: glass.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
