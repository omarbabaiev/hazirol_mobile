import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';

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
              previousPosition: rank == 6 ? 9 : null,
              myXp: 127,
              myRankTier: 'GOLD',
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

  testWidgets('LeagueHeader omits zone rule text and highlights final day',
      (tester) async {
    final now = DateTime.now().toUtc();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        body: LeagueHeader(
          rankTier: 'GOLD',
          endsAt: now.add(const Duration(days: 3)),
          promotionZoneSize: 10,
          demotionZoneSize: 5,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Qızıl liqası'), findsOneWidget);
    expect(find.text('İlk 10 yüksəlir · Son 5 düşür'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.timelapse_rounded)).color,
      isNot(const Color(0xFFFF4B4B)),
    );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        body: LeagueHeader(
          rankTier: 'BRONZE',
          endsAt: now.add(const Duration(hours: 20)),
          promotionZoneSize: 15,
          demotionZoneSize: 0,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Bürünc liqası'), findsOneWidget);
    expect(find.text('İlk 15 növbəti liqaya yüksəlir'), findsNothing);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.timelapse_rounded)).color,
      const Color(0xFFFF4B4B),
    );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        body: LeagueHeader(
          rankTier: 'IZI',
          endsAt: now.add(const Duration(hours: 24, minutes: 30)),
          promotionZoneSize: 0,
          demotionZoneSize: 5,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('İzi liqası'), findsOneWidget);
    expect(find.text('Ən yüksək liqa · Son 5 düşür'), findsNothing);
    expect(find.text('1 GÜN'), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.timelapse_rounded)).color,
      const Color(0xFFFF4B4B),
    );
  });

  final week = DateTime.utc(2026, 12, 14);
  test('Only server position changes are shown and nothing is persisted', () {
    final store = MemoryKeyValueStore();
    final changes = WeeklyChanges(store)..select('a');
    final board = LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        entries: const [],
        since: week,
        myPosition: 2,
        previousPosition: 5,
        myRankTier: 'GOLD');
    changes.observe('a', board, week, leagueXp: 510);
    expect(changes.take().map((e) => e.effect),
        [Highlight.climb, Highlight.podium]);
    changes.observe('a', board, week, leagueXp: 510);
    expect(changes.hasPending, isFalse);
    expect(store.read<Map>('league_changes:a'), isNull);
    changes.observe(
        'a',
        LeaderboardBoardData(
            period: LeaderboardPeriod.weekly,
            entries: const [],
            since: week,
            myPosition: 1,
            myRankTier: 'GOLD'),
        week);
    expect(changes.hasPending, isFalse);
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
    changes.observe(
        'a',
        LeaderboardBoardData(
            period: LeaderboardPeriod.weekly,
            entries: const [],
            since: week,
            myPosition: 5,
            previousPosition: 8),
        week);
    await tester.pumpAndSettle();
    expect(find.text('Reytinqdə yüksəliş'), findsNothing);
    await tester.pumpWidget(root(true));
    await tester.pumpAndSettle();
    expect(find.text('Reytinqdə yüksəliş'), findsOneWidget);
    await tester.tap(find.text('Keç'));
    await tester.pumpAndSettle();
    expect(find.text('Test'), findsOneWidget);
    expect(changes.hasPending, isFalse);
  });
}
