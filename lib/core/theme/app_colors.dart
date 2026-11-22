import 'package:flutter/material.dart';

abstract class AppColors {
  // Brand — aligned with dim.gov.az (#008ACE / #0067BB / #00569C)
  static const primary = Color(0xFF008ACE);
  static const primaryDark = Color(0xFF0067BB);
  static const primaryLight = Color(0xFF3BADE0);
  static const secondary = Color(0xFFF0AD4E);
  static const secondaryDark = Color(0xFFE09428);
  static const error = Color(0xFFD9534F);
  static const errorDark = Color(0xFFB94A48);
  static const success = Color(0xFF22C55E);
  static const successDark = Color(0xFF16A34A);
  static const successLight = Color(0xFF4ADE80);

  // Accent surfaces
  static const sage = Color(0xFFB8DFF5);
  static const sageDark = Color(0xFF0067BB);
  static const rose = Color(0xFFF5C6C6);
  static const roseDark = Color(0xFFD9534F);
  static const sky = Color(0xFFA8DCFF);
  static const skyDark = Color(0xFF008ACE);
  static const sand = Color(0xFFFFE9A0);
  static const sandDark = Color(0xFFF0AD4E);
  static const peach = Color(0xFFFFD0A8);
  static const lavender = Color(0xFFDDD4FF);

  // Light neutrals — dim.gov.az #f5f5f5 / #222
  static const lightBackground = Color(0xFFF5F5F5);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInput = Color(0xFFEBEEF1);
  static const lightBorder = Color(0xFFDDDDDD);
  static const lightText = Color(0xFF222222);
  static const lightTextSecondary = Color(0xFF555555);

  // Dark neutrals — cool navy charcoal
  static const darkBackground = Color(0xFF0A1018);
  static const darkSurface = Color(0xFF121A24);
  static const darkInput = Color(0xFF1A2430);
  static const darkBorder = Color(0xFF2A3644);
  static const darkText = Color(0xFFF3F4F6);
  static const darkTextSecondary = Color(0xFFAAB4C2);

  static const navPill = primary;

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary],
  );

  static const streakGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFC56E), secondary],
  );

  static const skyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC4E8FF), skyDark],
  );

  /// Shared screen wash — same as istiqamət (track select).
  static const homeBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE8F1F7),
      sage,
      lightBackground,
    ],
  );

  static const homeBackgroundGradientDark = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF152433),
      Color(0xFF0E1620),
      darkBackground,
    ],
  );

  static LinearGradient screenBackground(bool isDark) =>
      isDark ? homeBackgroundGradientDark : homeBackgroundGradient;

  /// Subtle tinted surface for premium cards (less pastel wash).
  static Color accentFill(Color color, bool isDark) => Color.lerp(
        isDark ? darkSurface : lightSurface,
        color,
        isDark ? 0.28 : 0.14,
      )!;

  /// Stronger accent tint for badges, chips, and highlights.
  static Color accentFillStrong(Color color, bool isDark) => Color.lerp(
        isDark ? darkSurface : lightSurface,
        color,
        isDark ? 0.38 : 0.28,
      )!;

  /// Soft chip / inset surface on accent cards.
  static Color accentChip(Color color, bool isDark) => Color.lerp(
        isDark ? darkInput : lightInput,
        color,
        isDark ? 0.18 : 0.1,
      )!;

  static Color successColor(bool isDark) => isDark ? successLight : successDark;

  static Color border(bool isDark) => isDark ? darkBorder : lightBorder;

  static Color textSecondary(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;

  static Color surface(bool isDark) => isDark ? darkSurface : lightSurface;
}
