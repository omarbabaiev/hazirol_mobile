enum TopicStatus { locked, open, inProgress, completed }

/// Playable quiz inside a topic.
class QuizSummary {
  const QuizSummary({
    required this.id,
    required this.topicId,
    required this.title,
    required this.questionCount,
    this.estimatedMinutes = 3,
    this.bestScorePercent,
    this.earnedStars = 0,
    this.isAccessible = true,
    this.denyReason,
  });

  final String id;
  final String topicId;
  final String title;
  final int questionCount;
  final int estimatedMinutes;
  final int? bestScorePercent;
  final int earnedStars;
  final bool isAccessible;
  final String? denyReason;

  bool get isAttempted => bestScorePercent != null;
}

/// Topic node on a subject's learning path.
class Topic {
  const Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.subtitle,
    required this.ordinal,
    required this.quizzes,
    this.status = TopicStatus.open,
    this.bestScorePercent,
    this.earnedStars = 0,
  });

  final String id;
  final String subjectId;
  final String title;
  final String subtitle;
  final int ordinal;
  final List<QuizSummary> quizzes;
  final TopicStatus status;
  final int? bestScorePercent;
  final int earnedStars;

  static bool allPassed(List<QuizSummary> quizzes) =>
      quizzes.isNotEmpty && quizzes.every((q) => q.earnedStars > 0);

  static int averageStars(List<QuizSummary> quizzes) => quizzes.isEmpty
      ? 0
      : (quizzes.fold<int>(0, (sum, q) => sum + q.earnedStars) / quizzes.length)
          .round()
          .clamp(0, 3);

  int get passedCount => quizzes.where((q) => q.earnedStars > 0).length;
  QuizSummary? get nextQuiz =>
      quizzes.where((q) => q.isAccessible && q.earnedStars == 0).firstOrNull;
  String get progressLabel => '$passedCount/${quizzes.length} test keçildi';

  int get totalQuestions =>
      quizzes.fold<int>(0, (sum, quiz) => sum + quiz.questionCount);

  bool get isCompleted => status == TopicStatus.completed;
}
