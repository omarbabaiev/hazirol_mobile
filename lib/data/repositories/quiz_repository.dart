import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';

/// Loaded quiz attempt ready for answering.
class QuizSession {
  const QuizSession({
    required this.quizId,
    required this.questions,
    this.attemptId,
    this.isServerGraded = false,
    this.expiresAt,
    this.initialQuestionIndex = 0,
    this.initialAnswers = const {},
    this.lockedQuestionIds = const {},
  });

  final String quizId;
  final List<Question> questions;
  final String? attemptId;
  final bool isServerGraded;
  final DateTime? expiresAt;
  final int initialQuestionIndex;
  final Map<String, String> initialAnswers;
  final Set<String> lockedQuestionIds;
  bool get allAnswersLocked =>
      questions.isNotEmpty &&
      questions.every((q) => lockedQuestionIds.contains(q.id));
}

/// Contract for loading questions and managing server exam attempts.
abstract class QuizRepository {
  Future<List<Question>> getQuestions(String quizId);

  Future<QuizSession> startSession(String quizId);

  Future<void> submitAnswer({
    required String attemptId,
    required String questionId,
    required String? optionId,
  });

  Future<void> savePosition({
    required String attemptId,
    required int position,
  });

  Future<QuizAttemptResult> finishSession({
    required String attemptId,
    required String quizId,
    required String topicId,
    required String subjectId,
    required String quizTitle,
    required List<Question> questions,
    required Duration fallbackElapsed,
  });
}
