import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';

void main() {
  test('Baku midnight switches weeks at Sunday 20:00 UTC', () {
    final before = BakuClock.calendar(DateTime.utc(2026, 12, 20, 19, 59, 59));
    final after = BakuClock.calendar(DateTime.utc(2026, 12, 20, 20));
    expect(BakuClock.monday(before), DateTime.utc(2026, 12, 14));
    expect(BakuClock.monday(after), DateTime.utc(2026, 12, 21));
  });

  test('Every quiz must pass even when average stars are positive', () {
    QuizSummary quiz(int score) => QuizSummary(
        id: '$score',
        topicId: 't',
        title: 'test',
        questionCount: 100,
        bestScorePercent: score,
        earnedStars: QuizAttemptResult.starsForScore(score));
    expect(Topic.allPassed([]), isFalse);
    expect(Topic.allPassed([quiz(49), quiz(100)]), isFalse);
    expect(Topic.allPassed([quiz(50), quiz(90)]), isTrue);
    expect(Topic.averageStars([quiz(50), quiz(90)]), 2);
  });
}
