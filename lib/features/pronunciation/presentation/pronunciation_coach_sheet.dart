import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/language/script_helper.dart';
import '../../../core/theme/liquid_glass.dart';
import '../../learning_path/providers/progression_provider.dart';
import '../data/pronunciation_evaluator.dart';

/// Opens the "Speak This Verse" Shadowing Pronunciation Coach bottom sheet.
Future<void> showPronunciationCoachSheet(
  BuildContext context, {
  required String russianText,
  required String reference,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PronunciationCoachSheet(
      russianText: russianText,
      reference: reference,
    ),
  );
}

class _PronunciationCoachSheet extends ConsumerStatefulWidget {
  const _PronunciationCoachSheet({
    required this.russianText,
    required this.reference,
  });

  final String russianText;
  final String reference;

  @override
  ConsumerState<_PronunciationCoachSheet> createState() =>
      _PronunciationCoachSheetState();
}

class _PronunciationCoachSheetState
    extends ConsumerState<_PronunciationCoachSheet> {
  final SpeechToText _stt = SpeechToText();
  bool _initialized = false;
  bool _sttAvailable = false;
  bool _isListening = false;
  bool _hasFinished = false;
  bool _bonusAwarded = false;
  double _soundLevel = 0.0;
  String _recognizedText = '';
  String _selectedLocale = 'ru_RU';

  @override
  void initState() {
    super.initState();
    _initStt();
  }

  @override
  void dispose() {
    if (_isListening) {
      _stt.stop();
    }
    super.dispose();
  }

  Future<void> _initStt() async {
    try {
      final available = await _stt.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted && _isListening) {
              _finishSession();
            }
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _isListening = false);
          }
        },
      );

      var locale = 'ru_RU';
      if (available) {
        final locales = await _stt.locales();
        final ru = locales.where(
          (l) => l.localeId.toLowerCase().startsWith('ru'),
        );
        if (ru.isNotEmpty) {
          locale = ru.first.localeId;
        }
      }

      if (mounted) {
        setState(() {
          _initialized = true;
          _sttAvailable = available;
          _selectedLocale = locale;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _initialized = true;
          _sttAvailable = false;
        });
      }
    }
  }

  Future<void> _toggleListening() async {
    if (!_sttAvailable) return;
    if (_isListening) {
      await _stt.stop();
      _finishSession();
    } else {
      setState(() {
        _recognizedText = '';
        _hasFinished = false;
        _isListening = true;
      });
      await _stt.listen(
        // ignore: deprecated_member_use
        localeId: _selectedLocale,
        listenOptions: SpeechListenOptions(partialResults: true),
        onResult: (res) {
          if (!mounted) return;
          setState(() {
            _recognizedText = res.recognizedWords;
          });
          if (res.finalResult) {
            _finishSession();
          }
        },
        onSoundLevelChange: (level) {
          if (mounted) {
            setState(() => _soundLevel = level.clamp(0.0, 12.0));
          }
        },
      );
    }
  }

  void _finishSession() {
    final result = PronunciationEvaluator.evaluate(
      expectedText: widget.russianText,
      recognizedText: _recognizedText,
      isFinal: true,
    );
    setState(() {
      _isListening = false;
      _hasFinished = true;
    });
    if (result.accuracyPercent >= 85 && !_bonusAwarded) {
      _bonusAwarded = true;
      ref.read(progressionProvider.notifier).addBonusXp(15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final audio = ref.read(audioServiceProvider);
    final helper = ScriptHelperRegistry.forLanguage('rus');
    final stressed = helper.applyStressMarks(widget.russianText);
    final eval = PronunciationEvaluator.evaluate(
      expectedText: stressed,
      recognizedText: _recognizedText,
      isFinal: _hasFinished,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: GlassContainer(
        elevated: true,
        blurSigma: GlassTokens.blurElevated,
        tintColor: glass.accentSapphire,
        tintOpacity: 0.16,
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.mic, color: glass.accentSapphire, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pronunciation Coach · ${widget.reference}',
                      style: AppTypography.uiHeading(
                        fontSize: 17,
                        color: glass.textPrimary,
                      ),
                    ),
                  ),
                  GlassIconButton(
                    icon: LucideIcons.turtle,
                    size: 36,
                    iconSize: 16,
                    tooltip: 'Listen slowly',
                    tintColor: glass.accentAmber,
                    onPressed: () => audio.speak(
                      widget.russianText,
                      languageCode: 'rus',
                      speed: 0.65,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final w in eval.words)
                    GestureDetector(
                      onTap: () => audio.speak(
                        w.cleanWord,
                        languageCode: 'rus',
                        speed: 0.65,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: switch (w.quality) {
                            WordMatchQuality.exact =>
                              glass.accentEmerald.withValues(alpha: 0.25),
                            WordMatchQuality.close =>
                              glass.accentAmber.withValues(alpha: 0.25),
                            WordMatchQuality.missed =>
                              glass.accentCoral.withValues(alpha: 0.22),
                            WordMatchQuality.pending =>
                              glass.innerSpecular.withValues(alpha: 0.10),
                          },
                        ),
                        child: Text(
                          w.word,
                          style: AppTypography.scriptureStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: glass.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (!_initialized)
                CircularProgressIndicator(color: glass.accentSapphire)
              else if (!_sttAvailable)
                GlassCard(
                  tintColor: glass.accentAmber,
                  tintOpacity: 0.14,
                  child: Column(
                    children: [
                      Text(
                        'Russian Speech Recognition is not available on this device or browser.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      GlassButton(
                        tintColor: glass.accentSapphire,
                        tintOpacity: 0.25,
                        onPressed: () => audio.speak(
                          widget.russianText,
                          languageCode: 'rus',
                          speed: 0.75,
                        ),
                        child: const Text('Play Native Audio Instead'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Live Sound-Level Waveform Bars
                SizedBox(
                  height: 28,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var b = 0; b < 9; b++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 90),
                          width: 4,
                          height: _isListening
                              ? (6 + ((_soundLevel * ((b % 3) + 1)) % 20))
                                  .clamp(6.0, 26.0)
                              : 6.0,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: _isListening
                                ? glass.accentSapphire
                                : glass.textTertiary.withValues(alpha: 0.4),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassIconButton(
                  icon: _isListening ? LucideIcons.square : LucideIcons.mic,
                  size: 68,
                  iconSize: 28,
                  tintColor:
                      _isListening ? glass.accentCoral : glass.accentSapphire,
                  onPressed: _toggleListening,
                ),
                const SizedBox(height: 8),
                Text(
                  _isListening
                      ? 'Listening... Tap to stop'
                      : 'Tap mic & read aloud (tap any word to hear it slowly)',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: glass.textSecondary),
                ),
                if (_hasFinished) ...[
                  const SizedBox(height: 14),
                  GlassCard(
                    tintColor: eval.accuracyPercent >= 85
                        ? glass.accentEmerald
                        : glass.accentAmber,
                    tintOpacity: 0.18,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Accuracy: ${eval.accuracyPercent}%',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (eval.accuracyPercent >= 85) ...[
                          const SizedBox(width: 10),
                          Text(
                            '+15 XP Bonus!',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: glass.accentEmerald,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
