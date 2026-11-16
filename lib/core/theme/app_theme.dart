import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

abstract class AppTheme {
  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.light
        ? GoogleFonts.poppinsTextTheme()
        : GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme);

    final primaryText = brightness == Brightness.light
        ? AppColors.lightText
        : AppColors.darkText;
    final secondaryText = brightness == Brightness.light
        ? AppColors.lightTextSecondary
        : AppColors.darkTextSecondary;

    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: primaryText,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: primaryText,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        color: primaryText,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: primaryText,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: primaryText,
      ),
      bodyLarge: base.bodyLarge?.copyWith(height: 1.5, color: primaryText),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.4, color: primaryText),
      bodySmall: base.bodySmall?.copyWith(color: secondaryText),
      labelLarge: base.labelLarge?.copyWith(color: primaryText),
      labelMedium: base.labelMedium?.copyWith(color: primaryText),
      labelSmall: base.labelSmall?.copyWith(color: secondaryText),
    );
  }

  static TextStyle _appBarTitleStyle(Color color) => GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w800,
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
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.2,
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
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.2,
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
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.2,
        ),
      );

  static ButtonStyle get _textButtonStyle => TextButton.styleFrom(
        shape: _buttonShape,
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      );

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: GoogleFonts.poppins().fontFamily,
        textTheme: _textTheme(Brightness.light),
        colorScheme: const ColorScheme.light(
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
          foregroundColor: AppColors.lightText,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: _appBarTitleStyle(AppColors.lightText),
        ),
        inputDecorationTheme: _inputDecorationTheme(
          fill: AppColors.lightInput,
          label: AppColors.lightTextSecondary,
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
            foreground: AppColors.primaryDark,
            sideColor: AppColors.primary,
          ),
        ),
        textButtonTheme: TextButtonThemeData(style: _textButtonStyle),
        cardTheme: CardThemeData(
          color: AppColors.lightSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            side: const BorderSide(color: AppColors.lightBorder),
          ),
        ),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: GoogleFonts.poppins().fontFamily,
        textTheme: _textTheme(Brightness.dark),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          secondary: AppColors.secondary,
          onSecondary: Colors.white,
          tertiary: AppColors.skyDark,
          error: AppColors.error,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkText,
        ),
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.darkText,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: _appBarTitleStyle(AppColors.darkText),
        ),
        inputDecorationTheme: _inputDecorationTheme(
          fill: AppColors.darkInput,
          label: AppColors.darkTextSecondary,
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
            foreground: AppColors.primaryLight,
            sideColor: AppColors.primaryLight,
          ),
        ),
        textButtonTheme: TextButtonThemeData(style: _textButtonStyle),
        cardTheme: CardThemeData(
          color: AppColors.darkSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            side: const BorderSide(color: AppColors.darkBorder),
          ),
        ),
      );
}
