import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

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

/// Shared by leaderboard entries, shop items and diamond transactions.
extension IziListTypography on TextTheme {
  TextStyle get listTitle =>
      titleMedium!.copyWith(fontSize: 17, fontWeight: FontWeight.w600);

  TextStyle get compactValue =>
      labelLarge!.copyWith(fontSize: 14, fontWeight: FontWeight.w600);

  TextStyle get sectionLabel => labelLarge!.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: .9,
      );
}

abstract final class AppTheme {
  static String get _fontFamily => defaultTargetPlatform == TargetPlatform.iOS
      ? 'IziRoundedIOS'
      : 'IziRounded';

  static ThemeData dark() => _buildTheme(AppPalette.dark);

  static ThemeData _buildTheme(AppPalette palette) {
    final isDark = palette.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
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

    final baseTextTheme = base.textTheme;
    final displayWordmarkStyle = TextStyle(
      fontFamily: _fontFamily,
      fontSize: 42,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
    );

    final textTheme = baseTextTheme
        .copyWith(
          displayLarge: displayWordmarkStyle,
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            height: 1.2,
          ),
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.3,
            height: 1.25,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.2,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          bodyLarge: baseTextTheme.bodyLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
          labelLarge: baseTextTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
        )
        .apply(
          bodyColor: palette.ink,
          displayColor: palette.ink,
        );

    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      }),
      textTheme: textTheme,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? palette.primary : AppColors.secondaryDark,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const Icon(PhosphorIconsBold.arrowLeft, size: 28),
        closeButtonIconBuilder: (_) =>
            const Icon(PhosphorIconsBold.x, size: 28),
      ),
      appBarTheme: AppBarTheme(
        titleTextStyle: textTheme.headlineMedium,
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        dragHandleColor: palette.borderStrong,
        dragHandleSize: const Size(48, 6),
        modalBarrierColor: const Color(0xB507151E),
        clipBehavior: Clip.antiAlias,
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),
      ),
      dividerColor: isDark ? palette.border : palette.border,
      extensions: <ThemeExtension<dynamic>>[palette],
    );
  }
}
