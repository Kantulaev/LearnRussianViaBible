import 'package:material_ui/material_ui.dart';

/// Shared bottom clearance constant for mobile floating navigation bar.
const double kMobileNavTotalHeight = 76.0;

/// Helper returning exact scroll bottom padding to clear mobile nav + safe area.
double mobileNavScrollBottomPadding(BuildContext context) {
  final isWide = MediaQuery.sizeOf(context).width >= GlassTokens.wideBreakpoint;
  if (isWide) return 32.0;
  return MediaQuery.paddingOf(context).bottom + kMobileNavTotalHeight + 28.0;
}

/// Design tokens for the Warm Human Design system
/// ("Sunlit Linen & Olive Grove" Light Mode & "Evening Candlelight" Dark Mode).
abstract final class GlassTokens {
  static const double blurSubtle = 0.0;
  static const double blurCard = 0.0;
  static const double blurElevated = 0.0;

  static const double radiusSm = 16.0;
  static const double radiusMd = 20.0;
  static const double radiusLg = 24.0;
  static const double radiusPill = 999.0;

  static const List<Color> unitPalette = [
    Color(0xFF0EA5E9), // Unit 1: Sky
    Color(0xFF2F8F6B), // Unit 2: Olive-Emerald
    Color(0xFF8265A7), // Unit 3: Warm Fig / Lavender
    Color(0xFFD9822B), // Unit 4: Honey Gold-Amber
    Color(0xFFEC4899), // Unit 5: Warm Rose
    Color(0xFFF97316), // Unit 6: Apricot Clay
    Color(0xFF3A82A8), // Unit 7: Galilean Sky
  ];

  static Color unitColorFor(int unitNumber) {
    final idx = (unitNumber - 1).abs() % unitPalette.length;
    return unitPalette[idx];
  }

  static const double borderStroke = 1.2;
  static const double minTouchTarget = 44.0;

  static const double wideBreakpoint = 720.0;
  static const double maxContentWidth = 800.0;

  static const Duration springDuration = Duration(milliseconds: 240);
  static const Duration ambientDuration = Duration(seconds: 18);
}

/// Theme extension supplying Light and Dark Liquid Glass color tokens.
@immutable
class GlassThemeExtension extends ThemeExtension<GlassThemeExtension> {
  const GlassThemeExtension({
    required this.isDark,
    required this.meshBase,
    required this.meshSapphire,
    required this.meshViolet,
    required this.meshAmber,
    required this.surfaceFillTop,
    required this.surfaceFillBottom,
    required this.surfaceFillElevated,
    required this.borderHighlight,
    required this.borderMid,
    required this.borderFade,
    required this.innerSpecular,
    required this.shadowColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accentSapphire,
    required this.accentViolet,
    required this.accentAmber,
    required this.accentEmerald,
    required this.accentCoral,
    required this.accentGold,
  });

  final bool isDark;
  final Color meshBase;
  final Color meshSapphire;
  final Color meshViolet;
  final Color meshAmber;
  final Color surfaceFillTop;
  final Color surfaceFillBottom;
  final Color surfaceFillElevated;
  final Color borderHighlight;
  final Color borderMid;
  final Color borderFade;
  final Color innerSpecular;
  final Color shadowColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accentSapphire;
  final Color accentViolet;
  final Color accentAmber;
  final Color accentEmerald;
  final Color accentCoral;
  final Color accentGold;

  static const dark = GlassThemeExtension(
    isDark: true,
    meshBase: Color(0xFF0A0D13),
    meshSapphire: Color(0xFF101725),
    meshViolet: Color(0xFF151326),
    meshAmber: Color(0xFF1D1813),
    surfaceFillTop: Color(0xFF151B26),
    surfaceFillBottom: Color(0xFF111620),
    surfaceFillElevated: Color(0xFF1C2434),
    borderHighlight: Color(0xFF2B3549),
    borderMid: Color(0xFF222B3C),
    borderFade: Color(0xFF19202D),
    innerSpecular: Color(0xFF232C3E),
    shadowColor: Color(0x70000000),
    textPrimary: Color(0xFFF3F6FC),
    textSecondary: Color(0xFFB1BACB),
    textTertiary: Color(0xFF778399),
    accentSapphire: Color(0xFF56B2E8),
    accentViolet: Color(0xFFA78BFA),
    accentAmber: Color(0xFFF59E0B),
    accentEmerald: Color(0xFF34D399),
    accentCoral: Color(0xFFF87171),
    accentGold: Color(0xFFFBBF24),
  );

  static const light = GlassThemeExtension(
    isDark: false,
    meshBase: Color(0xFFFAF6F0),
    meshSapphire: Color(0xFFF5EDE2),
    meshViolet: Color(0xFFFEF3E2),
    meshAmber: Color(0xFFF7E5CE),
    surfaceFillTop: Color(0xFFFFFFFF),
    surfaceFillBottom: Color(0xFFFFFDF8),
    surfaceFillElevated: Color(0xFFFFFFFF),
    borderHighlight: Color(0xFFEAE0D4),
    borderMid: Color(0xFFE5D9CA),
    borderFade: Color(0xFFEFE5D9),
    innerSpecular: Color(0xFFFFFBF4),
    shadowColor: Color(0x144A3728),
    textPrimary: Color(0xFF2C221E),
    textSecondary: Color(0xFF6E5D53),
    textTertiary: Color(0xFF9C897E),
    accentSapphire: Color(0xFF3A82A8),
    accentViolet: Color(0xFF8265A7),
    accentAmber: Color(0xFFD9822B),
    accentEmerald: Color(0xFF2F8F6B),
    accentCoral: Color(0xFFD65A5A),
    accentGold: Color(0xFFE89B48),
  );

  @override
  GlassThemeExtension copyWith({
    bool? isDark,
    Color? meshBase,
    Color? meshSapphire,
    Color? meshViolet,
    Color? meshAmber,
    Color? surfaceFillTop,
    Color? surfaceFillBottom,
    Color? surfaceFillElevated,
    Color? borderHighlight,
    Color? borderMid,
    Color? borderFade,
    Color? innerSpecular,
    Color? shadowColor,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accentSapphire,
    Color? accentViolet,
    Color? accentAmber,
    Color? accentEmerald,
    Color? accentCoral,
    Color? accentGold,
  }) {
    return GlassThemeExtension(
      isDark: isDark ?? this.isDark,
      meshBase: meshBase ?? this.meshBase,
      meshSapphire: meshSapphire ?? this.meshSapphire,
      meshViolet: meshViolet ?? this.meshViolet,
      meshAmber: meshAmber ?? this.meshAmber,
      surfaceFillTop: surfaceFillTop ?? this.surfaceFillTop,
      surfaceFillBottom: surfaceFillBottom ?? this.surfaceFillBottom,
      surfaceFillElevated: surfaceFillElevated ?? this.surfaceFillElevated,
      borderHighlight: borderHighlight ?? this.borderHighlight,
      borderMid: borderMid ?? this.borderMid,
      borderFade: borderFade ?? this.borderFade,
      innerSpecular: innerSpecular ?? this.innerSpecular,
      shadowColor: shadowColor ?? this.shadowColor,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accentSapphire: accentSapphire ?? this.accentSapphire,
      accentViolet: accentViolet ?? this.accentViolet,
      accentAmber: accentAmber ?? this.accentAmber,
      accentEmerald: accentEmerald ?? this.accentEmerald,
      accentCoral: accentCoral ?? this.accentCoral,
      accentGold: accentGold ?? this.accentGold,
    );
  }

  @override
  GlassThemeExtension lerp(
    covariant ThemeExtension<GlassThemeExtension>? other,
    double t,
  ) {
    if (other is! GlassThemeExtension) return this;
    return GlassThemeExtension(
      isDark: t < 0.5 ? isDark : other.isDark,
      meshBase: Color.lerp(meshBase, other.meshBase, t)!,
      meshSapphire: Color.lerp(meshSapphire, other.meshSapphire, t)!,
      meshViolet: Color.lerp(meshViolet, other.meshViolet, t)!,
      meshAmber: Color.lerp(meshAmber, other.meshAmber, t)!,
      surfaceFillTop: Color.lerp(surfaceFillTop, other.surfaceFillTop, t)!,
      surfaceFillBottom:
          Color.lerp(surfaceFillBottom, other.surfaceFillBottom, t)!,
      surfaceFillElevated:
          Color.lerp(surfaceFillElevated, other.surfaceFillElevated, t)!,
      borderHighlight: Color.lerp(borderHighlight, other.borderHighlight, t)!,
      borderMid: Color.lerp(borderMid, other.borderMid, t)!,
      borderFade: Color.lerp(borderFade, other.borderFade, t)!,
      innerSpecular: Color.lerp(innerSpecular, other.innerSpecular, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accentSapphire: Color.lerp(accentSapphire, other.accentSapphire, t)!,
      accentViolet: Color.lerp(accentViolet, other.accentViolet, t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      accentEmerald: Color.lerp(accentEmerald, other.accentEmerald, t)!,
      accentCoral: Color.lerp(accentCoral, other.accentCoral, t)!,
      accentGold: Color.lerp(accentGold, other.accentGold, t)!,
    );
  }
}

/// Convenient accessor for [GlassThemeExtension].
extension GlassThemeContext on BuildContext {
  GlassThemeExtension get glass =>
      Theme.of(this).extension<GlassThemeExtension>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? GlassThemeExtension.dark
          : GlassThemeExtension.light);
}
