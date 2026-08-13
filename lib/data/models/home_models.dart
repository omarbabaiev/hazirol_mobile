import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

class ActiveCourseModel {
  final String title;
  final String level;
  final Color accentColor;

  const ActiveCourseModel({
    required this.title,
    required this.level,
    required this.accentColor,
  });
}

class DashboardStatsModel {
  final int overallPreparationPercent;
  final int averageScore;
  final int completedTopics;
  final int openTopics;
  final int questionsUntilNextStage;
  final bool isActiveToday;

  const DashboardStatsModel({
    this.overallPreparationPercent = 0,
    this.averageScore = 0,
    this.completedTopics = 0,
    this.openTopics = 6,
    this.questionsUntilNextStage = 3,
    this.isActiveToday = false,
  });
}

class StreakDayModel {
  final String label;
  final bool completed;
  final bool isToday;

  const StreakDayModel({
    required this.label,
    required this.completed,
    this.isToday = false,
  });
}

class ContinueTopicModel {
  final String id;
  final String title;
  final String categoryLabel;
  final int progressPercent;
  final int answeredCount;
  final int totalQuestions;
  final int nextQuestionNumber;
  final int topicIndex;
  final int categoryTopicCount;
  final Color accentColor;
  final IconData icon;

  const ContinueTopicModel({
    required this.id,
    required this.title,
    required this.categoryLabel,
    required this.progressPercent,
    required this.answeredCount,
    required this.totalQuestions,
    required this.nextQuestionNumber,
    required this.topicIndex,
    required this.categoryTopicCount,
    required this.accentColor,
    required this.icon,
  });
}

class SubjectTopicProgress {
  final String id;
  final String title;
  final int percent;
  final bool isWeak;

  const SubjectTopicProgress({
    required this.id,
    required this.title,
    required this.percent,
    this.isWeak = false,
  });
}

class SubjectProgressModel {
  final String id;
  final String title;
  final int percent;
  final Color accentColor;
  final IconData icon;
  final String? subtitleKey;
  final bool comingSoon;
  final String? lockReason;
  final List<SubjectTopicProgress> topics;

  const SubjectProgressModel({
    required this.id,
    required this.title,
    required this.percent,
    required this.accentColor,
    required this.icon,
    this.subtitleKey,
    this.comingSoon = false,
    this.lockReason,
    this.topics = const [],
  });
}

class WeakTopicModel {
  final String id;
  final String title;
  final String categoryLabel;
  final int percent;
  final Color accentColor;
  final bool critical;

  const WeakTopicModel({
    required this.id,
    required this.title,
    required this.categoryLabel,
    required this.percent,
    required this.accentColor,
    this.critical = false,
  });
}

class QuickActionModel {
  final String labelKey;
  final IconData icon;
  final Color color;
  final Color iconColor;

  const QuickActionModel({
    required this.labelKey,
    required this.icon,
    required this.color,
    required this.iconColor,
  });
}

class DailyGoalModel {
  final String id;
  final String titleKey;
  final Map<String, String> titleParams;
  final int xpReward;
  final bool completed;
  final double progress;

  const DailyGoalModel({
    required this.id,
    required this.titleKey,
    this.titleParams = const {},
    required this.xpReward,
    this.completed = false,
    this.progress = 0,
  });
}

class NewContentItemModel {
  final String labelKey;
  final int count;

  const NewContentItemModel({
    required this.labelKey,
    required this.count,
  });
}

class ActivityItemModel {
  final String labelKey;
  final String value;

  const ActivityItemModel({
    required this.labelKey,
    required this.value,
  });
}

class TopicRecommendationModel {
  final String topicId;
  final String topicTitle;
  final String reasonKey;

  const TopicRecommendationModel({
    required this.topicId,
    required this.topicTitle,
    required this.reasonKey,
  });
}

class HomeAlertModel {
  final String id;
  final String messageKey;
  final Map<String, String> messageParams;
  final IconData icon;
  final Color accent;

  const HomeAlertModel({
    required this.id,
    required this.messageKey,
    this.messageParams = const {},
    required this.icon,
    required this.accent,
  });
}

enum ReadinessLevel { risky, medium, ready }

class ReadinessSummaryModel {
  final int percent;
  final ReadinessLevel level;
  final int riskTopicCount;
  final WeakTopicModel? focusTopic;
  final List<int> recentMockScores;

  const ReadinessSummaryModel({
    required this.percent,
    required this.level,
    required this.riskTopicCount,
    this.focusTopic,
    this.recentMockScores = const [],
  });

  String get levelKey => switch (level) {
        ReadinessLevel.ready => 'home_readiness_ready',
        ReadinessLevel.medium => 'home_readiness_medium',
        ReadinessLevel.risky => 'home_readiness_risky',
      };

  Color get accentColor => switch (level) {
        ReadinessLevel.ready => AppColors.primary,
        ReadinessLevel.medium => AppColors.secondary,
        ReadinessLevel.risky => AppColors.error,
      };
}
