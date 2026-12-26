import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/home_widgets.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

void main() {
  test('repairs count, protected days stay distinct, older days drop out', () {
    final calendar = widgetCalendar(const RewardState(
        day: 20,
        streak: 4,
        practiceDays: {13, 14, 17, 20},
        frozenDays: {18},
        repairs: {19}));
    expect(calendar['week'], 64 + 8 + 2 + 1);
    expect(calendar['frozen'], 4);
    expect(calendar['streak1'], 4);
    expect(calendar['frozen1'], 8);
    expect(calendar['streak2'], 0);
    expect(calendar['frozen7'], 0);
  });

  test('a bridge uses only available protection and never starts a streak', () {
    final calendar = widgetCalendar(const RewardState(
        day: 20, streak: 3, practiceDays: {17, 18, 19}, freezeCount: 2));
    expect(calendar['streak1'], 4);
    expect(calendar['frozen1'], 2);
    expect(calendar['streak2'], 5);
    expect(calendar['frozen2'], 6);
    expect(calendar['streak3'], 0);
    expect(calendar['frozen3'], 0);
    final empty =
        widgetCalendar(const RewardState(day: 20, streak: 0, freezeCount: 2));
    expect(empty['streak1'], 0);
    expect(empty['frozen1'], 0);
  });
}
