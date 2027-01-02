import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('Perfect finish replaces the combo, reduced motion $reduced',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Stack(fit: StackFit.expand, children: [
            GestureDetector(
                behavior: HitTestBehavior.opaque, onTap: () => taps++),
            const AnswerStreakOverlay(run: 5, perfectFinish: true),
          ]),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final bolt = find.byKey(const ValueKey('perfect_finish_bolt'));
      expect(bolt, reduced ? findsNothing : findsOneWidget);
      expect(find.text('5 ARDICIL DÜZ!'), findsNothing);
      await tester.tapAt(const Offset(120, 120));
      expect(taps, 1);
      await tester.pump(const Duration(milliseconds: 750));
      expect(bolt, findsNothing);
    });

    for (final entry in <int, MascotMood>{
      3: MascotMood.clapping,
      5: MascotMood.highFive,
      10: MascotMood.proud,
      15: MascotMood.celebrating,
      20: MascotMood.perfectQuiz,
    }.entries) {
      testWidgets('Combo ${entry.key} reacts, reduced motion $reduced',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(body: AnswerStreakOverlay(run: entry.key)),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.widget<HazirolMascot>(find.byType(HazirolMascot)).mood,
            entry.value);
        expect(find.text('${entry.key} ARDICIL DÜZ!'), findsNWidgets(2));
      });
    }
  }
}
