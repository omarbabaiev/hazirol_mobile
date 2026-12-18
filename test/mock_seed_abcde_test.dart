import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/models/question.dart';

void main() {
  void verifyQuestionAbcde(Question q) {
    expect(
      q.options.map((o) => o.id).toList(),
      ['A', 'B', 'C', 'D', 'E'],
      reason: 'Question ${q.id} must have options A, B, C, D, E',
    );
    expect(
      const {'A', 'B', 'C', 'D', 'E'}.contains(q.correctOptionId),
      isTrue,
      reason:
          'Question ${q.id} has invalid correctOptionId ${q.correctOptionId}',
    );
    expect(
      q.explanation.trim(),
      isNotEmpty,
      reason: 'Question ${q.id} must have an explanation',
    );
  }

  test('all subject and diagnostic questions strictly follow A–E (5 options)',
      () {
    var totalQuestions = 0;
    var optionECount = 0;

    for (final topic in MockSeedData.topics) {
      for (final quiz in topic.quizzes) {
        for (final q in quiz.questions) {
          verifyQuestionAbcde(q);
          totalQuestions += 1;
          if (q.correctOptionId == 'E') optionECount += 1;
        }
      }
    }

    for (final track in [
      ...MockSeedData.tracks,
      ...MockSeedData.inactiveTracks
    ]) {
      final diag = MockSeedData.diagnosticQuestionsByTrack[track.id];
      expect(diag, isNotNull);
      expect(diag!.length, 3);
      for (final q in diag) {
        verifyQuestionAbcde(q);
        totalQuestions += 1;
        if (q.correctOptionId == 'E') optionECount += 1;
      }
    }

    expect(totalQuestions, greaterThanOrEqualTo(77));
    expect(optionECount, greaterThanOrEqualTo(8));
  });
}
