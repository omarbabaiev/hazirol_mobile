import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

void main() {
  final api = AttemptResult.fromJson({
    'attemptId': 'a1',
    'quizId': 'q1',
    'format': 'TOPIC_QUIZ',
    'correctCount': 1,
    'wrongCount': 1,
    'blankCount': 1,
    'scorePct': 33.3,
    'durationMs': 90000,
    'items': [
      {'position': 2, 'questionId': 'x2', 'outcome': 'WRONG'},
      {'position': 1, 'questionId': 'x1', 'outcome': 'CORRECT'},
      {'position': 3, 'questionId': 'x3', 'outcome': 'BLANK'},
    ],
  });

  test('history reopen uses item order and never flags a new record', () {
    final r = TestResultModel.fromAttemptResult(
      api,
      topicId: 't1',
      topicTitle: 'Topic',
      mode: sessionModeForFormat(api.format),
      fromHistory: true,
    );
    expect(r.questionStats.map((s) => s.questionId), ['x1', 'x2', 'x3']);
    expect(r.correctCount, 1);
    expect(r.wrongCount, 1);
    expect(r.emptyCount, 1);
    expect(r.durationSeconds, 90);
    expect(r.scorePercent, 33);
    expect(r.quizId, 'q1');
    expect(r.earnedXp, 0);
    expect(r.isNewStarRecord, isFalse);
    expect(r.fromHistory, isTrue);
  });

  test('session finish keeps question order, flags and new record', () {
    final r = TestResultModel.fromAttemptResult(
      api,
      topicId: 't1',
      topicTitle: 'Topic',
      mode: SessionMode.practice,
      questionIds: const ['x3', 'x1', 'x2'],
      flaggedQuestionIds: const {'x1'},
      questionDurations: const {'x1': 12},
      earnedXp: 20,
    );
    expect(r.questionStats.first.questionId, 'x3');
    expect(r.questionStats[1].wasFlagged, isTrue);
    expect(r.questionStats[1].durationSeconds, 12);
    expect(r.isNewStarRecord, isTrue);
    expect(r.earnedXp, 20);
  });

  test('format maps to mode and review kind', () {
    expect(sessionModeForFormat('GENERAL_MOCK'), SessionMode.mockExam);
    expect(sessionModeForFormat('MISTAKE_REVIEW'), SessionMode.mistakesReview);
    expect(reviewKindForFormat('WEAK_TOPIC_REVIEW'), ReviewKind.weakTopics);
    expect(reviewKindForFormat('TOPIC_QUIZ'), isNull);
  });
}
