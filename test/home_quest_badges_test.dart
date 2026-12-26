import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/features/subjects/home_quest_badges.dart';

void main() {
  testWidgets('Daily goal shows the chest only while a reward is available',
      (tester) async {
    int taps = 0;
    Future<void> show(int solved, {bool ready = false}) async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: HomeQuestBadges(
            streakDays: 7,
            dailySolved: solved,
            dailyGoal: 10,
            goalReady: ready,
            onStreakTap: () {},
            onGoalTap: () => taps++,
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    final goal = find.byKey(const Key('home_floating_goal'));
    final chest = find.byWidgetPredicate(
        (w) => w is AppSvgIcon && w.asset == AppIconAssets.iziGoalChest);
    await show(5);
    expect(find.text('5/10'), findsOneWidget);
    expect(chest, findsNothing);
    await tester.tap(goal);
    await show(10, ready: true);
    expect(find.text('Hazır!'), findsOneWidget);
    expect(chest, findsOneWidget);
    await tester.tap(goal);
    expect(taps, 2);
    await show(12);
    expect(chest, findsNothing);
    expect(find.text('12/10'), findsOneWidget);
  });
}
