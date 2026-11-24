import 'package:flutter/material.dart';

abstract class AppColors {
  // Pillar 1: Deep Azure (#0052CC) — authoritative, sharp, high contrast
  static const primary = Color(0xFF0052CC);
  static const primaryDark = Color(0xFF003D99);
  static const primaryLight = Color(0xFF2684FF);

  // Pillar 2: Trophy Amber (#F59E0B) — achievement, streak, victory
  static const secondary = Color(0xFFF59E0B);
  static const secondaryDark = Color(0xFFD97706);
  static const secondaryLight = Color(0xFFFCD34D);

  // Pillar 4: Semantic (Emerald & Crimson)
  static const error = Color(0xFFEF4444);
  static const errorDark = Color(0xFFDC2626);
  static const success = Color(0xFF10B981);
  static const successDark = Color(0xFF059669);
  static const successLight = Color(0xFF34D399);

  // Accent surfaces (Purposeful, vivid tints aligned with 4 pillars)
  static const sage = Color(0xFFD1FAE5);
  static const sageDark = Color(0xFF059669);
  static const rose = Color(0xFFFEE2E2);
  static const roseDark = Color(0xFFDC2626);
  static const sky = Color(0xFFE0F2FE);
  static const skyDark = Color(0xFF0284C7);
  static const sand = Color(0xFFFEF3C7);
  static const sandDark = Color(0xFFD97706);
  static const peach = Color(0xFFFFEDD5);
  static const lavender = Color(0xFFEDE9FE);

  // Pillar 3: Porcelain Slate Neutrals — Light
  static const lightBackground = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInput = Color(0xFFF1F5F9);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightText = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF475569);

  // Pillar 3: Obsidian Slate Neutrals — Dark (OLED / Slate)
  static const darkBackground = Color(0xFF070B12);
  static const darkSurface = Color(0xFF0F172A);
  static const darkInput = Color(0xFF1E293B);
  static const darkBorder = Color(0xFF334155);
  static const darkText = Color(0xFFF8FAFC);
  static const darkTextSecondary = Color(0xFF94A3B8);

  static const navPill = primary;

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary],
  );

  static const streakGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondaryLight, secondary],
  );

  static const skyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFBAE6FD), skyDark],
  );

  /// Shared screen wash — Porcelain Slate wash
  static const homeBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFEEF4F9),
      Color(0xFFF8FAFC),
      lightBackground,
    ],
  );

  static const homeBackgroundGradientDark = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0C1523),
      Color(0xFF090E17),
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
