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

  /// Dynamic typography preset for Bible Reader (independent for Russian and any 2nd language/script).
  static TextStyle readerFontStyle(
    String familyId, {
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.5,
  }) {
    return switch (familyId) {
      'Lora' => GoogleFonts.lora(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Nunito' => GoogleFonts.nunito(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Merriweather' => GoogleFonts.merriweather(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Inter' => GoogleFonts.inter(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'PT Serif' => GoogleFonts.ptSerif(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      // Chinese
      'Noto Sans SC' => GoogleFonts.notoSansSc(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Noto Serif SC' => GoogleFonts.notoSerifSc(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'ZCOOL XiaoWei' => GoogleFonts.zcoolXiaoWei(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Ma Shan Zheng' => GoogleFonts.maShanZheng(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      // Japanese
      'Noto Sans JP' => GoogleFonts.notoSansJp(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Noto Serif JP' => GoogleFonts.notoSerifJp(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'M PLUS Rounded 1c' => GoogleFonts.mPlusRounded1c(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      // Korean
      'Noto Sans KR' => GoogleFonts.notoSansKr(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Noto Serif KR' => GoogleFonts.notoSerifKr(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Nanum Gothic' => GoogleFonts.nanumGothic(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Gowun Batang' => GoogleFonts.gowunBatang(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      // Arabic
      'Cairo' => GoogleFonts.cairo(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Amiri' => GoogleFonts.amiri(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Noto Naskh Arabic' => GoogleFonts.notoNaskhArabic(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Tajawal' => GoogleFonts.tajawal(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      // Hebrew
      'Frank Ruhl Libre' => GoogleFonts.frankRuhlLibre(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      'Heebo' => GoogleFonts.heebo(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
      _ => GoogleFonts.rubik(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
        ),
    };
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
      canvasColor: glass.meshBase,
      cardColor: glass.surfaceFillTop,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: glass.textPrimary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: glass.surfaceFillElevated,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: glass.surfaceFillElevated,
        surfaceTintColor: Colors.transparent,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: glass.textPrimary,
          side: BorderSide(color: glass.borderHighlight, width: 1.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlassTokens.radiusMd),
          ),
        ),
      ),
      iconTheme: IconThemeData(color: glass.textPrimary),
      dividerColor: Colors.transparent,
      dividerTheme: DividerThemeData(
        color: glass.borderMid.withValues(alpha: 0.45),
        thickness: 0.8,
      ),
    );
  }
}
