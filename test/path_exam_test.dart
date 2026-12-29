import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';

import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/data/mock/exam_ledger.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/exams/exams_screen.dart';
import 'package:hazirol_mobile/data/mock/exam_bank.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';

void main() {
  late AppDependencies deps;
  late LocalRewardRepository wallet;
  late DateTime now;
  Future<void> prepare() async {
    now = DateTime.utc(2026, 11, 2, 8);
    final kv = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: kv);
    await auth.signInWithGoogle();
    final progress =
        LocalProgressRepository(store: kv, auth: auth, now: () => now);
    final catalog = MockCatalogRepository(progressRepository: progress);
    wallet = LocalRewardRepository(
        store: kv, auth: auth, catalog: catalog, now: () => now);
    deps = AppDependencies(
        rewards: wallet,
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: MockQuizRepository(),
        progressRepository: progress,
        themeController: ThemeController(store: kv),
        highlightStore: kv);
    await wallet.checkIn();
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> solve(String id, {int correct = 10}) async {
    final questions = await deps.quizRepository.getQuestions(id);
    final topic = id.split('/').first.split('_').take(2).join('_');
    await deps.progressRepository.saveQuizResult(QuizAttemptResult(
        quizId: id,
        topicId: topic,
        subjectId: 'sub_inf',
        quizTitle: id,
        elapsed: Duration.zero,
        answers: [
          for (final (i, q) in questions.indexed)
            AnsweredQuestion(
                question: q,
                selectedOptionId: i < correct ? q.correctOptionId : 'wrong')
        ]));
  }

  Future<void> finish() async {
    for (final t in await deps.catalogRepository.getTopics('sub_inf')) {
      for (final q in t.quizzes) {
        await solve(q.id);
      }
    }
  }

  test(
      'Every node has three lessons without checks, exams contain new questions only',
      () async {
    await prepare();
    for (final subject in await deps.catalogRepository.getSubjects()) {
      final seen = <String>{};
      for (final t in await deps.catalogRepository.getTopics(subject.id)) {
        expect(t.quizzes.map((q) => q.questionCount), [5, 5, 5]);
        expect(t.quizzes.every((q) => !q.id.endsWith('/check')), isTrue);
        expect(t.quizzes.every((q) => q.isAccessible), isTrue);
        for (final q in t.quizzes) {
          for (final item in await deps.quizRepository.getQuestions(q.id)) {
            expect(seen.add(item.prompt), isTrue, reason: item.prompt);
          }
        }
      }
      var ledger = const ExamLedger();
      for (int i = 0; i < 4; i++) {
        final plan = ledger.offer(subject.id)!;
        expect(plan.items.length, 25);
        expect(plan.items.map((q) => q.topic).toSet(),
            ExamBank.sections(subject.id).toSet());
        for (final item in plan.items) {
          expect(seen.add(item.question.prompt), isTrue,
              reason: item.question.prompt);
          expect(item.question.options.map((o) => o.text).toSet().length, 5);
          expect(item.correct(item.question.correctOptionId), isTrue);
        }
        ledger = ledger.replace(ExamRun(plan, i, now, end: now));
      }
      expect(ledger.offer(subject.id), isNull);
    }
  });
  test('Completing all three lessons unlocks the next node without a check',
      () async {
    await prepare();
    final lessons =
        (await deps.catalogRepository.getTopics('sub_inf')).first.quizzes;
    expect(lessons, hasLength(3));
    await solve(lessons[0].id, correct: 5);
    await solve(lessons[1].id, correct: 5);
    expect(
        TopicsController.blocked(
            await deps.catalogRepository.getTopics('sub_inf'), 1),
        isTrue);
    await solve(lessons[2].id, correct: 2);
    expect(
        TopicsController.blocked(
            await deps.catalogRepository.getTopics('sub_inf'), 1),
        isTrue);
    await solve(lessons[2].id, correct: 3);
    final topics = await deps.catalogRepository.getTopics('sub_inf');
    expect(topics.first.isCompleted, isTrue);
    expect(TopicsController.blocked(topics, 1), isFalse);
  });
  test(
      'Debit is atomic, expired tests keep answers and the highest cup persists',
      () async {
    await prepare();
    await wallet.simulateCredit(DemoCredit.pouch);
    final plan = wallet.exams.offer('sub_inf')!;
    expect(await wallet.startExam(plan, price: 70), isNull);
    await finish();
    expect(await wallet.startExam(plan, price: 1), isNull);
    final runs = await Future.wait(
        List.generate(3, (_) => wallet.startExam(plan, price: 70)));
    expect(runs.map((r) => r!.id).toSet(), {1});
    expect(wallet.state.balance, 50);
    final xp = (deps.progressRepository as LocalProgressRepository).weeklyXp;
    for (int i = 0; i < 20; i++) {
      await wallet.saveExam(1,
          question: i, answer: plan.items[i].question.correctOptionId);
    }
    now = now.add(const Duration(minutes: 35));
    await wallet.checkIn();
    expect(wallet.exams.history.single.correct, 20);
    expect((await wallet.saveExam(1, question: 20, answer: 'B')).answers.length,
        20);
    expect(cupLabel(wallet.exams.best('sub_inf')), 'Qızıl kubok');
    expect(await wallet.startExam(plan, price: 50), isNull);
    final second =
        await wallet.startExam(wallet.exams.offer('sub_inf')!, price: 50);
    await wallet.saveExam(second!.id, finish: true);
    expect(wallet.state.balance, 0);
    expect(wallet.exams.best('sub_inf'), 20);
    expect((deps.progressRepository as LocalProgressRepository).weeklyXp, xp);
  });

  test(
      'Upgrading a saved path keeps existing stars and access, without granting paid eligibility',
      () async {
    final kv = MemoryKeyValueStore();
    final repo = LocalProgressRepository(store: kv);
    for (final id in ['inf_t1_q1', 'inf_t1_q2']) {
      final rows = await MockQuizRepository().getQuestions(id);
      await repo.saveQuizResult(QuizAttemptResult(
          quizId: id,
          topicId: 'inf_t1',
          subjectId: 'sub_inf',
          quizTitle: id,
          elapsed: Duration.zero,
          answers: [
            for (final q in rows)
              AnsweredQuestion(question: q, selectedOptionId: q.correctOptionId)
          ]));
    }
    final fresh = LocalProgressRepository(store: kv);
    final nodes = await MockCatalogRepository(progressRepository: fresh)
        .getTopics('sub_inf');
    expect(nodes.first.isCompleted, isFalse);
    final data = Map.of(kv.read<Map>('practice_v4')!)
      ..remove('legacyLessonPasses');
    await kv.write('practice_v4', data);
    final migrated = LocalProgressRepository(store: kv);
    final topics = await MockCatalogRepository(progressRepository: migrated)
        .getTopics('sub_inf');
    expect(topics.first.isCompleted, isTrue);
    expect(topics.first.earnedStars, 3);
    expect(TopicsController.blocked(topics, 1), isFalse);
  });

  testWidgets(
      'Locked cup explains the free prerequisite without moving the feed',
      (t) async {
    await prepare();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await deps.themeController.setMode(ThemeMode.dark);
    await t.pumpWidget(HazirolApp(dependencies: deps));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav_tab_feed')), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('cup/sub_inf')));
    expect(find.textContaining('Əvvəlcə bu bölmədəki bütün mövzuları'),
        findsOneWidget);
    expect(find.text('Almaz al'), findsNothing);
    await tap(t, find.text('Xəritəyə qayıt'));
    expect(wallet.exams.active, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('Topic picker hides Bilik yoxlaması and shows only lessons',
      (t) async {
    await prepare();
    await t.pumpWidget(HazirolApp(dependencies: deps));
    await t.pumpAndSettle();
    await tap(t, find.text('Say sistemləri'));
    await tap(t, find.byTooltip('Bütün testlər'));
    expect(find.text('Bilik yoxlaması'), findsNothing);
    expect(find.textContaining('Enerji sərf olunmur'), findsNothing);
    expect(find.text('İkilik və onluq sistem'), findsOneWidget);
    expect(find.text('Səkkizlik və onaltılıq sistem'), findsOneWidget);
    expect(find.text('Sistemlər arasında çevirmələr'), findsOneWidget);
    expect(find.text('0/3 test keçildi'), findsOneWidget);
  });
  testWidgets(
      'The existing cup opens the paid session and resumes it without a second debit',
      (t) async {
    await prepare();
    await finish();
    await wallet.simulateCredit(DemoCredit.pouch);
    await t.pumpWidget(HazirolApp(dependencies: deps));
    await t.pumpAndSettle();
    final cup = find.byKey(const ValueKey('cup/sub_inf'));
    await tap(t, cup);
    expect(wallet.state.balance, 120);
    await tap(t, find.text('Başla · 70 almaz'));
    expect(wallet.state.balance, 50);
    await tap(t, find.byType(TactileOptionCard).first);
    await tap(t, find.byTooltip('İşarələ'));
    await tap(t, find.byTooltip('Çıx'));
    await tap(t, find.text('Çıx'));
    expect(find.byKey(const Key('resume_unit_exam')), findsNothing);
    await tap(t, cup);
    await tap(t, find.textContaining('Davam et · İnformatika'));
    expect(find.byTooltip('İşarəni sil'), findsOneWidget);
    expect(wallet.state.balance, 50);
    now = now.add(const Duration(minutes: 35));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.text('Nəticə'), findsOneWidget);
    expect(wallet.exams.active, isNull);
  });
}
