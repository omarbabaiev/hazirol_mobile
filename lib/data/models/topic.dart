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

  int get totalQuestions =>
      quizzes.fold<int>(0, (sum, quiz) => sum + quiz.questionCount);

  bool get isCompleted => status == TopicStatus.completed;
}
