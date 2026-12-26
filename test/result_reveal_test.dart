import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/result_reveal.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('Result and course progress, reduced motion $reduced',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(),
          home: MediaQuery(
              data: MediaQueryData(
                  size: const Size(320, 568), disableAnimations: reduced),
              child: ResultReveal(
                  subject: const Subject(
                      id: 's',
                      code: 'M',
                      name: 'Məntiq',
                      description: '',
                      accentKey: 'logic',
                      iconKey: 'logic',
                      ordinal: 1,
                      topicCount: 4),
                  result: const QuizAttemptResult(
                      quizId: 'q',
                      topicId: 't',
                      subjectId: 's',
                      quizTitle: 'Test',
                      answers: [],
                      elapsed: Duration(seconds: 83),
                      serverScorePercent: 90),
                  xp: Future.value(30),
                  gain: reduced
                      ? null
                      : const CourseGain('Məntiq', 1, 2, 4, 'mövzu'),
                  details: const Text('Details')))));
      await tester.pumpAndSettle();
      expect(find.text('+30'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('1:23'), findsOneWidget);
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pump();
      if (!reduced) {
        expect(find.text('NÖVBƏTİ'), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('50%'), findsNothing);
        expect(find.text('2/4 mövzu'), findsOneWidget);
        await tester.tap(find.text('NÖVBƏTİ'));
      }
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsOneWidget);
    });

    testWidgets(
        'Inline summary lifts stats at full size while mascot exits, reduced motion $reduced',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var continued = false;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(),
          home: MediaQuery(
              data: MediaQueryData(
                  size: const Size(360, 720), disableAnimations: reduced),
              child: ResultReveal(
                  subject: const Subject(
                      id: 's',
                      code: 'M',
                      name: 'Məntiq',
                      description: '',
                      accentKey: 'logic',
                      iconKey: 'logic',
                      ordinal: 1,
                      topicCount: 4),
                  result: const QuizAttemptResult(
                      quizId: 'q',
                      topicId: 't',
                      subjectId: 's',
                      quizTitle: 'Test',
                      answers: [],
                      elapsed: Duration(seconds: 42),
                      serverScorePercent: 90),
                  xp: Future.value(30),
                  gain: null,
                  summaryContent: const Text('Summary Body'),
                  summaryActionLabel: 'DAVAM ET',
                  onSummaryAction: () => continued = true))));
      await tester.pumpAndSettle();

      final initialStatsRect =
          tester.getRect(find.byType(ResultStatTile).first);
      final initialMascotRect = tester.getRect(find.byType(HazirolMascot));
      expect(find.text('Summary Body'), findsNothing);
      expect(find.text('+30'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('0:42'), findsOneWidget);

      await tester.tap(find.text('NÖVBƏTİ'));
      if (!reduced) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        expect(find.byType(ResultReveal), findsOneWidget);
        final midMascotRect = tester.getRect(find.byType(HazirolMascot));
        expect(midMascotRect.top, lessThan(initialMascotRect.top));
      }

      await tester.pumpAndSettle();
      expect(find.byType(ResultReveal), findsOneWidget);
      expect(find.byType(HazirolMascot), findsNothing);
      expect(find.text('Summary Body'), findsOneWidget);
      expect(find.text('XP'), findsOneWidget);
      expect(find.text('DƏQİQLİK'), findsOneWidget);
      expect(find.text('VAXT'), findsOneWidget);
      expect(find.text('+30'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('0:42'), findsOneWidget);

      final settledStatsRect =
          tester.getRect(find.byType(ResultStatTile).first);
      expect(settledStatsRect.top, lessThan(initialStatsRect.top));
      expect(settledStatsRect.height, initialStatsRect.height);

      await tester.tap(find.text('DAVAM ET'));
      await tester.pump();
      expect(continued, isTrue);
    });
  }
}
