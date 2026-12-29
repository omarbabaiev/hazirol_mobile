import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/features/world/recap.dart';

void main() {
  test('A late previous-week response cannot replace the current podium', () {
    final board = LeaderboardBoardData(
        period: LeaderboardPeriod.weekly,
        since: DateTime.utc(2026, 12, 20, 20),
        entries: const [
          LeaderboardEntry(id: '1', name: 'A', xp: 123, position: 1),
        ]);
    expect(podiumSnapshot(board, DateTime.utc(2026, 12, 27)), isNotNull);
    expect(podiumSnapshot(board, DateTime.utc(2026, 12, 28)), isNull);
  });
  test('Weekly podium archive keeps weeks and accounts separate', () async {
    final store = MemoryKeyValueStore();
    final sun = DateTime.utc(2026, 12, 27);
    await rememberBoard(
        store,
        'one',
        podiumSnapshot(
            const LeaderboardBoardData(
                period: LeaderboardPeriod.weekly,
                entries: [
                  LeaderboardEntry(id: '1', name: 'A', xp: 123, position: 1)
                ]),
            sun)!,
        sun);
    expect(store.read<Map>(podiumKey('one', sun))?['top'], hasLength(1));
    expect(store.read<Map>(podiumKey('two', sun)), isNull);
    expect(store.read<Map>(podiumKey('one', sun.add(const Duration(days: 1)))),
        isNull);
  });
  testWidgets('Story advances automatically and pauses on request', (t) async {
    final records = DailyRecords()..add(100, correct: 8, stars: 3);
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.dark(), home: WeeklyStory(records.weekly, 100)));
    await t.pump();
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('ulduz'), findsOneWidget);
    await t.tap(find.byTooltip('Dayandır'));
    await t.pump(const Duration(seconds: 7));
    expect(find.text('ulduz'), findsOneWidget);
    await t.tap(find.text('Növbəti'));
    await t.pump();
    expect(find.text('qüsursuz test'), findsOneWidget);
  });
}
