import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/quiz/result_reveal.dart';
import 'package:hazirol_mobile/features/streak/streak_unfreeze_screen.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('Result cues follow visible counters, reduced motion $reduced',
        (tester) async {
      final sounds = <String>[];
      const channel = MethodChannel('hazirol/sounds');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'play') sounds.add(call.arguments as String);
        return null;
      });
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      Sfx.enabled.value = true;
      addTearDown(() {
        Sfx.enabled.value = false;
        messenger.setMockMethodCallHandler(channel, null);
      });
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
                elapsed: Duration(seconds: 89),
                serverCorrectCount: 8,
                serverWrongCount: 0,
                serverBlankCount: 0),
            xp: Future.value(40),
            gain: null,
            details: const Text('Details'),
          ),
        ),
      ));
      await tester.pump();
      expect(sounds, [Sfx.lessonPerfect.path]);
      if (!reduced) {
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Test bitdi!'), findsOneWidget);
        expect(find.text('NÖVBƏTİ'), findsNothing);
        await tester.pump(const Duration(milliseconds: 1500));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('+40'), findsOneWidget);
        expect(find.text('100%'), findsNothing);
        expect(sounds, [
          Sfx.lessonPerfect.path,
          ...List.filled(3, Sfx.xpCount.path),
          Sfx.xpGain.path
        ]);
      }
      await tester.pumpAndSettle();
      expect(find.text('Test bitdi!'), findsNothing);
      expect(find.byTooltip('Nəticəni paylaş'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('1:29'), findsOneWidget);
      expect(sounds, [
        Sfx.lessonPerfect.path,
        if (!reduced) ...[
          ...List.filled(3, Sfx.xpCount.path),
          Sfx.xpGain.path,
          Sfx.star2.path,
          Sfx.star3.path,
        ],
      ]);
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsOneWidget);
      expect(sounds.where((sound) => sound == Sfx.lessonPerfect.path),
          hasLength(1));
    });
  }

  testWidgets(
      'Boosted XP settles on the awarded total and clears space for both stats',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: ResultReveal(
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
        xp: Future.value(40),
        xpMultiplier: 2,
        gain: null,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 910));
    expect(tester.getCenter(find.text('XP')).dx, closeTo(160, 1));
    expect(find.text('+20'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('2× XP'), findsOneWidget);
    expect(find.text('+40'), findsOneWidget);
    expect(tester.getCenter(find.text('+40')).dx,
        lessThan(tester.getCenter(find.text('90%')).dx));
    expect(tester.getCenter(find.text('90%')).dx,
        lessThan(tester.getCenter(find.text('1:23')).dx));
  });

  for (final reduced in [false, true]) {
    testWidgets(
        'Perfect result celebrates in sequence, reduced motion $reduced',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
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
                serverScorePercent: 100),
            xp: Future.value(30),
            gain: null,
          ),
        ),
      ));
      await tester.pump();
      expect(tester.widget<HazirolMascot>(find.byType(HazirolMascot)).mood,
          reduced ? MascotMood.perfectQuiz : MascotMood.discovery);
      if (!reduced) {
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.widget<HazirolMascot>(find.byType(HazirolMascot)).mood,
            MascotMood.perfectQuiz);
      }
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('perfect_result_trophy')), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('+30'), findsOneWidget);
      expect(find.text('NÖVBƏTİ'), findsOneWidget);
    });
  }

  for (final reduced in [false, true]) {
    testWidgets(
        'Thaw only after resuming a frozen streak, reduced motion $reduced',
        (tester) async {
      Widget reveal(int frozenDay, int studiedDay) => MaterialApp(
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
                xp: null,
                gain: null,
                streak: RewardState(
                    day: 12,
                    streak: 4,
                    frozenDays: {frozenDay},
                    practiceDays: {studiedDay}),
              ),
            ),
          );
      final screen = find.byType(StreakUnfreezeScreen);
      await tester.pumpWidget(reveal(10, 12));
      expect(screen, findsNothing);
      await tester.pumpWidget(reveal(11, 10));
      expect(screen, findsNothing);
      await tester.pumpWidget(reveal(11, 12));
      await tester.pump(const Duration(milliseconds: 400));
      expect(screen, findsOneWidget);
      await tester.tapAt(const Offset(20, 40));
      if (!reduced) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(screen, findsOneWidget);
        await tester.tap(screen);
      }
      await tester.pump();
      if (reduced) expect(screen, findsNothing);
      await tester.pumpAndSettle();
      expect(screen, findsNothing);
      expect(find.text('4 günlük seriya'), findsOneWidget);
    });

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
