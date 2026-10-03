import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

class ProfileStatsModel {
  final int overallPreparationPercent;
  final int averageScore;
  final int completedTopics;
  final int openTopics;
  final int questionsThisWeek;

  const ProfileStatsModel({
    this.overallPreparationPercent = 0,
    this.averageScore = 0,
    this.completedTopics = 0,
    this.openTopics = 0,
    this.questionsThisWeek = 0,
  });
}

class AchievementModel {
  final String id;
  final String titleKey;
  final String subtitleKey;
  final String descriptionKey;
  final bool unlocked;
  final IconData icon;
  final Color accent;
  final int progressCurrent;
  final int progressTarget;

  const AchievementModel({
    required this.id,
    required this.titleKey,
    required this.subtitleKey,
    required this.icon,
    required this.accent,
    this.descriptionKey = '',
    this.unlocked = false,
    this.progressCurrent = 0,
    this.progressTarget = 1,
  });

  AchievementModel copyWith({
    bool? unlocked,
    String? subtitleKey,
    int? progressCurrent,
    int? progressTarget,
  }) {
    return AchievementModel(
      id: id,
      titleKey: titleKey,
      subtitleKey: subtitleKey ?? this.subtitleKey,
      descriptionKey: descriptionKey,
      icon: icon,
      accent: accent,
      unlocked: unlocked ?? this.unlocked,
      progressCurrent: progressCurrent ?? this.progressCurrent,
      progressTarget: progressTarget ?? this.progressTarget,
    );
  }
}

class ActiveCourseBadgeModel {
  final String title;
  final String level;
  final Color accentColor;

  const ActiveCourseBadgeModel({
    required this.title,
    required this.level,
    required this.accentColor,
  });
}

/// Statik nailiyyət kataloqu — unlock qaydaları UserProgressService-də.
abstract class AchievementCatalog {
  static const firstTest = AchievementModel(
    id: 'first_test',
    titleKey: 'achievement_first_test_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_first_test_desc',
    icon: AppIcons.document,
    accent: AppColors.sageDark,
  );

  static const streak7 = AchievementModel(
    id: 'streak_7',
    titleKey: 'achievement_streak_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_streak_desc',
    icon: AppIcons.streak,
    accent: AppColors.secondary,
  );

  static const mocker = AchievementModel(
    id: 'mocker',
    titleKey: 'achievement_mocker_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_mocker_desc',
    icon: AppIcons.flag,
    accent: AppColors.skyDark,
  );

  static const xp1000 = AchievementModel(
    id: 'xp_1000',
    titleKey: 'achievement_xp_1000_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_xp_1000_desc',
    icon: AppIcons.starFilled,
    accent: Color(0xFFF5B942),
  );

  static const tests50 = AchievementModel(
    id: 'tests_50',
    titleKey: 'achievement_tests_50_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_tests_50_desc',
    icon: AppIcons.books,
    accent: AppColors.primary,
  );

  static const victory = AchievementModel(
    id: 'victory',
    titleKey: 'achievement_victory_title',
    subtitleKey: 'achievement_status_done',
    descriptionKey: 'achievement_victory_desc',
    icon: AppIcons.cup,
    accent: AppColors.sageDark,
  );

  static const all = [
    firstTest,
    streak7,
    mocker,
    xp1000,
    tests50,
    victory,
  ];

  static AchievementModel? byId(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }
}
