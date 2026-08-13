import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

class XpLevel {
  static const xpPerLevel = 200;

  static int levelFor(int xp) => (xp.clamp(0, 999999) ~/ xpPerLevel) + 1;

  static int xpIntoLevel(int xp) => xp.clamp(0, 999999) % xpPerLevel;

  static int xpToNextLevel(int xp) => xpPerLevel - xpIntoLevel(xp);

  static double progress(int xp) => xpIntoLevel(xp) / xpPerLevel;

  static XpRankTier tierFor(int xp) {
    if (xp >= 2500) return XpRankTier.gold;
    if (xp >= 1500) return XpRankTier.silver2;
    if (xp >= 1000) return XpRankTier.silver;
    if (xp >= 500) return XpRankTier.bronze;
    return XpRankTier.starter;
  }
}

enum XpRankTier { starter, bronze, silver, silver2, gold }

extension XpRankTierStyle on XpRankTier {
  /// Badge fill — app palitrasına uyğun, düz rəng.
  Color get badgeColor {
    switch (this) {
      case XpRankTier.starter:
        return const Color(0xFF8B95A5);
      case XpRankTier.bronze:
        return const Color(0xFFF0AD4E);
      case XpRankTier.silver:
        return const Color(0xFF3BADE0);
      case XpRankTier.silver2:
        return const Color(0xFF008ACE);
      case XpRankTier.gold:
        return const Color(0xFFF0AD4E);
    }
  }

  Color get badgeTextColor {
    switch (this) {
      case XpRankTier.starter:
        return const Color(0xFF1A2430);
      case XpRankTier.bronze:
        return const Color(0xFF3A2A00);
      case XpRankTier.silver:
      case XpRankTier.silver2:
        return Colors.white;
      case XpRankTier.gold:
        return const Color(0xFF3A2A00);
    }
  }

  Color get accent {
    switch (this) {
      case XpRankTier.starter:
        return AppColors.darkTextSecondary;
      case XpRankTier.bronze:
        return AppColors.secondary;
      case XpRankTier.silver:
        return AppColors.primaryLight;
      case XpRankTier.silver2:
        return AppColors.primary;
      case XpRankTier.gold:
        return AppColors.secondaryDark;
    }
  }

  String get labelKey {
    switch (this) {
      case XpRankTier.starter:
        return 'home_rank_starter';
      case XpRankTier.bronze:
        return 'home_rank_bronze';
      case XpRankTier.silver:
        return 'home_rank_silver';
      case XpRankTier.silver2:
        return 'home_rank_silver_2';
      case XpRankTier.gold:
        return 'home_rank_gold';
    }
  }
}
