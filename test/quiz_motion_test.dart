import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/quiz/widgets/quiz_motion.dart';

Future<AppDependencies> _deps() async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  return AppDependencies(
    rewards: LocalRewardRepository(store: store, auth: auth, catalog: catalog),
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
  );
}

void main() {
  testWidgets(
      'only a checked perfect finish fires the strike and skippable intro',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = await _deps();
    final subject = (await deps.catalogRepository.getSubjects())
        .firstWhere((s) => s.id == 'sub_inf');
    final questions = await deps.quizRepository.getQuestions('inf_t1_q1');
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(useGoogleFonts: false),
        home: QuizScreen(
            quizId: 'inf_t1_q1',
            topicId: 'inf_t1',
            subject: subject,
            quizTitle: 'İkilik və onluq sistem'),
      ),
    ));
    await tester.pumpAndSettle();
    for (final q in questions) {
      final last = q == questions.last;
      await tester.tap(find.text(q.correctOptionId));
      await tester.pumpAndSettle();
      expect(find.byType(PerfectStrike), findsNothing);
      await tester.tap(find.text('Yoxla'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      expect(find.byType(AnswerShine), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 280));
      expect(find.byType(PerfectStrike), last ? findsOneWidget : findsNothing);
      expect(find.text('QÜSURSUZ'), last ? findsOneWidget : findsNothing);
      await tester.pump(const Duration(milliseconds: 340));
      await tester.tap(find.text(last ? 'Nəticəyə bax' : 'Davam et'));
      if (!last) await tester.pumpAndSettle();
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(QuizFinishIntro), findsOneWidget);
    await tester.tap(find.byType(QuizFinishIntro));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.byType(StatReveal), findsNWidgets(3));
    expect(find.byType(QuizFinishIntro), findsNothing);
  });

  testWidgets('server totals, reduced motion and rounded percentages',
      (tester) async {
    final deps = await _deps();
    final subject = (await deps.catalogRepository.getSubjects()).first;
    Future<void> show({required int blank, required bool reduce}) async {
      await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: QuizResultScreen(
              key: ValueKey((blank, reduce)),
              subject: subject,
              result: QuizAttemptResult(
                quizId: 'q',
                topicId: 't',
                subjectId: subject.id,
                quizTitle: 'Sınaq',
                elapsed: const Duration(seconds: 89),
                answers: const [],
                serverCorrectCount: 250,
                serverWrongCount: 0,
                serverBlankCount: blank,
                serverScorePercent: 100,
              ),
            ),
          ),
        ),
      ));
    }

    await show(blank: 1, reduce: false);
    expect(find.byType(QuizFinishIntro), findsNothing);
    await show(blank: 0, reduce: false);
    expect(find.byType(QuizFinishIntro), findsOneWidget);
    expect(find.text('QÜSURSUZ'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 420));
    await tester.pump(const Duration(milliseconds: 1330));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 210));
    expect(find.byType(QuizFinishIntro), findsNothing);
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('250'), findsOneWidget);
    expect(find.text('1 dəq 29 san'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1020));
    expect(find.text('1 dəq 29 san'), findsOneWidget);
    await show(blank: 0, reduce: true);
    expect(find.byType(QuizFinishIntro), findsNothing);
    expect(find.text('1 dəq 29 san'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
