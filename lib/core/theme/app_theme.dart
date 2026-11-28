import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'glass_tokens.dart';

/// Warm Human Design typography helpers pairing friendly `Nunito` headings &
/// UI labels with crisp legible Cyrillic Scripture (`Rubik` / `Lora`).
abstract final class AppTypography {
  static TextStyle scriptureStyle({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.55,
    double letterSpacing = 0.0,
  }) {
    return GoogleFonts.rubik(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle literaryVerseStyle({
    double fontSize = 19,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.6,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle uiHeading({
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w800,
    Color? color,
    double letterSpacing = -0.2,
  }) {
    return GoogleFonts.nunito(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}

/// Light ("Sunlit Linen & Olive Grove") and Dark ("Evening Candlelight")
/// Material 3 themes wired to [GlassThemeExtension].
abstract final class AppTheme {
  static ThemeData light() => _buildTheme(Brightness.light);

  static ThemeData dark() => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final glass = isDark ? GlassThemeExtension.dark : GlassThemeExtension.light;

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: glass.meshBase,
      colorScheme: ColorScheme.fromSeed(
        seedColor: glass.accentAmber,
        brightness: brightness,
        primary: glass.accentAmber,
        secondary: glass.accentEmerald,
        tertiary: glass.accentSapphire,
        error: glass.accentCoral,
        surface: glass.meshBase,
      ),
      extensions: [glass],
    );

    final textTheme = GoogleFonts.nunitoTextTheme(
      baseTheme.textTheme,
    ).apply(
      bodyColor: glass.textPrimary,
      displayColor: glass.textPrimary,
    );

    return baseTheme.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: glass.textPrimary,
      ),
      iconTheme: IconThemeData(color: glass.textPrimary),
      dividerColor: glass.borderMid,
    );
  }
}
