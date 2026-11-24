import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

abstract class AppTheme {
  static TextTheme _textTheme(Brightness brightness) {
    // Body and base readable typography powered by Inter
    final base = brightness == Brightness.light
        ? GoogleFonts.interTextTheme()
        : GoogleFonts.interTextTheme(ThemeData.dark().textTheme);

    final primaryText = brightness == Brightness.light
        ? AppColors.lightText
        : AppColors.darkText;
    final secondaryText = brightness == Brightness.light
        ? AppColors.lightTextSecondary
        : AppColors.darkTextSecondary;

    // Distinctive, sharp geometric editorial headings powered by Plus Jakarta Sans
    TextStyle headingStyle({
      required double size,
      required FontWeight weight,
      double? letterSpacing,
      double? height,
    }) =>
        GoogleFonts.plusJakartaSans(
          fontSize: size,
          fontWeight: weight,
          letterSpacing: letterSpacing,
          height: height,
          color: primaryText,
        );

    return base.copyWith(
      displayLarge: headingStyle(size: 34, weight: FontWeight.w800, letterSpacing: -1.0),
      displayMedium: headingStyle(size: 28, weight: FontWeight.w800, letterSpacing: -0.8),
      displaySmall: headingStyle(size: 24, weight: FontWeight.w700, letterSpacing: -0.6),
      headlineLarge: headingStyle(size: 22, weight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: headingStyle(size: 20, weight: FontWeight.w800, letterSpacing: -0.4),
      headlineSmall: headingStyle(size: 18, weight: FontWeight.w700, letterSpacing: -0.3),
      titleLarge: headingStyle(size: 17, weight: FontWeight.w700, letterSpacing: -0.2),
      titleMedium: headingStyle(size: 15, weight: FontWeight.w600, letterSpacing: -0.1),
      titleSmall: headingStyle(size: 14, weight: FontWeight.w600),
      bodyLarge: base.bodyLarge?.copyWith(
        fontFamily: GoogleFonts.inter().fontFamily,
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontFamily: GoogleFonts.inter().fontFamily,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontFamily: GoogleFonts.inter().fontFamily,
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: secondaryText,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: primaryText,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: secondaryText,
      ),
    );
  }

  /// Sharp, authoritative editorial heading style powered by Plus Jakarta Sans.
  static TextStyle heading({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w800,
    Color? color,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  /// High-impact geometric numerals (for XP, timer, streak days, score percent).
  static TextStyle numeral({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w900,
    Color? color,
    double? letterSpacing = -0.5,
    double? height = 1.0,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  /// Readable body typography powered by Inter.
  static TextStyle body({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle _appBarTitleStyle(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: color,
      );

  static const OutlinedBorder _buttonShape = StadiumBorder();

  static OutlineInputBorder get _inputBorder => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        borderSide: BorderSide.none,
      );

  static InputDecorationTheme _inputDecorationTheme({
    required Color fill,
    required Color label,
  }) =>
      InputDecorationTheme(
        filled: true,
        fillColor: fill,
        labelStyle: TextStyle(color: label),
        border: _inputBorder,
        enabledBorder: _inputBorder,
        focusedBorder: _inputBorder,
        disabledBorder: _inputBorder,
        errorBorder: _inputBorder,
        focusedErrorBorder: _inputBorder,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      );

  static ButtonStyle _primaryButtonStyle({
    required Color background,
  }) =>
      ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: Colors.white,
        shadowColor: Colors.transparent,
        elevation: 0,
        minimumSize: const Size(double.infinity, 56),
        shape: _buttonShape,
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.1,
        ),
      );

  static ButtonStyle _outlinedButtonStyle({
    required Color foreground,
    required Color sideColor,
  }) =>
      OutlinedButton.styleFrom(
        foregroundColor: foreground,
        minimumSize: const Size(double.infinity, 56),
        side: BorderSide(color: sideColor, width: 2),
        shape: _buttonShape,
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.1,
        ),
      );

  static ButtonStyle _filledButtonStyle({
    required Color background,
  }) =>
      FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 56),
        shape: _buttonShape,
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.1,
        ),
      );

  static ButtonStyle get _textButtonStyle => TextButton.styleFrom(
        shape: _buttonShape,
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      );

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryTextColor =
        isDark ? AppColors.darkText : AppColors.lightText;
    final inputFill =
        isDark ? AppColors.darkInput : AppColors.lightInput;
    final inputLabel =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final borderColor =
        isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: _textTheme(brightness),
      colorScheme: isDark
          ? const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              secondary: AppColors.secondary,
              onSecondary: Colors.white,
              tertiary: AppColors.skyDark,
              error: AppColors.error,
              surface: AppColors.darkSurface,
              onSurface: AppColors.darkText,
            )
          : const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              secondary: AppColors.secondary,
              onSecondary: Colors.white,
              tertiary: AppColors.skyDark,
              error: AppColors.error,
              surface: AppColors.lightSurface,
              onSurface: AppColors.lightText,
            ),
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: primaryTextColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _appBarTitleStyle(primaryTextColor),
      ),
      inputDecorationTheme: _inputDecorationTheme(
        fill: inputFill,
        label: inputLabel,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _primaryButtonStyle(
          background: AppColors.primary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _filledButtonStyle(background: AppColors.primary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _outlinedButtonStyle(
          foreground: isDark ? AppColors.primaryLight : AppColors.primaryDark,
          sideColor: isDark ? AppColors.primaryLight : AppColors.primary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: _textButtonStyle),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: borderColor),
        ),
      ),
    );
  }
}
