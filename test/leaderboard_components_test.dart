import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/translations/az_az.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_podium.dart';

void main() {
  const topThree = [
    LeaderboardEntry(rank: 1, name: 'Aynur', points: 1500, rankLabel: 'Qızıl'),
    LeaderboardEntry(rank: 2, name: 'Kamran', points: 1200, rankLabel: 'Gümüş'),
    LeaderboardEntry(rank: 3, name: 'Lalə', points: 950, rankLabel: 'Bürünc'),
  ];

  testWidgets('LeaderboardPodium renders stepped Olympic ranks and players',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AzAz(),
        locale: const Locale('az', 'AZ'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LeaderboardPodium(
              topThree: topThree,
              initialFor: (name) => name[0],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Check 1st, 2nd, 3rd place badges and player names
    expect(find.text('Aynur'), findsOneWidget);
    expect(find.text('Kamran'), findsOneWidget);
    expect(find.text('Lalə'), findsOneWidget);

    expect(find.text('1-ci'), findsOneWidget);
    expect(find.text('2-ci'), findsOneWidget);
    expect(find.text('3-cü'), findsOneWidget);
  });

  testWidgets('LeaderboardMineBar renders actionable nudge and rank',
      (tester) async {
    const me = LeaderboardEntry(
      rank: 4,
      name: 'Ömər',
      points: 900,
      isCurrentUser: true,
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AzAz(),
        locale: const Locale('az', 'AZ'),
        home: const Scaffold(
          body: LeaderboardMineBar(
            entry: me,
            entries: [
              ...topThree,
              me,
            ],
            initial: 'Ö',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Ömər'), findsOneWidget);
    expect(find.text('#4'), findsOneWidget);
    // Gap to 3rd place (950 - 900 = 50 XP, tests = 1)
    expect(find.textContaining('Öndəkinə 50 XP qalıb'), findsOneWidget);
  });
}
