import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';

void main() {
  test('Week resets on Monday, retaining previous records across reloads', () {
    final sunday = DateTime.utc(2026, 12, 27).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final records = DailyRecords()..add(sunday, correct: 7);
    final week = DailyRecords.fromJson(records.toJson()).weekly;
    expect(week.current(WeeklyMetric.correct, sunday), 7);
    expect(week.current(WeeklyMetric.correct, sunday + 1), 0);
    expect(week.best(WeeklyMetric.correct).value, 7);
  });
  test('next league week starts at Monday midnight in Baku', () {
    expect(BakuClock.untilNextWeek(DateTime.utc(2026, 12, 27, 19, 59, 59)),
        const Duration(seconds: 1));
    expect(BakuClock.untilNextWeek(DateTime.utc(2026, 12, 27, 20)),
        const Duration(days: 7));
  });
}
