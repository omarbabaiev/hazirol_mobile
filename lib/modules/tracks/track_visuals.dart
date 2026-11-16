import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

/// Local visual identity for a catalog track (`code` / name heuristics).
class TrackVisual {
  final IconData icon;
  final Color accent;
  final Color deep;
  final String subtitleKey;

  const TrackVisual({
    required this.icon,
    required this.accent,
    required this.deep,
    required this.subtitleKey,
  });

  String get subtitle => subtitleKey.tr;

  /// Solid fill for track tiles — no gradient.
  Color solidFill(bool isDark) => isDark
      ? Color.lerp(deep, AppColors.darkSurface, 0.12)!
      : deep;

  Color iconTint(bool isDark) => Colors.white;

  Color titleColor(bool isDark) => Colors.white;
}

abstract class TrackVisuals {
  /// Brand blue — primary.
  static const magistr = TrackVisual(
    icon: AppIcons.teacher,
    accent: AppColors.primaryLight,
    deep: AppColors.primary,
    subtitleKey: 'track_blurb_magistr',
  );

  /// Deeper brand blue.
  static const bakalavr = TrackVisual(
    icon: AppIcons.crown,
    accent: AppColors.primaryLight,
    deep: AppColors.primaryDark,
    subtitleKey: 'track_blurb_bakalavr',
  );

  /// Brand secondary (gold).
  static const surucu = TrackVisual(
    icon: AppIcons.flag,
    accent: AppColors.secondary,
    deep: AppColors.secondaryDark,
    subtitleKey: 'track_blurb_driving',
  );

  static const fallback = TrackVisual(
    icon: AppIcons.crown,
    accent: AppColors.primaryLight,
    deep: AppColors.primaryDark,
    subtitleKey: 'track_blurb_default',
  );

  static TrackVisual resolve({required String code, String? name}) {
    final hay = '${code}_${name ?? ''}'.toLowerCase();

    if (_matches(hay, const [
      'magistr',
      'magistratura',
      'master',
      'mba',
    ])) {
      return magistr;
    }
    if (_matches(hay, const [
      'bakalavr',
      'bachelor',
      'undergraduate',
    ])) {
      return bakalavr;
    }
    if (_matches(hay, const [
      'surucu',
      'suruculuk',
      'driving',
      'driver',
      'nəqliyyat',
      'neqliyyat',
    ])) {
      return surucu;
    }
    return fallback;
  }

  static bool _matches(String hay, List<String> keys) {
    for (final key in keys) {
      if (hay.contains(key)) return true;
    }
    return false;
  }

  static Color iconColor(Color accent, bool isDark) {
    if (accent == AppColors.sage || accent == AppColors.sky) {
      return isDark ? AppColors.primaryLight : AppColors.primaryDark;
    }
    if (accent == AppColors.sand || accent == AppColors.peach) {
      return isDark ? AppColors.secondary : AppColors.secondaryDark;
    }
    if (accent == AppColors.lavender) {
      return isDark ? AppColors.lavender : AppColors.primaryDark;
    }
    return isDark ? AppColors.primaryLight : AppColors.primary;
  }
}
