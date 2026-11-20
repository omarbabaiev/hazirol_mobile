import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/translations/az_az.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_score_card.dart';

void main() {
  testWidgets('ResultScoreCard renders score, metrics grid, and breakdown',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AzAz(),
        locale: const Locale('az', 'AZ'),
        home: const Scaffold(
          body: ResultScoreCard(
            scorePercent: 85,
            correctCount: 17,
            wrongCount: 2,
            unansweredCount: 1,
            totalQuestions: 20,
            durationLabel: '12:45',
            earnedXp: 120,
            rankLabel: 'Qızıl III',
            earnedStars: 3,
            isNewStarRecord: true,
            countsTowardProgress: true,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Check animated score percentage
    expect(find.text('85%'), findsOneWidget);

    // Check 2x2 Bento micro-metrics grid values
    expect(find.text('17'), findsWidgets);
    expect(find.text('2'), findsWidgets);
    expect(find.text('12:45'), findsOneWidget);
    expect(find.text('+120 XP'), findsOneWidget);

    // Check record badge
    expect(find.text('Rekord'), findsOneWidget);
  });
}
