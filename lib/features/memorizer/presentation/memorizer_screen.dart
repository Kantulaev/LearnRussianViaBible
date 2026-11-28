import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../../core/widgets/biblical_mascot_rig.dart';
import '../../../core/widgets/stressed_russian_text.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../../lesson/domain/flexible_answer_validator.dart';
import '../data/memorized_verse.dart';
import '../data/vanishing_text_engine.dart';
import '../providers/memorizer_provider.dart';

enum _RecallMode {
  tapChips,
  typeWords,
  voice,
}

/// SRS Verse Memorizer screen with Memory Deck summary ("Due Today",
/// "Mastered", "In Progress") and Progressive Vanishing Text practice.
class MemorizerScreen extends ConsumerStatefulWidget {
  const MemorizerScreen({super.key});

  @override
  ConsumerState<MemorizerScreen> createState() => _MemorizerScreenState();
}

class _MemorizerScreenState extends ConsumerState<MemorizerScreen> {
  MemorizedVerse? _activeCard;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final deck = ref.watch(memorizerDeckProvider);

    if (_activeCard != null) {
      return _PracticeView(
        card: _activeCard!,
        onExit: () => setState(() => _activeCard = null),
        onRated: (rating, accuracy) async {
          await ref.read(memorizerDeckProvider.notifier).recordReview(
                verseId: _activeCard!.verseId,
                rating: rating,
                accuracy: accuracy,
              );
          await ref.read(progressionProvider.notifier).recordMemorizerPracticed();
          if (mounted) {
            setState(() => _activeCard = null);
          }
        },
      );
    }

    final due = deck.where((c) => c.isDue).toList();
    final mastered = deck.where((c) => c.isMastered).toList();
    final inProgress =
        deck.where((c) => !c.isMastered).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    sliver: SliverToBoxAdapter(
                      child: GlassContainer(
                        elevated: true,
                        blurSigma: GlassTokens.blurElevated,
                        tintColor: glass.accentViolet,
                        tintOpacity: 0.16,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GlassIconButton(
                                  icon: LucideIcons.arrowLeft,
                                  size: 38,
                                  iconSize: 18,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Memory Deck (SRS)',
                                    style: AppTypography.uiHeading(
                                      color: glass.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _DeckStat(
                                    label: 'Due Today',
                                    value: '${due.length}',
                                    color: glass.accentAmber,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _DeckStat(
                                    label: 'In Progress',
                                    value: '${inProgress.length}',
                                    color: glass.accentSapphire,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _DeckStat(
                                    label: 'Mastered',
                                    value: '${mastered.length}',
                                    color: glass.accentEmerald,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (deck.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: GlassCard(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const BiblicalMascotWidget(
                                  character: BiblicalCharacterId.lamb,
                                  emotion: MascotEmotion.encouraging,
                                  size: 92,
                                  syncWithTts: false,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Your Memory Deck is empty',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Tap the brain icon on any verse in the Parallel Reader to memorize it with Progressive Vanishing Text.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: glass.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: deck.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final card = deck[index];
                          final hiddenPct = (VanishingTextEngine
                                      .hiddenFractionForStage(card.stage) *
                                  100)
                              .round();
                          return GlassCard(
                            useBackdropFilter: false,
                            onTap: () => setState(() => _activeCard = card),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            card.reference,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                  color: glass.accentViolet,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Stage ${card.stage}/4 ($hiddenPct% masked)',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: glass.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        card.targetText,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.scriptureStyle(
                                          fontSize: 16,
                                          color: glass.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GlassIconButton(
                                  icon: LucideIcons.trash2,
                                  size: 34,
                                  iconSize: 15,
                                  tintColor: glass.accentCoral,
                                  onPressed: () => ref
                                      .read(memorizerDeckProvider.notifier)
                                      .removeCard(card.verseId),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeckStat extends StatelessWidget {
  const _DeckStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: glass.textPrimary,
                ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: glass.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PracticeView extends ConsumerStatefulWidget {
  const _PracticeView({
    required this.card,
    required this.onExit,
    required this.onRated,
  });

  final MemorizedVerse card;
  final VoidCallback onExit;
  final Future<void> Function(SrsRating rating, double accuracy) onRated;

  @override
  ConsumerState<_PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends ConsumerState<_PracticeView> {
  _RecallMode _mode = _RecallMode.tapChips;
  bool _firstLetterHint = false;
  late List<VanishingSlot> _slots;
  final Set<int> _filledWordIndices = {};
  final Set<int> _peekingIndices = {};
  final TextEditingController _typeController = TextEditingController();
  int _mistakes = 0;
  int _peeks = 0;
  bool _revealedAll = false;

  @override
  void initState() {
    super.initState();
    _slots = VanishingTextEngine.maskVerse(
      verseId: widget.card.verseId,
      text: widget.card.targetText,
      stage: widget.card.stage,
    );
  }

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  List<VanishingSlot> get _hiddenSlots =>
      _slots.where((s) => s.isHidden).toList(growable: false);

  VanishingSlot? get _nextBlank {
    for (final s in _hiddenSlots) {
      if (!_filledWordIndices.contains(s.token.wordIndex)) {
        return s;
      }
    }
    return null;
  }

  bool get _allCompleted =>
      _revealedAll ||
      _hiddenSlots.every((s) => _filledWordIndices.contains(s.token.wordIndex));

  double get _computedAccuracy {
    final total = _hiddenSlots.length;
    if (total == 0) return 1.0;
    final penalty = (_mistakes * 0.12) + (_peeks * 0.05);
    return (1.0 - penalty).clamp(0.1, 1.0);
  }

  void _triggerPeek(int wordIndex) {
    setState(() {
      _peeks++;
      _peekingIndices.add(wordIndex);
    });
    Timer(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _peekingIndices.remove(wordIndex));
      }
    });
  }

  void _submitTypedWord() {
    final next = _nextBlank;
    if (next == null) return;
    final check = FlexibleAnswerValidator.validateTyped(
      userInput: _typeController.text,
      expectedText: next.token.cleanWord,
    );
    if (check.isCorrect) {
      setState(() {
        _filledWordIndices.add(next.token.wordIndex);
        _typeController.clear();
      });
    } else if (_typeController.text.trim().isNotEmpty) {
      setState(() => _mistakes++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final audio = ref.read(audioServiceProvider);
    final hidden = _hiddenSlots;
    final remainingChips = hidden
        .where((s) => !_filledWordIndices.contains(s.token.wordIndex))
        .map((s) => s.token)
        .toList()
      ..sort((a, b) => a.lowercase.compareTo(b.lowercase));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: GlassTokens.maxContentWidth),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      GlassIconButton(
                        icon: LucideIcons.arrowLeft,
                        size: 38,
                        iconSize: 18,
                        onPressed: widget.onExit,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${widget.card.reference} · Stage ${widget.card.stage}/4',
                          style: AppTypography.uiHeading(
                            fontSize: 18,
                            color: glass.textPrimary,
                          ),
                        ),
                      ),
                      const StressMarkTogglePill(),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: LucideIcons.volume2,
                        size: 38,
                        iconSize: 18,
                        tintColor: glass.accentSapphire,
                        onPressed: () => audio.speak(
                          widget.card.targetText,
                          languageCode: 'rus',
                          speed: 0.85,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Mode Segmented Bar
                  GlassContainer(
                    padding: const EdgeInsets.all(6),
                    showShadow: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModeTab(
                            label: 'Tap Chips',
                            selected: _mode == _RecallMode.tapChips,
                            onTap: () =>
                                setState(() => _mode = _RecallMode.tapChips),
                          ),
                        ),
                        Expanded(
                          child: _ModeTab(
                            label: 'Type',
                            selected: _mode == _RecallMode.typeWords,
                            onTap: () =>
                                setState(() => _mode = _RecallMode.typeWords),
                          ),
                        ),
                        Expanded(
                          child: _ModeTab(
                            label: 'Voice',
                            selected: _mode == _RecallMode.voice,
                            onTap: () =>
                                setState(() => _mode = _RecallMode.voice),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.card.stage >= 3) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GlassButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        tintColor: _firstLetterHint ? glass.accentAmber : null,
                        tintOpacity: _firstLetterHint ? 0.25 : 0.0,
                        onPressed: () => setState(
                          () => _firstLetterHint = !_firstLetterHint,
                        ),
                        child: Text(
                          _firstLetterHint
                              ? 'First-Letter Hint: ON'
                              : 'First-Letter Hint: OFF',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Bridge Context
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      widget.card.bridgeText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: glass.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Vanishing Text Surface
                  GlassCard(
                    elevated: true,
                    padding: const EdgeInsets.all(18),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final slot in _slots)
                          if (!slot.token.isWord)
                            if (slot.token.raw.trim().isNotEmpty)
                              Text(
                                slot.token.raw.trim(),
                                style: AppTypography.scriptureStyle(
                                  fontSize: 20,
                                  color: glass.textSecondary,
                                ),
                              )
                            else
                              const SizedBox.shrink()
                          else if (!slot.isHidden ||
                              _filledWordIndices
                                  .contains(slot.token.wordIndex) ||
                              _revealedAll)
                            Text(
                              slot.token.raw,
                              style: AppTypography.scriptureStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: _filledWordIndices
                                        .contains(slot.token.wordIndex)
                                    ? glass.accentEmerald
                                    : glass.textPrimary,
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: () => _triggerPeek(slot.token.wordIndex),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: _peekingIndices
                                          .contains(slot.token.wordIndex)
                                      ? glass.accentAmber.withValues(alpha: 0.25)
                                      : glass.innerSpecular
                                          .withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: _nextBlank?.token.wordIndex ==
                                            slot.token.wordIndex
                                        ? glass.accentSapphire
                                        : glass.borderMid,
                                  ),
                                ),
                                child: Text(
                                  _peekingIndices.contains(slot.token.wordIndex)
                                      ? slot.token.cleanWord
                                      : (_firstLetterHint
                                          ? '${slot.firstLetterHint}___'
                                          : '_____'),
                                  style: AppTypography.scriptureStyle(
                                    fontSize: 18,
                                    color: _peekingIndices
                                            .contains(slot.token.wordIndex)
                                        ? glass.textPrimary
                                        : glass.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!_allCompleted) ...[
                    if (_mode == _RecallMode.tapChips)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final chip in remainingChips)
                            GlassButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              onPressed: () {
                                final next = _nextBlank;
                                if (next == null) return;
                                if (chip.normalized == next.token.normalized) {
                                  setState(() {
                                    _filledWordIndices
                                        .add(next.token.wordIndex);
                                  });
                                } else {
                                  setState(() => _mistakes++);
                                }
                              },
                              child: Text(chip.cleanWord),
                            ),
                        ],
                      )
                    else if (_mode == _RecallMode.typeWords)
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _typeController,
                              onSubmitted: (_) => _submitTypedWord(),
                              decoration: InputDecoration(
                                hintText: 'Type the highlighted blank word...',
                                filled: true,
                                fillColor:
                                    glass.innerSpecular.withValues(alpha: 0.12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    GlassTokens.radiusMd,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GlassButton(
                            tintColor: glass.accentSapphire,
                            tintOpacity: 0.28,
                            onPressed: _submitTypedWord,
                            child: const Text('Check'),
                          ),
                        ],
                      )
                    else
                      GlassCard(
                        child: Column(
                          children: [
                            Text(
                              'Recite the verse aloud, then reveal & rate your recall.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 10),
                            GlassButton(
                              tintColor: glass.accentSapphire,
                              tintOpacity: 0.25,
                              onPressed: () =>
                                  setState(() => _revealedAll = true),
                              child: const Text('Reveal Full Verse'),
                            ),
                          ],
                        ),
                      ),
                  ],

                  if (_allCompleted) ...[
                    const SizedBox(height: 8),
                    Text(
                      'How well did you recall this verse?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final (rating, label, color) in [
                          (SrsRating.again, 'Again', glass.accentCoral),
                          (SrsRating.hard, 'Hard', glass.accentAmber),
                          (SrsRating.good, 'Good', glass.accentSapphire),
                          (SrsRating.easy, 'Easy', glass.accentEmerald),
                        ])
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: GlassButton(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                tintColor: color,
                                tintOpacity: 0.26,
                                onPressed: () =>
                                    widget.onRated(rating, _computedAccuracy),
                                child: Text(label),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return GlassButton(
      padding: const EdgeInsets.symmetric(vertical: 8),
      tintColor: selected ? glass.accentViolet : null,
      tintOpacity: selected ? 0.28 : 0.0,
      onPressed: onTap,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: glass.textPrimary,
            ),
      ),
    );
  }
}
