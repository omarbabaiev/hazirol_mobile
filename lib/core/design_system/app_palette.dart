import 'package:flutter/material.dart';

/// Core brand and surface color tokens for Hazırol.
abstract final class AppColors {
  /// Choose a text color with at least 4.5:1 contrast on an opaque accent.
  static Color onAccent(Color background) {
    final luminance = background.computeLuminance();
    if ((luminance + .05) / (darkBackground.computeLuminance() + .05) >= 4.5) {
      return darkBackground;
    }
    return 1.05 / (luminance + .05) >= 4.5 ? Colors.white : Colors.black;
  }

  // Brand
  static const iziOrange = Color(0xFFFF8D22);
  static const primary = Color(0xFFFFBE32);
  static const primaryShadow = Color(0xFFD39410);
  static const primaryLight = Color(0xFFFFE4A0);
  static const secondary = Color(0xFF138C8C);
  static const secondaryDark = Color(0xFF096B6B);
  static const secondaryLight = Color(0xFFD1F2EF);

  // Dark theme
  static const darkBackground = Color(0xFF131F23);
  static const darkSurface = Color(0xFF1F2933);
  static const darkCard = Color(0xFF29363F);
  static const darkBorder = Color(0xFF34434B);
  static const darkText = Color(0xFFF5F7FA);
  static const darkSecondaryText = Color(0xFF91A1AB);

  // Dark ink used on bright yellow/orange accents
  static const lightText = Color(0xFF263238);

  // Semantic
  static const success = Color(0xFF58CC02);
  static const successShadow = Color(0xFF46A302);
  static const error = Color(0xFFFF5C5C);
  static const errorShadow = Color(0xFFCC3333);
  static const info = Color(0xFF1CB0F6);
  static const streak = Color(0xFFFF9600);
  static const streakAccent = Color(0xFFFF76A3);
  static const streakShadow = Color(0xFFBE164F);
  static const premium = Color(0xFFCE82FF);
  static const xp = Color(0xFFFFD700);
}

/// Vibrant color set dedicated to an academic subject.
@immutable
class SubjectAccent {
  const SubjectAccent({
    required this.primary,
    required this.shadow,
    required this.tintLight,
    required this.tintDark,
    this.lightInk,
    this.darkInk,
  });

  final Color primary;
  final Color shadow;
  final Color tintLight;
  final Color tintDark;
  final Color? lightInk;
  final Color? darkInk;

  Color tint(Brightness brightness) =>
      brightness == Brightness.dark ? tintDark : tintLight;

  Color inkFor(Brightness brightness) => brightness == Brightness.dark
      ? (darkInk ?? primary)
      : (lightInk ?? shadow);

  static SubjectAccent lerp(SubjectAccent a, SubjectAccent b, double t) {
    return SubjectAccent(
      primary: Color.lerp(a.primary, b.primary, t) ?? a.primary,
      shadow: Color.lerp(a.shadow, b.shadow, t) ?? a.shadow,
      tintLight: Color.lerp(a.tintLight, b.tintLight, t) ?? a.tintLight,
      tintDark: Color.lerp(a.tintDark, b.tintDark, t) ?? a.tintDark,
      lightInk: Color.lerp(a.lightInk, b.lightInk, t),
      darkInk: Color.lerp(a.darkInk, b.darkInk, t),
    );
  }
}

/// Semantic color tokens for Hazırol v2 ("Canlı & Motivasiyaedici").
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.primaryShadow,
    required this.primaryTint,
    required this.success,
    required this.successShadow,
    required this.successTint,
    required this.error,
    required this.errorShadow,
    required this.errorTint,
    required this.warning,
    required this.warningShadow,
    required this.warningTint,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.borderStrong,
    required this.ink,
    required this.muted,
  });

  final Brightness brightness;
  Color get questionBackground => brightness == Brightness.dark
      ? const Color(0xFF482A16)
      : const Color(0xFFFFE8CE);
  Color get questionInk => brightness == Brightness.dark
      ? const Color(0xFFFFB966)
      : const Color(0xFF843700);
  final Color primary;
  final Color primaryShadow;
  final Color primaryTint;
  final Color success;
  final Color successShadow;
  final Color successTint;
  final Color error;
  final Color errorShadow;
  final Color errorTint;
  final Color warning;
  final Color warningShadow;
  final Color warningTint;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color borderStrong;
  final Color ink;
  final Color muted;

  static const dark = AppPalette(
    brightness: Brightness.dark,
    primary: AppColors.primary,
    primaryShadow: AppColors.primaryShadow,
    primaryTint: Color(0xFF332A14),
    success: AppColors.success,
    successShadow: AppColors.successShadow,
    successTint: Color(0xFF193310),
    error: AppColors.error,
    errorShadow: AppColors.errorShadow,
    errorTint: Color(0xFF381A1F),
    warning: AppColors.streak,
    warningShadow: AppColors.primaryShadow,
    warningTint: Color(0xFF352612),
    canvas: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkCard,
    border: AppColors.darkBorder,
    borderStrong: Color(0xFF42545E),
    ink: AppColors.darkText,
    muted: AppColors.darkSecondaryText,
  );

  static const Map<String, SubjectAccent> subjectAccents = {
    'informatics': SubjectAccent(
      primary: Color(0xFF7C3AED),
      shadow: Color(0xFF5B21B6),
      tintLight: Color(0xFFF3E8FF),
      tintDark: Color(0xFF2B1B4D),
      darkInk: Color(0xFFC4B5FD),
    ),
    'logic': SubjectAccent(
      primary: Color(0xFF0EA5E9),
      shadow: Color(0xFF0369A1),
      tintLight: Color(0xFFE0F2FE),
      tintDark: Color(0xFF112C44),
      darkInk: Color(0xFF38BDF8),
    ),
    'azerbaijani': SubjectAccent(
      primary: Color(0xFFF97316),
      shadow: Color(0xFFC2410C),
      tintLight: Color(0xFFFFEDD5),
      tintDark: Color(0xFF3A2212),
      darkInk: Color(0xFFFB923C),
    ),
    'english': SubjectAccent(
      primary: Color(0xFFEC4899),
      shadow: Color(0xFFBE185D),
      tintLight: Color(0xFFFCE7F3),
      tintDark: Color(0xFF3D172E),
      darkInk: Color(0xFFF472B6),
    ),
    'general': SubjectAccent(
      primary: AppColors.primary,
      shadow: AppColors.primaryShadow,
      tintLight: Color(0xFFFFF6DC),
      tintDark: Color(0xFF332A14),
      lightInk: Color(0xFF9C4900),
      darkInk: AppColors.primary,
    ),
  };

  SubjectAccent accentFor(String key) {
    return subjectAccents[key] ??
        SubjectAccent(
          primary: primary,
          shadow: primaryShadow,
          tintLight: dark.primaryTint,
          tintDark: dark.primaryTint,
          lightInk: const Color(0xFF9C4900),
          darkInk: primary,
        );
  }

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? primary,
    Color? primaryShadow,
    Color? primaryTint,
    Color? success,
    Color? successShadow,
    Color? successTint,
    Color? error,
    Color? errorShadow,
    Color? errorTint,
    Color? warning,
    Color? warningShadow,
    Color? warningTint,
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? borderStrong,
    Color? ink,
    Color? muted,
  }) {
    return AppPalette(
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      primaryShadow: primaryShadow ?? this.primaryShadow,
      primaryTint: primaryTint ?? this.primaryTint,
      success: success ?? this.success,
      successShadow: successShadow ?? this.successShadow,
      successTint: successTint ?? this.successTint,
      error: error ?? this.error,
      errorShadow: errorShadow ?? this.errorShadow,
      errorTint: errorTint ?? this.errorTint,
      warning: warning ?? this.warning,
      warningShadow: warningShadow ?? this.warningShadow,
      warningTint: warningTint ?? this.warningTint,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryShadow:
          Color.lerp(primaryShadow, other.primaryShadow, t) ?? primaryShadow,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t) ?? primaryTint,
      success: Color.lerp(success, other.success, t) ?? success,
      successShadow:
          Color.lerp(successShadow, other.successShadow, t) ?? successShadow,
      successTint: Color.lerp(successTint, other.successTint, t) ?? successTint,
      error: Color.lerp(error, other.error, t) ?? error,
      errorShadow: Color.lerp(errorShadow, other.errorShadow, t) ?? errorShadow,
      errorTint: Color.lerp(errorTint, other.errorTint, t) ?? errorTint,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningShadow:
          Color.lerp(warningShadow, other.warningShadow, t) ?? warningShadow,
      warningTint: Color.lerp(warningTint, other.warningTint, t) ?? warningTint,
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      border: Color.lerp(border, other.border, t) ?? border,
      borderStrong:
          Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
