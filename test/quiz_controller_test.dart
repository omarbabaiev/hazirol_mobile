import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';

void main() {
  test(
      'Retry counts corrected question IDs once, excluding blanks and replacements',
      () async {
    final questions = await MockQuizRepository().getQuestions('inf_t1_q1');
    AnsweredQuestion answer(int index, String outcome) => AnsweredQuestion(
        question: questions[index], selectedOptionId: '', outcome: outcome);
    QuizAttemptResult result(List<AnsweredQuestion> answers) =>
        QuizAttemptResult(
            quizId: 'test',
            topicId: 'topic',
            subjectId: 'subject',
            quizTitle: 'Test',
            answers: answers,
            elapsed: Duration.zero);
    final first =
        result([answer(0, 'WRONG'), answer(1, 'BLANK'), answer(2, 'WRONG')]);
    final retry = result([
      answer(2, 'CORRECT'),
      answer(1, 'CORRECT'),
      answer(3, 'CORRECT'),
      answer(2, 'CORRECT')
    ]);
    expect(first.mistakeIds, {questions[0].id, questions[2].id});
    expect(retry.correctedCount(first.mistakeIds), 1);
    expect(retry.correctedCount({}), 0);
  });

  test('Combo uses graded results and breaks on a blank or wrong answer',
      () async {
    final q = (await MockQuizRepository().getQuestions('inf_t1_q1')).first;
    final correct =
        AnsweredQuestion(question: q, selectedOptionId: '', outcome: 'CORRECT');
    final wrong = AnsweredQuestion(
        question: q, selectedOptionId: q.correctOptionId, outcome: 'WRONG');
    final blank =
        AnsweredQuestion(question: q, selectedOptionId: '', outcome: 'BLANK');
    QuizAttemptResult graded(List<AnsweredQuestion> items,
            {int wrongCount = 1}) =>
        QuizAttemptResult(
          quizId: 'test',
          topicId: 'topic',
          subjectId: 'subject',
          quizTitle: 'Test',
          answers: items,
          elapsed: Duration.zero,
          serverCorrectCount: 10,
          serverWrongCount: wrongCount,
          serverBlankCount: wrongCount,
        );
    expect(
        graded([
          correct,
          correct,
          blank,
          ...List.filled(5, correct),
          wrong,
          correct,
          correct,
          correct
        ]).longestCorrectRun,
        5);
    expect(graded(List.filled(10, correct)).longestCorrectRun, 0);
    expect(graded([], wrongCount: 0).longestCorrectRun, 10);
  });

  group('QuizAttemptResult star thresholds', () {
    test('maps percentages to 0-3 stars accurately', () {
      expect(QuizAttemptResult.starsForScore(0), 0);
      expect(QuizAttemptResult.starsForScore(49), 0);
      expect(QuizAttemptResult.starsForScore(50), 1);
      expect(QuizAttemptResult.starsForScore(69), 1);
      expect(QuizAttemptResult.starsForScore(70), 2);
      expect(QuizAttemptResult.starsForScore(89), 2);
      expect(QuizAttemptResult.starsForScore(90), 3);
      expect(QuizAttemptResult.starsForScore(100), 3);
    });
  });

  group('QuizController and LocalProgressRepository', () {
    test('completes quiz, calculates score, and keeps highest best score',
        () async {
      final store = MemoryKeyValueStore();
      final progressRepo = LocalProgressRepository(
        store: store,
        now: () => DateTime(2026, 12, 13, 18, 0),
      );
      final quizRepo = MockQuizRepository();

      final controller = QuizController(
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'İkilik və onluq sistem',
        quizRepository: quizRepo,
        progressRepository: progressRepo,
      );

      await controller.load();
      expect(controller.questions.length, 5);
      expect(controller.currentIndex, 0);

      // Answer all 5 questions correctly.
      for (var i = 0; i < controller.questions.length; i++) {
        final q = controller.currentQuestion!;
        controller.selectOption(q.correctOptionId);
        controller.checkAnswer();

        expect(controller.isChecked, isTrue);
        expect(controller.isCurrentCorrect, isTrue);
        expect(
            controller.isPerfectFinish, i == controller.questions.length - 1);

        // Changing selection after check must be ignored.
        controller.selectOption('A');
        expect(controller.selectedOptionId, q.correctOptionId);

        final maybeResult = await controller.nextQuestion();
        if (i < 4) {
          expect(maybeResult, isNull);
          expect(controller.currentIndex, i + 1);
        } else {
          expect(maybeResult, isNotNull);
          expect(maybeResult!.scorePercent, 100);
          expect(maybeResult.earnedStars, 3);
          expect(maybeResult.correctCount, 5);
        }
      }

      expect(progressRepo.getDailySolvedCount(), 5);
      expect(progressRepo.getLastSubjectId(), 'sub_inf');
      expect(progressRepo.getLastTopicId(), 'inf_t1');
      final saved = progressRepo.getQuizProgress('inf_t1_q1');
      expect(saved?.bestScorePercent, 100);
      expect(saved?.earnedStars, 3);
      expect(saved?.attemptsCount, 1);

      // Run a second attempt with all wrong answers and ensure best score stays 100.
      final retry = QuizController(
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'İkilik və onluq sistem',
        quizRepository: quizRepo,
        progressRepository: progressRepo,
      );
      await retry.load();
      for (var i = 0; i < retry.questions.length; i++) {
        final q = retry.currentQuestion!;
        final wrongId =
            q.options.firstWhere((o) => o.id != q.correctOptionId).id;
        retry.selectOption(wrongId);
        retry.checkAnswer();
        expect(retry.hasPendingRetries, i == retry.questions.length - 1);
        await retry.nextQuestion();
      }

      expect(retry.isInRetryPhase, isTrue);
      for (var i = 0; i < retry.questions.length; i++) {
        retry.selectOption(retry.currentQuestion!.correctOptionId);
        retry.checkAnswer();
        expect(retry.isPerfectFinish, isFalse);
        await retry.nextQuestion();
      }
      expect(retry.result?.scorePercent, 0);

      final afterRetry = progressRepo.getQuizProgress('inf_t1_q1');
      expect(afterRetry?.bestScorePercent, 100);
      expect(afterRetry?.earnedStars, 3);
      expect(afterRetry?.attemptsCount, 2);
      expect(progressRepo.getDailySolvedCount(), 10);
    });
  });
}
