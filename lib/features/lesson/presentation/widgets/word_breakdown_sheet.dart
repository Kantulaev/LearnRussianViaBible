import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/audio_service.dart';
import '../../../../core/language/script_helper.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/liquid_glass.dart';

/// Shared interactive Word Breakdown Glass Bottom Sheet used by both
/// Verse Discovery and Parallel Bible Reader.
Future<void> showWordBreakdownSheet(
  BuildContext context, {
  required String word,
  required String languageCode,
  required AudioService audioService,
  String? verseContextBridge,
}) {
  final helper = ScriptHelperRegistry.forLanguage(languageCode);
  final stressed = helper.applyStressMarks(word);
  final translit = helper.transliterate(word);
  final gloss = helper.quickGloss(word);

  // Immediately speak tapped word at normal clarity
  audioService.speak(word, languageCode: languageCode, speed: 1.0);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      final glass = ctx.glass;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: GlassContainer(
          elevated: true,
          blurSigma: GlassTokens.blurElevated,
          tintColor: glass.accentSapphire,
          tintOpacity: 0.16,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.wordBreakdownTitle,
                          style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                                color: glass.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stressed,
                          style: AppTypography.scriptureStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: glass.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: LucideIcons.volume2,
                    tooltip: l10n.listenNormal,
                    tintColor: glass.accentSapphire,
                    onPressed: () => audioService.speak(
                      word,
                      languageCode: languageCode,
                      speed: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    icon: LucideIcons.turtle,
                    tooltip: l10n.listenSlow,
                    tintColor: glass.accentAmber,
                    onPressed: () => audioService.speak(
                      word,
                      languageCode: languageCode,
                      speed: 0.65,
                    ),
                  ),
                ],
              ),
              if (translit != word && translit.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.innerSpecular.withValues(alpha: 0.12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${l10n.transliterationLabel}: ',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: glass.textSecondary,
                            ),
                      ),
                      Text(
                        translit,
                        style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: glass.accentSapphire,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              if (gloss != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusSm),
                    color: glass.accentEmerald.withValues(alpha: 0.16),
                  ),
                  child: Text(
                    gloss,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: glass.textPrimary,
                        ),
                  ),
                ),
              ],
              if (verseContextBridge != null &&
                  verseContextBridge.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  verseContextBridge,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: glass.textSecondary,
                        height: 1.45,
                      ),
                ),
              ],
              const SizedBox(height: 16),
              GlassButton(
                expand: true,
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.closeButton),
              ),
            ],
          ),
        ),
      );
    },
  );
}
