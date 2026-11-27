import 'package:material_ui/material_ui.dart';

/// Design tokens for the Modern Apple Liquid Glass design system.
abstract final class GlassTokens {
  static const double blurSubtle = 18.0;
  static const double blurCard = 22.0;
  static const double blurElevated = 26.0;

  static const double radiusSm = 16.0;
  static const double radiusMd = 20.0;
  static const double radiusLg = 26.0;
  static const double radiusPill = 999.0;

  static const List<Color> unitPalette = [
    Color(0xFF0EA5E9), // Unit 1: Electric Sky
    Color(0xFF8B5CF6), // Unit 2: Royal Violet
    Color(0xFF10B981), // Unit 3: Fresh Emerald
    Color(0xFFF97316), // Unit 4: Warm Tangerine
    Color(0xFFEAB308), // Unit 5: Sunny Gold
    Color(0xFFEC4899), // Unit 6: Rose Berry
  ];

  static Color unitColorFor(int unitNumber) {
    final idx = (unitNumber - 1).abs() % unitPalette.length;
    return unitPalette[idx];
  }

  static const double borderStroke = 1.25;

  static const double wideBreakpoint = 720.0;
  static const double maxContentWidth = 800.0;

  static const Duration springDuration = Duration(milliseconds: 280);
  static const Duration ambientDuration = Duration(seconds: 16);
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
    meshBase: Color(0xFF070B18),
    meshSapphire: Color(0xFF1A4B9C),
    meshViolet: Color(0xFF563A9C),
    meshAmber: Color(0xFFD98A2B),
    surfaceFillTop: Color(0x2BFFFFFF),
    surfaceFillBottom: Color(0x12FFFFFF),
    surfaceFillElevated: Color(0x36FFFFFF),
    borderHighlight: Color(0x99FFFFFF),
    borderMid: Color(0x38FFFFFF),
    borderFade: Color(0x14FFFFFF),
    innerSpecular: Color(0x28FFFFFF),
    shadowColor: Color(0x5508122E),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFB8C4DC),
    textTertiary: Color(0xFF7D8BA8),
    accentSapphire: Color(0xFF38BDF8),
    accentViolet: Color(0xFFA78BFA),
    accentAmber: Color(0xFFFB923C),
    accentEmerald: Color(0xFF22C55E),
    accentCoral: Color(0xFFF43F5E),
    accentGold: Color(0xFFFACC15),
  );

  static const light = GlassThemeExtension(
    isDark: false,
    meshBase: Color(0xFFF3F6FC),
    meshSapphire: Color(0xFFB8DCFF),
    meshViolet: Color(0xFFDCD3FF),
    meshAmber: Color(0xFFFFE5B4),
    surfaceFillTop: Color(0xB8FFFFFF),
    surfaceFillBottom: Color(0x70FFFFFF),
    surfaceFillElevated: Color(0xCCFFFFFF),
    borderHighlight: Color(0xFFFFFFFF),
    borderMid: Color(0x99FFFFFF),
    borderFade: Color(0x3D94A3B8),
    innerSpecular: Color(0xD8FFFFFF),
    shadowColor: Color(0x245175B8),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textTertiary: Color(0xFF64748B),
    accentSapphire: Color(0xFF0EA5E9),
    accentViolet: Color(0xFF8B5CF6),
    accentAmber: Color(0xFFF97316),
    accentEmerald: Color(0xFF22C55E),
    accentCoral: Color(0xFFF43F5E),
    accentGold: Color(0xFFD97706),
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
