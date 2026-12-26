import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';

import 'package:hazirol_mobile/features/leaderboard/league_header.dart';

void main() {
  testWidgets('Climb shows the real weekly scores and account league',
      (tester) async {
    final changes = WeeklyChanges(MemoryKeyValueStore())..select('u');
    final monday = DateTime.utc(2026, 12, 14);
    for (final rank in [9, 6]) {
      changes.observe(
          'u',
          LeaderboardBoardData(
              period: LeaderboardPeriod.weekly,
              since: monday,
              myPosition: rank,
              myXp: 127,
              entries: const [
                LeaderboardEntry(id: 'b', name: 'Nigar', position: 7, xp: 118),
                LeaderboardEntry(id: 'c', name: 'Emil', position: 20, xp: 4),
              ]),
          monday,
          leagueXp: 520);
    }
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: WeeklyCelebration(changes: changes, child: const Scaffold())));
    await tester.pumpAndSettle();
    expect(find.text('Nigar'), findsOneWidget);
    expect(find.text('Emil'), findsNothing);
    expect(find.text('127 XP'), findsOneWidget);
    expect(find.text('118 XP'), findsOneWidget);
    expect(find.text('#6'), findsOneWidget);
    expect(
        tester.widget<LeagueCup>(find.byType(LeagueCup)).league, League.gold);
  });

  testWidgets('League progress changes at a threshold and ends at İzi',
      (tester) async {
    Widget page(int xp) => MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(body: LeagueHeader(xp: xp, onNewWeek: () {})));
    await tester.pumpWidget(page(480));
    await tester.pumpAndSettle();
    expect(find.text('Qızıl liqasına 20 XP qalıb'), findsOneWidget);
    await tester.pumpWidget(page(500));
    await tester.pumpAndSettle();
    expect(find.text('Zümrüd liqasına 250 XP qalıb'), findsOneWidget);
    await tester.pumpWidget(page(2500));
    await tester.pumpAndSettle();
    expect(find.text('Ən yüksək liqadasan!'), findsOneWidget);
  });

  final week = DateTime.utc(2026, 12, 14);
  LeaderboardBoardData board(int xp, int position,
          {int day = 0, bool mock = false, bool confirmed = true}) =>
      LeaderboardBoardData(
          period: LeaderboardPeriod.weekly,
          entries: const [],
          since: confirmed ? week.add(Duration(days: day)) : null,
          myXp: xp,
          myPosition: position,
          isMock: mock);
  test('One award per weekly best, scoped by account, period and source', () {
    final store = MemoryKeyValueStore();
    final changes = WeeklyChanges(store)..select('a');
    changes.observe('a', board(480, 6), week);
    expect(changes.hasPending, isFalse);
    changes.observe('a', board(510, 2), week);
    final awards = changes.take();
    expect(awards.map((e) => e.effect),
        [Highlight.promotion, Highlight.climb, Highlight.podium]);
    expect(awards.first.sample, isFalse);
    expect(awards.first.from, 480);
    expect(awards.first.to, 510);
    final again = WeeklyChanges(store)..select('a');
    again.observe('a', board(480, 6), week);
    again.observe('a', board(510, 2), week);
    expect(again.hasPending, isFalse);
    again.observe('a', board(1000, 1, day: 7), week);
    expect(again.hasPending, isFalse);
    again.observe('a', board(1500, 1, mock: true), week);
    expect(again.hasPending, isFalse);
    again.observe('a', board(1850, 1, mock: true), week);
    expect(again.hasPending, isTrue);
    again.select('b');
    again.observe('a', board(2900, 1), week);
    again.observe('b', board(1900, 1), week);
    expect(again.hasPending, isFalse);
    again.observe('b', board(2400, 1, confirmed: false), week);
    expect(again.hasPending, isFalse);
  });

  testWidgets(
      'Hidden leaderboard waits for a visible destination and shows once',
      (tester) async {
    final changes = WeeklyChanges(MemoryKeyValueStore())..select('a');
    Widget root(bool enabled) => MaterialApp(
        theme: AppTheme.dark(),
        home: WeeklyCelebration(
            changes: changes,
            enabled: enabled,
            child: const Scaffold(body: Text('Test'))));
    await tester.pumpWidget(root(false));
    changes.observe('a', board(490, 5), week);
    changes.observe('a', board(510, 5), week);
    await tester.pumpAndSettle();
    expect(find.text('Qızıl liqası'), findsNothing);
    await tester.pumpWidget(root(true));
    await tester.pumpAndSettle();
    expect(find.text('Qızıl liqası'), findsOneWidget);
    await tester.tap(find.text('Keç'));
    await tester.pumpAndSettle();
    expect(find.text('Test'), findsOneWidget);
    expect(changes.hasPending, isFalse);
  });
}
