import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
import 'package:hazirol_mobile/features/quiz/widgets/izi_reaction.dart';

void main() {
  late QuizController quiz;
  setUp(() async {
    quiz = QuizController(
      quizId: 'inf_t1_q1',
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Test',
      quizRepository: MockQuizRepository(),
      progressRepository: LocalProgressRepository(store: MemoryKeyValueStore()),
    );
    await quiz.load();
  });
  tearDown(() => quiz.dispose());

  IziReaction? answer(bool correct) {
    final q = quiz.currentQuestion!;
    quiz.selectOption(
        q.options.firstWhere((o) => (o.id == q.correctOptionId) == correct).id);
    quiz.checkAnswer();
    return IziReaction.forAnswer(quiz);
  }

  test('encourages after three misses and celebrates recovery and correction',
      () async {
    expect(answer(false), isNull);
    await quiz.nextQuestion();
    expect(answer(false), isNull);
    await quiz.nextQuestion();
    expect(answer(false), IziReaction.focus);
    quiz.checkAnswer();
    expect(quiz.wrongRun, 3);
    await quiz.nextQuestion();
    expect(IziReaction.forAnswer(quiz), isNull);
    expect(answer(true), IziReaction.recovery);
    expect(quiz.wrongRun, 0);
    await quiz.nextQuestion();
    expect(answer(true), isNull);
    await quiz.nextQuestion();
    expect(answer(true), IziReaction.corrected);
    expect(quiz.answers.where((a) => a.isWrong), hasLength(3));
  });

  test('skips reset misses and get a distinct retry reaction', () async {
    expect(answer(true), IziReaction.first);
    await quiz.nextQuestion();
    quiz.skipQuestion();
    expect(IziReaction.forAnswer(quiz), isNull);
    await quiz.nextQuestion();
    answer(false);
    await quiz.nextQuestion();
    quiz.skipQuestion();
    expect(quiz.wrongRun, 0);
    await quiz.nextQuestion();
    answer(true);
    await quiz.nextQuestion();
    expect(answer(true), IziReaction.revisited);
  });

  test('six misses include retry turns, reload starts fresh', () async {
    for (int i = 0; i < 5; i++) {
      answer(false);
      await quiz.nextQuestion();
    }
    expect(answer(false), IziReaction.support);
    await quiz.load();
    expect(quiz.wrongRun, 0);
    expect(answer(true), IziReaction.first);
  });

  testWidgets('reduced motion keeps the note and skips the dance',
      (tester) async {
    tester.view.physicalSize = const Size(320, 580);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: MediaQuery(
        data: const MediaQueryData(
            disableAnimations: true, textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
            body: Column(children: [
          const IziVictoryDance(child: Text('100%')),
          Expanded(
              child: FeedbackBannerSheet(
            reaction: IziReaction.focus,
            isCorrect: false,
            correctOptionId: 'A',
            explanation: 'İzah',
            isLastQuestion: false,
            isSubmitting: false,
            onContinue: () {},
          )),
        ])),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(IziReaction.focus.message), findsOneWidget);
    expect(tester.widget<HazirolMascot>(find.byType(HazirolMascot)).mood,
        MascotMood.thinking);
    expect(
        find.descendant(
            of: find.byType(IziVictoryDance), matching: find.byType(Transform)),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}
