import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/data/models/entitlement_models.dart';

enum SubjectsQuizStatus { notStarted, inProgress, completed }

enum SubjectsTopicLock {
  none,
  premium,
}

class SubjectsNextTopic {
  const SubjectsNextTopic({
    required this.id,
    required this.title,
  });

  final String id;
  final String title;
}

/// Playable quiz inside a mövzu.
class SubjectsQuizItem {
  final String id;
  final String title;
  final int index;
  final int questionCount;
  final int percent;
  final int bestStars;
  final bool isLocked;
  final bool comingSoon;
  final PaywallDecision? paywall;
  final SubjectsQuizStatus status;
  final int? lastCorrect;
  final int? lastWrong;
  final int? lastDurationSeconds;
  final DateTime? lastSolvedAt;

  const SubjectsQuizItem({
    required this.id,
    required this.title,
    required this.index,
    required this.questionCount,
    required this.percent,
    this.bestStars = 0,
    this.isLocked = false,
    this.comingSoon = false,
    this.paywall,
    this.status = SubjectsQuizStatus.notStarted,
    this.lastCorrect,
    this.lastWrong,
    this.lastDurationSeconds,
    this.lastSolvedAt,
  });

  bool get hasLastAttempt => lastSolvedAt != null;

  int get answeredCount {
    if (hasLastAttempt) {
      return ((lastCorrect ?? 0) + (lastWrong ?? 0)).clamp(0, questionCount);
    }
    if (questionCount <= 0) return 0;
    return (questionCount * percent / 100).round().clamp(0, questionCount);
  }
}

/// Mövzu that contains quizzes.
class SubjectsTopicItem {
  final String id;
  final String title;
  final int index;
  final int percent;
  final int quizCount;
  final int totalQuestions;
  final int answeredQuestions;
  final IconData icon;
  final Color accent;
  final bool comingSoon;
  final bool isLocked;
  final SubjectsTopicLock lockKind;
  final PaywallDecision? paywall;
  final int bestStars;
  final bool completed;
  final List<SubjectsQuizItem> quizzes;

  const SubjectsTopicItem({
    required this.id,
    required this.title,
    required this.index,
    required this.percent,
    required this.quizCount,
    required this.totalQuestions,
    this.answeredQuestions = 0,
    required this.icon,
    required this.accent,
    this.comingSoon = false,
    this.isLocked = false,
    this.lockKind = SubjectsTopicLock.none,
    this.paywall,
    this.bestStars = 0,
    this.completed = false,
    this.quizzes = const [],
  });

  int get completedQuizCount =>
      quizzes.where((q) => q.status == SubjectsQuizStatus.completed).length;

  bool get hasStar => bestStars > 0;

  String get displayProgress => 'subjects_quiz_count'.trParams({
        'done': '$completedQuizCount',
        'total': '$quizCount',
      });
}

class SubjectsSubjectItem {
  final String id;
  final String code;
  final String title;
  final int percent;
  final Color accentColor;
  final IconData icon;
  final bool comingSoon;
  final String? lockReason;
  final List<SubjectsTopicItem> topics;
  final int completedQuizCount;
  final int totalQuizCount;
  final SubjectsNextTopic? nextTopic;

  /// 0–5 nailiyyət ulduzu — mövzu ən yaxşı nəticələrinin ortalaması.
  final int stars;

  /// `GET /progress/overview` → subject `completedTopics` / `totalTopics`.
  final int completedTopicCount;
  final int totalTopicCount;

  const SubjectsSubjectItem({
    required this.id,
    this.code = '',
    required this.title,
    required this.percent,
    required this.accentColor,
    required this.icon,
    this.comingSoon = false,
    this.lockReason,
    this.topics = const [],
    this.completedQuizCount = 0,
    this.totalQuizCount = 0,
    this.nextTopic,
    this.stars = 0,
    this.completedTopicCount = 0,
    this.totalTopicCount = 0,
  });

  List<double> get topicProgressPoints =>
      topics.map((t) => t.percent / 100.0).toList();
}

abstract class SubjectsVisuals {
  static const topicIcons = <IconData>[
    AppIcons.category,
    AppIcons.book,
    AppIcons.grid,
    AppIcons.hierarchy,
    AppIcons.category,
    AppIcons.lamp,
    AppIcons.logic,
    AppIcons.hierarchy,
    AppIcons.hierarchy,
    AppIcons.magic,
  ];

  static const completionThreshold = 70;
  static const maxStars = 5;

  /// Temporary list-card ring % until `SubjectProgressView.progressPct` ships.
  /// Stable per subject id so the UI does not flicker between rebuilds.
  static int mockListProgressPct(String subjectId) {
    if (subjectId.isEmpty) return 28;
    final hash = subjectId.codeUnits.fold<int>(0, (s, c) => s + c);
    return 18 + (hash % 55); // 18–72
  }

  /// Mövzu ulduzlarının ortalaması → fənn nailiyyəti (0–5).
  static int subjectStarsFromTopicStars(Iterable<int> topicStars) {
    final list = topicStars.toList();
    if (list.isEmpty) return 0;
    final sum = list.fold<int>(0, (s, v) => s + v.clamp(0, maxStars));
    return (sum / list.length).round().clamp(0, maxStars);
  }

  static SubjectsQuizStatus statusForPercent(int percent) {
    if (percent <= 0) return SubjectsQuizStatus.notStarted;
    if (percent >= completionThreshold) return SubjectsQuizStatus.completed;
    return SubjectsQuizStatus.inProgress;
  }

  static Color barColor(Color accent) {
    if (accent == AppColors.secondary || accent == AppColors.sand) {
      return AppColors.secondaryDark;
    }
    if (accent == AppColors.skyDark || accent == AppColors.sky) {
      return AppColors.primary;
    }
    if (accent == AppColors.primary || accent == AppColors.primaryLight) {
      return AppColors.primaryDark;
    }
    return AppColors.primaryDark;
  }
}
