import 'package:hazirol_mobile/data/models/json_read.dart';

/// `SubjectProgressView`.
class SubjectProgressApi {
  final String subjectId;
  final String code;
  final String name;
  final int totalTopics;
  final int completedTopics;
  final int answeredCount;
  final double accuracyPct;

  /// List-card play-ring % (0–100). Null until backend ships the field.
  final int? progressPct;

  const SubjectProgressApi({
    required this.subjectId,
    required this.code,
    required this.name,
    required this.totalTopics,
    required this.completedTopics,
    required this.answeredCount,
    required this.accuracyPct,
    this.progressPct,
  });

  factory SubjectProgressApi.fromJson(Map<String, dynamic> json) =>
      SubjectProgressApi(
        subjectId: jStr(json['subjectId']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        totalTopics: jInt(json['totalTopics']),
        completedTopics: jInt(json['completedTopics']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
        progressPct: jIntOrNull(json['progressPct']),
      );
}

/// `ProgressOverviewView`.
class ProgressOverview {
  final int totalTopics;
  final int completedTopics;
  final int answeredCount;
  final double accuracyPct;
  final List<SubjectProgressApi> subjects;

  const ProgressOverview({
    this.totalTopics = 0,
    this.completedTopics = 0,
    this.answeredCount = 0,
    this.accuracyPct = 0,
    this.subjects = const [],
  });

  factory ProgressOverview.fromJson(Map<String, dynamic> json) =>
      ProgressOverview(
        totalTopics: jInt(json['totalTopics']),
        completedTopics: jInt(json['completedTopics']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
        subjects: jList(json['subjects'], SubjectProgressApi.fromJson),
      );

  SubjectProgressApi? subject(String subjectId) {
    for (final s in subjects) {
      if (s.subjectId == subjectId) return s;
    }
    return null;
  }
}

/// `TopicProgressView`.
class TopicProgressApi {
  final String topicId;
  final String subjectId;
  final String name;
  final int ordinal;
  final double? bestQuizScorePct;
  final double? lastQuizScorePct;
  final int quizAttempts;
  final int answeredCount;
  final double accuracyPct;
  final bool completed;

  /// NOT_STARTED | WEAK | MEDIUM | STRONG
  final String strength;

  const TopicProgressApi({
    required this.topicId,
    required this.subjectId,
    required this.name,
    required this.ordinal,
    this.bestQuizScorePct,
    this.lastQuizScorePct,
    required this.quizAttempts,
    required this.answeredCount,
    required this.accuracyPct,
    required this.completed,
    required this.strength,
  });

  factory TopicProgressApi.fromJson(Map<String, dynamic> json) =>
      TopicProgressApi(
        topicId: jStr(json['topicId']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
        bestQuizScorePct: jDoubleOrNull(json['bestQuizScorePct']),
        lastQuizScorePct: jDoubleOrNull(json['lastQuizScorePct']),
        quizAttempts: jInt(json['quizAttempts']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
        completed: jBool(json['completed']),
        strength: jStr(json['strength']) ?? 'NOT_STARTED',
      );

  bool get isStarted => strength != 'NOT_STARTED' || quizAttempts > 0;
  bool get isWeak => strength == 'WEAK';
}

class DayStat {
  final DateTime day;
  final int answeredCount;
  final int correctCount;
  final int timeSpentMs;

  const DayStat({
    required this.day,
    required this.answeredCount,
    required this.correctCount,
    required this.timeSpentMs,
  });

  factory DayStat.fromJson(Map<String, dynamic> json) => DayStat(
        day: jDate(json['day']) ?? DateTime.now(),
        answeredCount: jInt(json['answeredCount']),
        correctCount: jInt(json['correctCount']),
        timeSpentMs: jInt(json['timeSpentMs']),
      );
}

/// `StatisticsView`.
class ProgressStatistics {
  final DateTime? from;
  final DateTime? to;
  final int? cappedDays;
  final int answeredCount;
  final int correctCount;
  final double accuracyPct;
  final int timeSpentMs;
  final Map<String, int> attemptsByFormat;
  final List<DayStat> days;

  const ProgressStatistics({
    this.from,
    this.to,
    this.cappedDays,
    this.answeredCount = 0,
    this.correctCount = 0,
    this.accuracyPct = 0,
    this.timeSpentMs = 0,
    this.attemptsByFormat = const {},
    this.days = const [],
  });

  factory ProgressStatistics.fromJson(Map<String, dynamic> json) {
    final byFormat = <String, int>{};
    final raw = jMap(json['attemptsByFormat']);
    raw?.forEach((k, v) => byFormat[k] = jInt(v));
    return ProgressStatistics(
      from: jDate(json['from']),
      to: jDate(json['to']),
      cappedDays: jIntOrNull(json['cappedDays']),
      answeredCount: jInt(json['answeredCount']),
      correctCount: jInt(json['correctCount']),
      accuracyPct: jDouble(json['accuracyPct']),
      timeSpentMs: jInt(json['timeSpentMs']),
      attemptsByFormat: byFormat,
      days: jList(json['days'], DayStat.fromJson),
    );
  }

  int get totalAttempts => attemptsByFormat.values.fold(0, (a, b) => a + b);
}

class SubjectAnalytics {
  final String subjectId;
  final String name;
  final double accuracyPct;
  final double avgSecondsPerQuestion;
  final List<TopicProgressApi> topics;

  const SubjectAnalytics({
    required this.subjectId,
    required this.name,
    required this.accuracyPct,
    required this.avgSecondsPerQuestion,
    required this.topics,
  });

  factory SubjectAnalytics.fromJson(Map<String, dynamic> json) =>
      SubjectAnalytics(
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        accuracyPct: jDouble(json['accuracyPct']),
        avgSecondsPerQuestion: jDouble(json['avgSecondsPerQuestion']),
        topics: jList(json['topics'], TopicProgressApi.fromJson),
      );
}

/// `AnalyticsView` (paid plans only — 403 otherwise).
class ProgressAnalytics {
  final List<SubjectAnalytics> subjects;
  final double? averageScorePct;
  final double? percentile;
  final int? comparedUsers;

  const ProgressAnalytics({
    this.subjects = const [],
    this.averageScorePct,
    this.percentile,
    this.comparedUsers,
  });

  factory ProgressAnalytics.fromJson(Map<String, dynamic> json) {
    final ranking = jMap(json['ranking']);
    return ProgressAnalytics(
      subjects: jList(json['subjects'], SubjectAnalytics.fromJson),
      averageScorePct: jDoubleOrNull(ranking?['averageScorePct']),
      percentile: jDoubleOrNull(ranking?['percentile']),
      comparedUsers: jIntOrNull(ranking?['comparedUsers']),
    );
  }
}

class SubjectPrediction {
  final String subjectId;
  final int questionsInExam;
  final int answeredInWindow;
  final double accuracyPct;
  final double expectedCorrect;

  const SubjectPrediction({
    required this.subjectId,
    required this.questionsInExam,
    required this.answeredInWindow,
    required this.accuracyPct,
    required this.expectedCorrect,
  });

  factory SubjectPrediction.fromJson(Map<String, dynamic> json) =>
      SubjectPrediction(
        subjectId: jStr(json['subjectId']) ?? '',
        questionsInExam: jInt(json['questionsInExam']),
        answeredInWindow: jInt(json['answeredInWindow']),
        accuracyPct: jDouble(json['accuracyPct']),
        expectedCorrect: jDouble(json['expectedCorrect']),
      );
}

class TopicRecommendation {
  final String topicId;
  final String subjectId;
  final String name;
  final double currentPct;
  final int recommendedTests;

  const TopicRecommendation({
    required this.topicId,
    required this.subjectId,
    required this.name,
    required this.currentPct,
    required this.recommendedTests,
  });

  factory TopicRecommendation.fromJson(Map<String, dynamic> json) =>
      TopicRecommendation(
        topicId: jStr(json['topicId']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        currentPct: jDouble(json['currentPct']),
        recommendedTests: jInt(json['recommendedTests']),
      );
}

/// `ScorePredictionView`.
class ScorePrediction {
  final double predictedPct;
  final double predictedCorrect;
  final int totalQuestions;

  /// INSUFFICIENT_DATA | LOW | MEDIUM | HIGH
  final String confidence;
  final int? targetScorePct;
  final double? gapPct;
  final List<SubjectPrediction> subjects;
  final List<TopicRecommendation> recommendations;
  final int remainingTests;
  final int remainingQuestions;

  const ScorePrediction({
    this.predictedPct = 0,
    this.predictedCorrect = 0,
    this.totalQuestions = 0,
    this.confidence = 'INSUFFICIENT_DATA',
    this.targetScorePct,
    this.gapPct,
    this.subjects = const [],
    this.recommendations = const [],
    this.remainingTests = 0,
    this.remainingQuestions = 0,
  });

  factory ScorePrediction.fromJson(Map<String, dynamic> json) =>
      ScorePrediction(
        predictedPct: jDouble(json['predictedPct']),
        predictedCorrect: jDouble(json['predictedCorrect']),
        totalQuestions: jInt(json['totalQuestions']),
        confidence: jStr(json['confidence']) ?? 'INSUFFICIENT_DATA',
        targetScorePct: jIntOrNull(json['targetScorePct']),
        gapPct: jDoubleOrNull(json['gapPct']),
        subjects: jList(json['subjects'], SubjectPrediction.fromJson),
        recommendations:
            jList(json['recommendations'], TopicRecommendation.fromJson),
        remainingTests: jInt(json['remainingTests']),
        remainingQuestions: jInt(json['remainingQuestions']),
      );

  bool get hasEnoughData => confidence != 'INSUFFICIENT_DATA';
}

/// `PlanItemView`.
class PlanItem {
  /// REVIEW_DUE | WEAK_TOPIC_QUIZ | NEXT_TOPIC_QUIZ | SUBJECT_MOCK |
  /// GENERAL_MOCK | MISTAKE_REPLAY
  final String type;
  final String? quizId;
  final String? subjectId;
  final String? topicId;
  final String title;
  final int count;
  final bool done;

  const PlanItem({
    required this.type,
    this.quizId,
    this.subjectId,
    this.topicId,
    required this.title,
    required this.count,
    required this.done,
  });

  factory PlanItem.fromJson(Map<String, dynamic> json) => PlanItem(
        type: jStr(json['type']) ?? '',
        quizId: jStr(json['quizId']),
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        title: jStr(json['title']) ?? '',
        count: jInt(json['count']),
        done: jBool(json['done']),
      );
}

/// `DailyPlanView`.
class DailyPlan {
  final DateTime? day;
  final List<PlanItem> items;

  const DailyPlan({this.day, this.items = const []});

  factory DailyPlan.fromJson(Map<String, dynamic> json) => DailyPlan(
        day: jDate(json['day']),
        items: jList(json['items'], PlanItem.fromJson),
      );
}

/// One day of `ExamPrepView`.
class PrepDay {
  final DateTime? day;
  final List<PlanItem> items;

  const PrepDay({this.day, this.items = const []});

  factory PrepDay.fromJson(Map<String, dynamic> json) => PrepDay(
        day: jDate(json['day']),
        items: jList(json['items'], PlanItem.fromJson),
      );
}

/// `ExamPrepView` — last 14 days before the exam. Full plan only.
class ExamPrep {
  final DateTime? examDate;
  final int daysLeft;
  final bool active;
  final DateTime? startsOn;
  final List<PrepDay> days;

  const ExamPrep({
    this.examDate,
    this.daysLeft = 0,
    this.active = false,
    this.startsOn,
    this.days = const [],
  });

  factory ExamPrep.fromJson(Map<String, dynamic> json) => ExamPrep(
        examDate: jDate(json['examDate']),
        daysLeft: jInt(json['daysLeft']),
        active: jBool(json['active']),
        startsOn: jDate(json['startsOn']),
        days: jList(json['days'], PrepDay.fromJson),
      );
}

/// `ExamGoalView`.
class ExamGoal {
  final int? targetScorePct;
  final DateTime? examDate;
  final int? daysUntilExam;

  const ExamGoal({this.targetScorePct, this.examDate, this.daysUntilExam});

  factory ExamGoal.fromJson(Map<String, dynamic> json) => ExamGoal(
        targetScorePct: jIntOrNull(json['targetScorePct']),
        examDate: jDate(json['examDate']),
        daysUntilExam: jIntOrNull(json['daysUntilExam']),
      );
}
