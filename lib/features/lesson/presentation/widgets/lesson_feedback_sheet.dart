import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';

/// Sliding Liquid Glass bottom feedback sheet shown after checking an exercise.
class LessonFeedbackSheet extends StatelessWidget {
  const LessonFeedbackSheet({
    super.key,
    required this.isCorrect,
    required this.correctAnswer,
    required this.onContinue,
  });

  final bool isCorrect;
  final String correctAnswer;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final tint = isCorrect ? glass.accentEmerald : glass.accentCoral;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: GlassContainer(
        elevated: true,
        blurSigma: GlassTokens.blurElevated,
        tintColor: tint,
        tintOpacity: 0.24,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint.withValues(alpha: 0.28),
                  ),
                  child: Icon(
                    isCorrect ? LucideIcons.circleCheck : LucideIcons.circleAlert,
                    color: tint,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isCorrect
                        ? l10n.feedbackCorrectTitle
                        : 'So close — let’s try it together!',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: glass.textPrimary,
                        ),
                  ),
                ),
              ],
            ),
            if (isCorrect &&
                correctAnswer.isNotEmpty &&
                (correctAnswer.startsWith('That also works!') ||
                    correctAnswer.startsWith('Tiny typo,'))) ...[
              const SizedBox(height: 8),
              Text(
                correctAnswer,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: glass.textSecondary,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
              ),
            ],
            if (!isCorrect && correctAnswer.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                l10n.feedbackCorrectAnswerLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: glass.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                correctAnswer,
                style: AppTypography.scriptureStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: glass.textPrimary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 16),
            GlassButton(
              expand: true,
              tintColor: tint,
              tintOpacity: 0.36,
              onPressed: onContinue,
              child: Text(
                isCorrect ? l10n.continueButton : l10n.gotItButton,
              ),
            ),
          ],
        ),
      ),
    ).animate().slideY(
          begin: 0.35,
          end: 0,
          duration: 240.ms,
          curve: Curves.easeOutCubic,
        ).fadeIn(duration: 180.ms);
  }
}
