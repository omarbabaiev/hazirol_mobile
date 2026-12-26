import 'exam_bank.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/quiz_repository.dart';

class MockQuizRepository implements QuizRepository {
  @override
  Future<List<Question>> getQuestions(String quizId) async {
    final extra = ExamBank.drills[quizId];
    if (extra != null) return extra.questions;
    for (final topic in MockSeedData.topics) {
      for (final quiz in topic.quizzes) {
        if (quiz.id == quizId) {
          return quiz.questions;
        }
      }
    }
    return const [];
  }

  @override
  Future<QuizSession> startSession(String quizId) async {
    final questions = await getQuestions(quizId);
    return QuizSession(
      quizId: quizId,
      questions: questions,
      isServerGraded: false,
    );
  }

  @override
  Future<void> submitAnswer({
    required String attemptId,
    required String questionId,
    required String? optionId,
  }) async {}

  @override
  Future<void> savePosition({
    required String attemptId,
    required int position,
  }) async {}

  @override
  Future<QuizAttemptResult> finishSession({
    required String attemptId,
    required String quizId,
    required String topicId,
    required String subjectId,
    required String quizTitle,
    required List<Question> questions,
    required Duration fallbackElapsed,
  }) {
    throw UnsupportedError('MockQuizRepository uses local grading');
  }
}
