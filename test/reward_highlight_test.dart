import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';

void main() {
  testWidgets('Promotion counts XP and slides down on dismissal',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark(), home: const Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    Navigator.push(
        context,
        HighlightPlayer.route(context, const [
          HighlightItem(Highlight.promotion, from: 240, to: 260),
        ]));
    await tester.pump();
    expect(find.text('240 XP', skipOffstage: false), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('260 XP'), findsOneWidget);
    final player = find.byType(HighlightPlayer);
    Navigator.pop(tester.element(player));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getTopLeft(player).dy,
        closeTo(tester.getSize(player).height / 2, 2));
    await tester.pumpAndSettle();
    expect(player, findsNothing);
  });

  test('The previews use each threshold from the live leaderboard', () {
    final leagues = HighlightItem.samples(Collection.leagues);
    expect(leagues.map((i) => i.league), League.values);
    for (final l in leagues.skip(1)) {
      expect(League.forXp(l.from).index, l.league.index - 1);
    }
  });
  testWidgets('Earned record uses the actual score with motion disabled',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: HighlightPlayer(const [
            HighlightItem(Highlight.record, from: 30, to: 65, sample: false)
          ]),
        )));
    await tester.pumpAndSettle();
    expect(find.text('65%'), findsOneWidget);
    expect(find.textContaining('Nümunə'), findsNothing);
  });
  for (final group in Collection.values) {
    testWidgets('Play every ${group.label} scene on a small phone',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final items = HighlightItem.samples(group);
      await tester.pumpWidget(
          MaterialApp(theme: AppTheme.dark(), home: HighlightGallery(group)));
      await tester.tap(find.text('Hamısını izlə (${items.length})'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      for (final item in items) {
        expect(find.text(item.title), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.text('Növbəti'), findsNothing);
        expect(find.text('Keç'), findsNothing);
        expect(find.byTooltip('Bağla'), findsNothing);
        expect(find.byTooltip('Yenidən izlə'), findsNothing);
        for (int i = 0; i < 7; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        await tester.tap(find.text(item == items.last ? 'Keç' : 'Növbəti'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.byType(HighlightGallery), findsOneWidget);
    });
  }

  testWidgets('AutoHighlight opens automatically once and respects store',
      (tester) async {
    final store = MemoryKeyValueStore();
    Widget app(bool enabled) => MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: AutoHighlight(
              const [HighlightItem(Highlight.tasks, sample: false)],
              enabled: enabled,
              store: store,
              scopeKey: 'u1:10',
            ),
          ),
        );

    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsNothing);
    expect(find.text('İzlə'), findsNothing);

    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsOneWidget);
    expect(find.text('Günün tapşırıqları'), findsOneWidget);

    await tester.tap(find.text('Keç'));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsNothing);

    // Rebuilding with the same store + scopeKey must not replay it.
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsNothing);
  });

  testWidgets('QuizResultScreen auto-opens highlights without İzlə button',
      (tester) async {
    final result = QuizAttemptResult(
      attemptId: 'a1',
      quizId: 'q1',
      topicId: 't1',
      subjectId: 's1',
      quizTitle: 'Test 1',
      elapsed: const Duration(seconds: 12),
      answers: const [
        AnsweredQuestion(
          question: Question(
            id: 'q1_1',
            prompt: 'Sual 1',
            options: [
              AnswerOption(id: 'A', text: '1'),
              AnswerOption(id: 'B', text: '2'),
            ],
            correctOptionId: 'A',
            explanation: 'İzah',
          ),
          selectedOptionId: 'A',
        ),
      ],
    );
    const subject = Subject(
      id: 's1',
      code: 'MNT',
      name: 'Məntiq',
      description: 'desc',
      accentKey: 'logic',
      iconKey: 'logic',
      ordinal: 1,
      topicCount: 1,
      completedTopics: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: QuizResultScreen(
            result: result,
            subject: subject,
            firstTest: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HighlightPlayer), findsOneWidget);
    expect(find.text('İlk test'), findsOneWidget);
    await tester.tap(find.text('Növbəti'));
    await tester.pumpAndSettle();
    expect(find.text('Sevinc sıçrayışı'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('düzgün cavab'), findsOneWidget);
    await tester.tap(find.text('Keç'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizResultScreen), findsOneWidget);
    expect(find.text('İzlə'), findsNothing);
    expect(find.text('İlk test'), findsNothing);
  });
}
