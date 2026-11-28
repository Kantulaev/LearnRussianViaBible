import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/liquid_glass.dart';
import '../features/bible_api/providers/bible_providers.dart';
import '../features/social/providers/social_providers.dart';

/// Adaptive Liquid Glass shell:
/// - Mobile (`< 720px`): Floating translucent Glass Bottom Navigation Bar.
/// - Tablet/Web/Desktop (`>= 720px`): Translucent Glass Navigation Rail +
///   centered content column (`maxWidth: 800`).
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pendingRequests = ref.watch(
      friendsControllerProvider.select((s) => s.incomingRequests.length),
    );

    final destinations = [
      GlassNavDestination(
        icon: LucideIcons.compass,
        label: l10n.tabLearn,
      ),
      const GlassNavDestination(
        icon: LucideIcons.gamepad2,
        label: 'Games',
      ),
      GlassNavDestination(
        icon: LucideIcons.bookOpen,
        label: l10n.tabReader,
      ),
      GlassNavDestination(
        icon: LucideIcons.users,
        label: l10n.tabFriends,
        badgeCount: pendingRequests,
      ),
      GlassNavDestination(
        icon: LucideIcons.user,
        label: l10n.tabProfile,
      ),
      GlassNavDestination(
        icon: LucideIcons.settings,
        label: l10n.tabSettings,
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SelectionArea(
        child: AmbientBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= GlassTokens.wideBreakpoint;
            if (isWide) {
              return SafeArea(
                child: Row(
                  children: [
                    GlassNavigationRail(
                      selectedIndex: navigationShell.currentIndex,
                      onDestinationSelected: _goBranch,
                      destinations: destinations,
                      appTitle: l10n.appTitle,
                      isDark: isDark,
                      onToggleTheme: () => ref
                          .read(appSettingsProvider.notifier)
                          .toggleTheme(Theme.of(context).brightness),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: GlassTokens.maxContentWidth,
                          ),
                          child: navigationShell,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Stack(
              children: [
                Positioned.fill(
                  child: SafeArea(
                    bottom: false,
                    child: navigationShell,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: GlassBottomNavBar(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _goBranch,
                    destinations: destinations,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      ),
    );
  }
}
