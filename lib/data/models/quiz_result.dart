import 'package:hazirol_mobile/data/models/question.dart';

class AnsweredQuestion {
  const AnsweredQuestion({
    required this.question,
    required this.selectedOptionId,
    this.outcome,
  });

  final Question question;
  final String selectedOptionId;

  /// Authoritative server outcome when available (`CORRECT` | `WRONG` | `BLANK`).
  final String? outcome;

  bool get isBlank => outcome?.toUpperCase() == 'BLANK';

  bool get isCorrect {
    final normalized = outcome?.toUpperCase();
    if (normalized == 'CORRECT') return true;
    if (normalized == 'WRONG' || normalized == 'BLANK') return false;
    return selectedOptionId.isNotEmpty &&
        selectedOptionId == question.correctOptionId;
  }

  bool get isWrong => !isCorrect && !isBlank;
}

class TopicScore {
  const TopicScore(
      {required this.topicId,
      required this.title,
      required this.correct,
      required this.total,
      required this.percent});
  final String topicId, title;
  final int correct, total, percent;
}

class StudyRecommendation {
  const StudyRecommendation(
      {required this.topicId,
      required this.reason,
      required this.questionCount,
      required this.highPriority});
  final String topicId, reason;
  final int questionCount;
  final bool highPriority;
}

class QuizAttemptResult {
  const QuizAttemptResult({
    required this.quizId,
    required this.topicId,
    required this.subjectId,
    required this.quizTitle,
    required this.answers,
    required this.elapsed,
    this.attemptId,
    this.serverCorrectCount,
    this.serverWrongCount,
    this.serverBlankCount,
    this.serverScorePercent,
    this.topicScores = const [],
    this.recommendations = const [],
  });

  final String quizId;
  final String topicId;
  final String subjectId;
  final String quizTitle;
  final List<AnsweredQuestion> answers;
  final Duration elapsed;
  final String? attemptId;
  final int? serverCorrectCount;
  final int? serverWrongCount;
  final int? serverBlankCount;
  final int? serverScorePercent;
  final List<TopicScore> topicScores;
  final List<StudyRecommendation> recommendations;

  int get totalCount {
    if (serverCorrectCount != null &&
        serverWrongCount != null &&
        serverBlankCount != null) {
      return serverCorrectCount! + serverWrongCount! + serverBlankCount!;
    }
    return answers.length;
  }

  int get correctCount =>
      serverCorrectCount ?? answers.where((a) => a.isCorrect).length;

  int get wrongCount =>
      serverWrongCount ?? answers.where((a) => a.isWrong).length;

  int get blankCount =>
      serverBlankCount ?? answers.where((a) => a.isBlank).length;

  Set<String> get mistakeIds => {
        for (final answer in answers)
          if (answer.isWrong && answer.question.id.isNotEmpty)
            answer.question.id,
      };

  // A retry may shuffle or replace questions. Match by stable ID, not position.
  int correctedCount(Set<String> previousMistakes) => <String>{
        for (final answer in answers)
          if (answer.isCorrect && previousMistakes.contains(answer.question.id))
            answer.question.id,
      }.length;

  /// Missing item details could hide a break in a run. Only a fully correct
  /// result proves a run from the totals alone.
  int get longestCorrectRun {
    if (correctCount == totalCount) return totalCount;
    if (answers.length != totalCount) return 0;
    var current = 0;
    var longest = 0;
    for (final answer in answers) {
      current = answer.isCorrect ? current + 1 : 0;
      if (current > longest) longest = current;
    }
    return longest;
  }

  int get scorePercent =>
      serverScorePercent ??
      (totalCount == 0 ? 0 : ((correctCount / totalCount) * 100).round());

  int get earnedStars => starsForScore(scorePercent);

  static int starsForScore(int scorePercent) {
    if (scorePercent >= 90) return 3;
    if (scorePercent >= 70) return 2;
    if (scorePercent >= 50) return 1;
    return 0;
  }
}
