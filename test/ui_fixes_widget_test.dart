import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_review_screen.dart';

void main() {
  const subject = Subject(
    id: 'sub_inf',
    code: 'INF',
    name: 'İnformatika',
    description: 'İnformatika əsasları',
    accentKey: 'informatics',
    iconKey: 'informatics',
    ordinal: 1,
    topicCount: 3,
  );

  Question sampleQuestion(String id) => Question(
        id: id,
        prompt: 'Sual $id',
        options: const [
          AnswerOption(id: 'A', text: 'Cavab A'),
          AnswerOption(id: 'B', text: 'Cavab B'),
        ],
        correctOptionId: 'A',
        explanation: 'İzah $id',
      );

  for (final correct in [2, 3, 4, 5]) {
    testWidgets('Subject completion and review prompt after $correct/5',
        (tester) async {
      final result = QuizAttemptResult(
          quizId: 'inf_t1_q1',
          topicId: 'inf_t1',
          subjectId: subject.id,
          quizTitle: 'Say sistemləri',
          elapsed: Duration.zero,
          answers: [
            for (int i = 0; i < 5; i++)
              AnsweredQuestion(
                  question: sampleQuestion('q$i'),
                  selectedOptionId: i < correct ? 'A' : 'B')
          ]);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark(),
          home: QuizResultScreen(
              result: result,
              subject: subject,
              finishedSubject: true,
              xpGain: Future.value(0))));
      await tester.pump();
      expect(find.textContaining('Fənnin bütün mövzularını tamamladın!'),
          correct >= 3 ? findsOneWidget : findsNothing);
      if (correct < 5) {
        expect(find.textContaining('${5 - correct} sualın həllinə'),
            findsOneWidget);
      }
      expect(find.textContaining('XP-sini bu gün'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'Two quick review presses open one route and returning unlocks it',
      (tester) async {
    final result = QuizAttemptResult(
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: subject.id,
        quizTitle: 'Say sistemləri',
        elapsed: Duration.zero,
        answers: [
          AnsweredQuestion(
              question: sampleQuestion('q1'), selectedOptionId: 'B')
        ]);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: QuizResultScreen(result: result, subject: subject)));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(TactileButton, 'İzi ilə təkrar');
    final press = tester.widget<TactileButton>(button).onPressed!;
    press();
    press();
    await tester.pumpAndSettle();
    expect(find.byType(QuizReviewScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizReviewScreen), findsNothing);
    expect(tester.widget<TactileButton>(button).onPressed, isNotNull);
  });

  testWidgets('Practice result hides stars and skips mastery headline',
      (tester) async {
    final result = QuizAttemptResult(
      quizId: 'inf_t1_q1',
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Say sistemləri',
      elapsed: const Duration(seconds: 42),
      answers: [
        AnsweredQuestion(
          question: sampleQuestion('q1'),
          selectedOptionId: 'A',
        ),
        AnsweredQuestion(
          question: sampleQuestion('q2'),
          selectedOptionId: 'A',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: QuizResultScreen(
          result: result,
          subject: subject,
          practice: true,
          correctedCount: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Təkrar tamamlandı!'), findsOneWidget);
    expect(find.byType(StarRatingRow), findsNothing);
    expect(find.text('Qüsursuz nəticə!'), findsNothing);
    expect(
      find.text('2 səhvi düzəltdin. Bu məşq test balını və XP-ni dəyişmir.'),
      findsOneWidget,
    );
  });

  testWidgets('Server blank answers appear on narrow Result and Review screens',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    final result = QuizAttemptResult(
      quizId: 'inf_t1_q1',
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Say sistemləri',
      elapsed: const Duration(seconds: 65),
      serverCorrectCount: 1,
      serverWrongCount: 1,
      serverBlankCount: 1,
      serverScorePercent: 33,
      answers: [
        AnsweredQuestion(
          question: sampleQuestion('q1'),
          selectedOptionId: 'A',
          outcome: 'CORRECT',
        ),
        AnsweredQuestion(
          question: sampleQuestion('q2'),
          selectedOptionId: 'B',
          outcome: 'WRONG',
        ),
        AnsweredQuestion(
          question: sampleQuestion('q3'),
          selectedOptionId: '',
          outcome: 'BLANK',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: QuizResultScreen(
          result: result,
          subject: subject,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Boş'), findsOneWidget);
    expect(find.text('İzi ilə təkrar'), findsOneWidget);
    await tester.ensureVisible(find.text('İzi ilə təkrar'));
    await tester.tap(find.text('İzi ilə təkrar'));
    await tester.pumpAndSettle();

    expect(find.byType(QuizReviewScreen), findsOneWidget);
    expect(find.text('Səhv və boş (2)'), findsOneWidget);
    expect(find.text('Sual q2'), findsOneWidget);
    expect(find.text('Sual q3'), findsOneWidget);
  });

  testWidgets('ChunkyProgressBar dual-clipped label avoids duplicate semantics',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(20),
            child: ChunkyProgressBar(
              value: 0.5,
              height: 21,
              color: Color(0xFF49D7C6),
              label: '10 / 20',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10 / 20'), findsNWidgets(2));
    expect(find.bySemanticsLabel('10 / 20'), findsOneWidget);
  });

  testWidgets('Tapşırıqlar tab badge lights up when daily goal is ready',
      (tester) async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    await auth.updateDailyGoal(5);
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final rewards =
        LocalRewardRepository(store: store, auth: auth, catalog: catalog);
    await rewards.checkIn();
    await rewards.claim(null);

    final questions = await MockQuizRepository().getQuestions('inf_t1_q1');
    await progress.saveQuizResult(
      QuizAttemptResult(
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'Say sistemləri',
        attemptId: 'goal-badge-check',
        elapsed: const Duration(seconds: 30),
        answers: [
          for (final q in questions)
            AnsweredQuestion(question: q, selectedOptionId: q.correctOptionId),
        ],
      ),
    );

    await tester.pumpWidget(
      HazirolApp(
        dependencies: AppDependencies(
          rewards: rewards,
          authRepository: auth,
          catalogRepository: catalog,
          quizRepository: MockQuizRepository(),
          progressRepository: progress,
          themeController: ThemeController(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nav_badge_rewards')), findsAtLeastNWidgets(1));
  });
}
