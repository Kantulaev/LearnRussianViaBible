import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/liquid_glass.dart';
import '../data/auth_models.dart';
import '../providers/auth_provider.dart';

/// Google-only authentication gate styled with Liquid Glass.
class GoogleSignInScreen extends ConsumerWidget {
  const GoogleSignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final authState = ref.watch(authControllerProvider);
    final notifier = ref.read(authControllerProvider.notifier);

    final errorMessage = switch (authState.errorKind) {
      AuthFailureKind.desktopUnsupported => l10n.authErrorDesktopUnsupported,
      AuthFailureKind.cancelled => null,
      null => null,
      _ => l10n.authErrorGeneric,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GlassContainer(
                  elevated: true,
                  blurSigma: GlassTokens.blurElevated,
                  tintColor: glass.accentSapphire,
                  tintOpacity: 0.14,
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                glass.accentSapphire,
                                glass.accentViolet,
                                glass.accentAmber,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: glass.accentSapphire.withValues(alpha: 0.4),
                                blurRadius: 28,
                              ),
                            ],
                          ),
                          child: const Icon(
                            LucideIcons.sparkles,
                            size: 38,
                            color: Colors.white,
                          ),
                        )
                            .animate()
                            .scale(
                              begin: const Offset(0.75, 0.75),
                              end: const Offset(1.0, 1.0),
                              duration: 420.ms,
                              curve: Curves.easeOutBack,
                            )
                            .fadeIn(duration: 240.ms),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        l10n.signInTitle,
                        textAlign: TextAlign.center,
                        style: AppTypography.uiHeading(
                          fontSize: 26,
                          color: glass.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.signInSubtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: glass.textSecondary,
                              height: 1.5,
                            ),
                      ),
                      const SizedBox(height: 20),
                      GlassContainer(
                        useBackdropFilter: false,
                        showShadow: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(GlassTokens.radiusMd),
                        ),
                        tintColor: glass.accentAmber,
                        tintOpacity: 0.10,
                        child: Text(
                          'В нача́ле бы́ло Сло́во · In the beginning was the Word',
                          textAlign: TextAlign.center,
                          style: AppTypography.scriptureStyle(
                            fontSize: 15,
                            color: glass.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      GlassButton(
                        expand: true,
                        isLoading: authState.isSigningIn,
                        tintColor: glass.accentSapphire,
                        tintOpacity: 0.34,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        onPressed: notifier.signInWithGoogle,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'G',
                                style: TextStyle(
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                l10n.signInWithGoogle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 14),
                        GlassContainer(
                          useBackdropFilter: false,
                          showShadow: false,
                          tintColor: glass.accentCoral,
                          tintOpacity: 0.22,
                          padding: const EdgeInsets.all(12),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(GlassTokens.radiusSm),
                          ),
                          child: Text(
                            errorMessage,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: glass.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.shieldCheck,
                            size: 14,
                            color: glass.accentEmerald,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l10n.googleOnlyNotice,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: glass.textTertiary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
