import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'glass_container.dart';
import 'glass_tokens.dart';

/// Navigation item descriptor shared by [GlassBottomNavBar] and [GlassNavigationRail].
@immutable
class GlassNavDestination {
  const GlassNavDestination({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final int badgeCount;
}

/// Floating translucent Apple Liquid Glass bottom navigation capsule for mobile viewports.
class GlassBottomNavBar extends StatelessWidget {
  const GlassBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<GlassNavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding > 0 ? bottomPadding : 14),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: GlassContainer(
            blurSigma: GlassTokens.blurElevated,
            elevated: true,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            borderRadius: const BorderRadius.all(
              Radius.circular(GlassTokens.radiusPill),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(destinations.length, (index) {
                final dest = destinations[index];
                final selected = index == selectedIndex;
                return Expanded(
                  child: _NavPillItem(
                    destination: dest,
                    selected: selected,
                    onTap: () => _handleTap(index),
                    compact: false,
                    accentColor: glass.accentSapphire,
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(int index) {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      HapticFeedback.selectionClick();
    }
    onDestinationSelected(index);
  }
}

/// Translucent Apple Liquid Glass vertical navigation rail for Tablet, Web, and Desktop.
class GlassNavigationRail extends StatelessWidget {
  const GlassNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    required this.appTitle,
    this.onToggleTheme,
    this.isDark = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<GlassNavDestination> destinations;
  final String appTitle;
  final VoidCallback? onToggleTheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
      child: GlassContainer(
        width: 214,
        blurSigma: GlassTokens.blurElevated,
        elevated: true,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        borderRadius: const BorderRadius.all(
          Radius.circular(GlassTokens.radiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          glass.accentSapphire,
                          glass.accentViolet,
                        ],
                      ),
                    ),
                    child: const Icon(
                      LucideIcons.sparkles,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      appTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.separated(
                itemCount: destinations.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final dest = destinations[index];
                  final selected = index == selectedIndex;
                  return _RailPillItem(
                    destination: dest,
                    selected: selected,
                    onTap: () => onDestinationSelected(index),
                  );
                },
              ),
            ),
            if (onToggleTheme != null) ...[
              const SizedBox(height: 12),
              _RailThemeToggle(
                isDark: isDark,
                onTap: onToggleTheme!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavPillItem extends StatefulWidget {
  const _NavPillItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    required this.compact,
    required this.accentColor,
  });

  final GlassNavDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final Color accentColor;

  @override
  State<_NavPillItem> createState() => _NavPillItemState();
}

class _NavPillItemState extends State<_NavPillItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final fg = widget.selected
        ? glass.textPrimary
        : (_hovered ? glass.textPrimary : glass.textSecondary);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: GlassTokens.springDuration,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
            gradient: widget.selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      glass.accentSapphire.withValues(alpha: glass.isDark ? 0.36 : 0.22),
                      glass.accentViolet.withValues(alpha: glass.isDark ? 0.28 : 0.16),
                    ],
                  )
                : (_hovered
                    ? LinearGradient(
                        colors: [
                          glass.innerSpecular.withValues(alpha: 0.18),
                          glass.innerSpecular.withValues(alpha: 0.08),
                        ],
                      )
                    : null),
            border: widget.selected
                ? Border.all(
                    color: glass.borderHighlight.withValues(alpha: 0.55),
                    width: 1.0,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(widget.destination.icon, size: 20, color: fg),
                  if (widget.destination.badgeCount > 0)
                    Positioned(
                      right: -6,
                      top: -4,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: glass.accentAmber,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                widget.destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: fg,
                      fontWeight:
                          widget.selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 11,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailPillItem extends StatefulWidget {
  const _RailPillItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final GlassNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_RailPillItem> createState() => _RailPillItemState();
}

class _RailPillItemState extends State<_RailPillItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final fg = widget.selected
        ? glass.textPrimary
        : (_hovered ? glass.textPrimary : glass.textSecondary);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: GlassTokens.springDuration,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassTokens.radiusMd),
            gradient: widget.selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      glass.accentSapphire.withValues(alpha: glass.isDark ? 0.36 : 0.22),
                      glass.accentViolet.withValues(alpha: glass.isDark ? 0.28 : 0.16),
                    ],
                  )
                : (_hovered
                    ? LinearGradient(
                        colors: [
                          glass.innerSpecular.withValues(alpha: 0.16),
                          glass.innerSpecular.withValues(alpha: 0.06),
                        ],
                      )
                    : null),
            border: widget.selected
                ? Border.all(
                    color: glass.borderHighlight.withValues(alpha: 0.55),
                    width: 1.0,
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(widget.destination.icon, size: 20, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: fg,
                        fontWeight:
                            widget.selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
              if (widget.destination.badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(GlassTokens.radiusPill),
                    color: glass.accentAmber.withValues(alpha: 0.25),
                  ),
                  child: Text(
                    '${widget.destination.badgeCount}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: glass.accentAmber,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailThemeToggle extends StatefulWidget {
  const _RailThemeToggle({
    required this.isDark,
    required this.onTap,
  });

  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_RailThemeToggle> createState() => _RailThemeToggleState();
}

class _RailThemeToggleState extends State<_RailThemeToggle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassTokens.radiusMd),
            color: _hovered
                ? glass.innerSpecular.withValues(alpha: 0.16)
                : glass.innerSpecular.withValues(alpha: 0.08),
            border: Border.all(color: glass.borderFade),
          ),
          child: Row(
            children: [
              Icon(
                widget.isDark ? LucideIcons.sun : LucideIcons.moon,
                size: 18,
                color: glass.accentAmber,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.isDark ? 'Light Glass' : 'Dark Glass',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: glass.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
