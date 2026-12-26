import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/profile/personal_records.dart';

void main() {
  test('records persist across days and retain the earliest tie', () {
    final first = DailyRecords()..add(1, xp: 80, stars: 3, perfect: true);
    final saved = DailyRecords.fromJson(first.toJson())
      ..add(1, xp: 35, stars: 2)
      ..add(2, xp: 115, stars: 3, perfect: true);
    expect(saved.best(DailyMetric.xp), (value: 115, day: 1));
    expect(saved.best(DailyMetric.stars), (value: 5, day: 1));
    expect(saved.best(DailyMetric.passed), (value: 2, day: 1));
    saved.add(1, xp: 10); // A late event must not reset today.
    saved.add(2, xp: 5, stars: 3, perfect: true);
    expect(saved.best(DailyMetric.xp), (value: 120, day: 2));
    expect(saved.best(DailyMetric.perfect), (value: 2, day: 2));
  });

  test('new daily records survive reloads, breaks, retakes and midnight', () {
    final old = DailyRecords.fromJson({
      'day': 1,
      'xp': [10, 10, 1]
    })
      ..add(1, quizId: 'a', topicId: 'x', correct: 5, stars: 3, perfect: true);
    final saved = DailyRecords.fromJson(old.toJson())
      ..add(1, xp: 5)
      ..add(1, quizId: 'a', topicId: 'x', correct: 5, stars: 3, perfect: true)
      ..add(1, quizId: 'blank', topicId: 'y')
      ..add(1, quizId: 'b', topicId: 'z', correct: 8, stars: 3, perfect: true)
      ..add(1, quizId: 'c', topicId: 'z', correct: 3, wrong: 1, stars: 2)
      ..add(2, quizId: 'b', topicId: 'z', correct: 8, stars: 3, perfect: true);
    expect(saved.best(DailyMetric.xp).value, 15);
    expect(saved.best(DailyMetric.single), (value: 8, day: 1));
    expect(saved.best(DailyMetric.answered).value, 22);
    expect(saved.best(DailyMetric.correct).value, 21);
    expect(saved.best(DailyMetric.topics).value, 2);
    expect(saved.best(DailyMetric.variety).value, 3);
    expect(saved.best(DailyMetric.triple).value, 3);
    expect(saved.best(DailyMetric.flawless).value, 2);
    expect(saved.activeDays, 2);
    expect(saved.totalCorrect, 29);
  });

  test('old daily snapshots seed weekly counts only once', () {
    final legacy = DailyRecords()
      ..add(4, correct: 10, perfect: true, stars: 3, topicId: 'x');
    final old = legacy.toJson()..remove('weekly');
    final upgraded = DailyRecords.fromJson(old)
      ..add(4, correct: 3, topicId: 'x');
    final week = DailyRecords.fromJson(upgraded.toJson()).weekly;
    expect(week.best(WeeklyMetric.correct).value, 13);
    expect(week.best(WeeklyMetric.topics).value, 1);
    expect(week.best(WeeklyMetric.days).value, 1);
    expect(week.best(WeeklyMetric.perfect).value, 1);
    expect(week.strongDays, 1);
  });

  test('Monday resets weekly totals, keeping bests and distinct retries', () {
    final first = DailyRecords()
      ..add(4, quizId: 'a', topicId: 'x', wrong: 2)
      ..add(4, quizId: 'a', topicId: 'x', correct: 5, stars: 1);
    final saved = DailyRecords.fromJson(first.toJson())
      ..add(4, quizId: 'a', topicId: 'x', correct: 5, stars: 3, perfect: true)
      ..add(5, quizId: 'b', topicId: 'y', correct: 10, stars: 3, perfect: true)
      ..add(6, quizId: 'c', topicId: 'z')
      ..add(10, quizId: 'c', topicId: 'y', wrong: 1)
      ..add(11, quizId: 'c', topicId: 'z', correct: 20, stars: 3, perfect: true)
      ..add(11, quizId: 'c', topicId: 'z', correct: 1, stars: 1);
    final w = saved.weekly;
    expect(w.best(WeeklyMetric.days), (value: 3, day: 10));
    expect(w.best(WeeklyMetric.correct), (value: 21, day: 11));
    expect(w.best(WeeklyMetric.topics), (value: 2, day: 5));
    expect(w.best(WeeklyMetric.stars), (value: 7, day: 5));
    expect(w.best(WeeklyMetric.perfect), (value: 2, day: 5));
    expect(w.best(WeeklyMetric.improved), (value: 1, day: 4));
    expect(w.recoveries, 1);
    expect(w.strongDays, 3);
    expect(w.steadyWeeks, 1);
  });

  testWidgets(
      'all personal records render in one unified list without weekly split',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
            body: PersonalRecords(report: AchievementEvaluator.evaluate()))));
    expect(find.text('Həftəlik'), findsNothing);
    expect(find.text('Həftəlik rekordlar'), findsNothing);
    expect(find.text('Digər rekordlar'), findsNothing);
    expect(find.text('0 / 18'), findsOneWidget);
    expect(find.text('Hələ rekord yoxdur'), findsNothing);
    expect(find.text('Ən uzun seriya'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.byType(Hero), findsNWidgets(3));
    expect(find.text('0'), findsNothing);
    expect(
      tester.widgetList<SvgPicture>(find.byType(SvgPicture)).map(
            (badge) => badge.colorFilter,
          ),
      everyElement(isNotNull),
    );
    await tester.tap(find.text('Şəxsi rekordlar'));
    await tester.pumpAndSettle();
    expect(find.text('Kolleksiyam'), findsOneWidget);
    expect(find.text('Hələ rekord yoxdur'), findsWidgets);
    expect(find.text('Həftəlik rekordlar'), findsNothing);
    expect(find.text('Digər rekordlar'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Həftənin cavabları'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Həftənin cavabları'));
    await tester.pumpAndSettle();
    expect(find.text('İlk düzgün cavabınla rekordu aç.'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(find.text('Ən uzun seriya'), findsOneWidget);
  });

  testWidgets('opens the matching record and closes it', (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
            body: PersonalRecords(
                report: AchievementEvaluator.evaluate(
                    fallbackStreak: 4, fallbackXp: 12345678)))));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<SvgPicture>(find.byType(SvgPicture)).map(
            (badge) => badge.colorFilter,
          ),
      orderedEquals([isNull, isNull, isNotNull]),
    );
    expect(find.text('Bütün dövr'), findsNothing);
    expect(find.text('Ən uzun seriya'), findsNothing);
    expect(find.text('Ümumi XP'), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp('Ən uzun seriya')));
    await tester.pumpAndSettle();
    expect(find.text('BÜTÜN DÖVR'), findsOneWidget);
    expect(find.text('4 gün ardıcıl məşq etmisən!'), findsOneWidget);
    expect(find.byTooltip('Paylaş'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('Ümumi XP')));
    await tester.pumpAndSettle();
    expect(find.text('Ümumilikdə 12345678 XP qazanmısan!'), findsOneWidget);
  });
}
