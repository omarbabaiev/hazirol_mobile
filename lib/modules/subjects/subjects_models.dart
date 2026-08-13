import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';

enum SubjectsQuizStatus { notStarted, inProgress, completed }

enum SubjectsTopicLock {
  none,
  starGate,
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
    this.status = SubjectsQuizStatus.notStarted,
    this.lastCorrect,
    this.lastWrong,
    this.lastDurationSeconds,
    this.lastSolvedAt,
  });

  bool get hasLastAttempt => lastSolvedAt != null;

  int get answeredCount {
    if (hasLastAttempt) {
      return ((lastCorrect ?? 0) + (lastWrong ?? 0))
          .clamp(0, questionCount);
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
  final int bestStars;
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
    this.bestStars = 0,
    this.quizzes = const [],
  });

  int get completedQuizCount =>
      quizzes.where((q) => q.status == SubjectsQuizStatus.completed).length;

  bool get hasStar => bestStars > 0;
}

class SubjectsSubjectItem {
  final String id;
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
  /// 0–5 nailiyyət ulduzu — mövzuların ümumi ulduzuna əsasən.
  final int stars;

  const SubjectsSubjectItem({
    required this.id,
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
  });

  int get completedTopicCount =>
      topics.where((t) => t.hasStar).length;

  List<double> get topicProgressPoints =>
      topics.map((t) => t.percent / 100.0).toList();

  factory SubjectsSubjectItem.fromProgress(SubjectProgressModel model) {
    return SubjectsSubjectItem(
      id: model.id,
      title: model.title,
      percent: model.percent,
      accentColor: model.accentColor,
      icon: model.icon,
      comingSoon: model.comingSoon,
      lockReason: model.lockReason,
      topics: [
        for (var i = 0; i < model.topics.length; i++)
          SubjectsTopicItem(
            id: model.topics[i].id,
            title: model.topics[i].title,
            index: i + 1,
            percent: model.topics[i].percent,
            quizCount: 1,
            totalQuestions: 30,
            icon: AppIcons.books,
            accent: model.accentColor,
          ),
      ],
    );
  }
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

  /// Mövzu ulduzlarının ortalaması → fənn nailiyyəti (0–5).
  static int subjectStarsFromTopics(List<SubjectsTopicItem> topics) {
    if (topics.isEmpty) return 0;
    final sum = topics.fold<int>(0, (s, t) => s + t.bestStars.clamp(0, maxStars));
    final maxPossible = topics.length * maxStars;
    if (maxPossible == 0) return 0;
    return ((sum * maxStars) / maxPossible).round().clamp(0, maxStars);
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
