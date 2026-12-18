import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

abstract final class AppTheme {
  static ThemeData light({bool useGoogleFonts = true}) =>
      _buildTheme(AppPalette.light, useGoogleFonts: useGoogleFonts);

  static ThemeData dark({bool useGoogleFonts = true}) =>
      _buildTheme(AppPalette.dark, useGoogleFonts: useGoogleFonts);

  static ThemeData _buildTheme(
    AppPalette palette, {
    required bool useGoogleFonts,
  }) {
    final isDark = palette.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      scaffoldBackgroundColor: palette.canvas,
      colorScheme: ColorScheme(
        brightness: palette.brightness,
        primary: palette.primary,
        onPrimary: AppColors.lightText,
        secondary: AppColors.secondary,
        onSecondary: Colors.white,
        error: palette.error,
        onError: Colors.white,
        surface: palette.surface,
        onSurface: palette.ink,
      ),
    );

    final baseTextTheme = useGoogleFonts
        ? GoogleFonts.fredokaTextTheme(base.textTheme)
        : base.textTheme;

    final displayWordmarkStyle = useGoogleFonts
        ? GoogleFonts.fredoka(
            fontSize: 42,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          )
        : const TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          );

    final textTheme = baseTextTheme
        .copyWith(
          displayLarge: displayWordmarkStyle,
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.2,
          ),
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            height: 1.25,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: baseTextTheme.bodyLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.45,
          ),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
          labelLarge: baseTextTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        )
        .apply(
          bodyColor: palette.ink,
          displayColor: palette.ink,
        );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      dividerColor: isDark ? palette.border : palette.border,
      extensions: <ThemeExtension<dynamic>>[palette],
    );
  }
}
