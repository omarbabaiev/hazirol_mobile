import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/features/leaderboard/leaderboard_screen.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

void main() {
  late _Storage store;
  late MockAuthRepository auth;
  late LocalProgressRepository progress;
  late DateTime now;
  late LocalRewardRepository rewards;

  LocalRewardRepository create() => LocalRewardRepository(
        store: store,
        auth: auth,
        catalog: MockCatalogRepository(progressRepository: progress),
        now: () => now,
      );

  setUp(() async {
    now = DateTime(2026, 12, 30, 23, 59);
    store = _Storage();
    auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    progress =
        LocalProgressRepository(store: store, auth: auth, now: () => now);
    rewards = create();
    await rewards.checkIn();
  });

  Future<QuizAttemptResult> attempt(String id,
      {int correct = 5, String quiz = 'inf_t1_q1'}) async {
    final questions = await MockQuizRepository().getQuestions(quiz);
    return QuizAttemptResult(
        quizId: quiz,
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'Say sistemləri',
        attemptId: id,
        elapsed: const Duration(seconds: 70),
        answers: [
          for (final (i, q) in questions.indexed)
            AnsweredQuestion(
                question: q,
                selectedOptionId: i < correct ? q.correctOptionId : 'wrong')
        ]);
  }

  testWidgets('Local ranking counts distinct attempts even below passing grade',
      (tester) async {
    progress.dispose();
    progress =
        LocalProgressRepository(store: store, auth: auth, now: () => now);
    rewards = create();
    await progress.saveQuizResult(await attempt('one', correct: 1));
    await progress.saveQuizResult(await attempt('repeat', correct: 2));
    final deps = AppDependencies(
        authRepository: auth,
        progressRepository: progress,
        catalogRepository: MockCatalogRepository(progressRepository: progress),
        quizRepository: MockQuizRepository(),
        rewards: rewards,
        themeController: ThemeController(store: store));
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(), home: const LeaderboardScreen())));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 350));
    }
    expect(find.text('1/2 fərqli testə cəhd etmisən'), findsOneWidget);
    expect(find.textContaining('1 fərqli testə cəhd et!', findRichText: true),
        findsOneWidget);
    await progress
        .saveQuizResult(await attempt('two', quiz: 'inf_t1_q2', correct: 1));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 350));
    }
    expect(find.byType(LeagueHeader), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
      'Local lesson clock pauses during loading and background, stops on completion',
      () async {
    final watch = Stopwatch();
    final controller = QuizController(
        quizId: 'inf_t1_q1',
        topicId: 'inf_t1',
        subjectId: 'sub_inf',
        quizTitle: 'Say sistemləri',
        stopwatch: watch,
        quizRepository: MockQuizRepository(),
        progressRepository: progress);
    addTearDown(controller.dispose);
    final loading = controller.load();
    controller.setForeground(false);
    await loading;
    expect(watch.isRunning, isFalse);
    controller.setForeground(true);
    expect(watch.isRunning, isTrue);
    controller.setForeground(false);
    final paused = watch.elapsed;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(watch.elapsed, paused);
    controller.setForeground(true);
    expect(watch.isRunning, isTrue);
    QuizAttemptResult? result;
    for (final question in controller.questions) {
      controller.selectOption(question.correctOptionId);
      controller.checkAnswer();
      result = await controller.nextQuestion();
    }
    controller.setForeground(false);
    controller.setForeground(true);
    expect(watch.isRunning, isFalse);
    expect(result!.elapsed, watch.elapsed);
  });

  testWidgets('An open ranking resets on Monday without losing league XP',
      (tester) async {
    now = DateTime(2027, 1, 3, 23, 59);
    progress.dispose();
    progress =
        LocalProgressRepository(store: store, auth: auth, now: () => now);
    rewards = create();
    await auth.awardLocalXp(250);
    await progress.saveQuizResult(await attempt('one'));
    await progress.saveQuizResult(await attempt('two', quiz: 'inf_t1_q2'));
    final deps = AppDependencies(
        authRepository: auth,
        progressRepository: progress,
        catalogRepository: MockCatalogRepository(progressRepository: progress),
        quizRepository: MockQuizRepository(),
        rewards: rewards,
        themeController: ThemeController(store: store));
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(), home: const LeaderboardScreen())));
    Future<void> expectRanking(int weeklyXp) async {
      await tester.pumpAndSettle();
      final name = find.text(auth.currentUser!.fullName);
      await tester.scrollUntilVisible(name, 300,
          scrollable: find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable)));
      await tester.pumpAndSettle();
      final row = find.ancestor(of: name, matching: find.byType(Row)).first;
      expect(find.descendant(of: row, matching: find.text('$weeklyXp XP')),
          findsOneWidget);
      expect(
          tester.widget<LeagueHeader>(find.byType(LeagueHeader)).active,
          League.gold);
    }

    await expectRanking(100);
    now = DateTime(2027, 1, 4);
    await rewards.checkIn();
    await expectRanking(0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('An existing wallet retains its balance and claim markers as diamonds',
      () async {
    final key = 'v3_rewards_${auth.currentUser!.accountKey}';
    await auth.updateDailyGoal(10);
    await store.write(key, {
      'day': rewards.state.day,
      'streak': 7,
      'dailyClaimed': true,
      'goalClaimed': true,
      'topics': ['sub_inf/inf_t2'],
      'balance': 85,
      'repairedStreak': 0
    });
    await rewards.checkIn();
    await auth.updateDailyGoal(30);
    final restored = create();
    expect(restored.state.balance, 85);
    expect(restored.state.goalFor(30), 10);
    expect(restored.state.longestStreak, 7);
    expect(await restored.claim(null), 0);
    expect(
        await restored.claimGoal(
            day: restored.state.day, dailySolved: () => 30),
        0);
    expect(restored.state.balance, 85);
  });

  test('Feed rewards are idempotent per question', () async {
    expect(await progress.claimFeedXp(), true);
    expect(await progress.claimFeedXp(), false);
    expect(await progress.claimFeedXp(questionId: 'other'), true);
    expect(progress.weeklyXp, 10);
  });

  test(
      'Mistake practice only retries missed IDs and leaves the ledger unchanged',
      () async {
    final initial = await attempt('full', correct: 3);
    await progress.saveQuizResult(initial);
    final missed = initial.mistakeIds;
    expect(missed, hasLength(2));
    final controller = QuizController(
        quizId: initial.quizId,
        topicId: initial.topicId,
        subjectId: initial.subjectId,
        quizTitle: initial.quizTitle,
        practiceIds: missed,
        quizRepository: MockQuizRepository(),
        progressRepository: progress);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.questions.map((q) => q.id), unorderedEquals(missed));
    QuizAttemptResult? result;
    for (final question in controller.questions) {
      controller.selectOption(question.correctOptionId);
      controller.checkAnswer();
      result = await controller.nextQuestion();
    }
    expect(result!.correctedCount(missed), 2);
    expect(progress.weeklyXp, 30);
    expect(progress.attemptCount, 1);
    expect(progress.getDailySolvedCount(), 5);
    expect(progress.getQuizProgress(initial.quizId)?.earnedStars, 1);
  });

  test('Failed write and concurrent retries produce one credit', () async {
    final result = await attempt('a');
    final start = auth.currentUser!.xpPoints;
    store.fail = true;
    await expectLater(progress.saveQuizResult(result), throwsStateError);
    expect(progress.attemptCount, 0);
    expect(progress.getDailySolvedCount(), 0);
    await Future.wait(
        [progress.saveQuizResult(result), progress.saveQuizResult(result)]);
    expect(progress.attemptCount, 1);
    expect(progress.getDailySolvedCount(), 5);
    expect(auth.currentUser!.xpPoints, start + 50);
    expect(progress.lastResult, 'Say sistemləri · 100%');
  });
  test('Next test remains open until passed, each correct question pays once',
      () async {
    final catalog = MockCatalogRepository(progressRepository: progress);
    final inf =
        (await catalog.getSubjects()).firstWhere((s) => s.code == 'INF');
    await progress.saveQuizResult(await attempt('a'));
    final first = (await catalog.getTopics(inf.id)).first;
    expect(first.progressLabel, '1/3 test keçildi');
    final second = first.nextQuiz!.id;
    await progress.saveQuizResult(await attempt('b', quiz: second, correct: 2));
    expect((await catalog.getTopics(inf.id)).first.nextQuiz!.id, second);
    await progress.saveQuizResult(await attempt('c', quiz: second, correct: 3));
    final updated = (await catalog.getTopics(inf.id)).first;
    expect(updated.isCompleted, false);
    expect(updated.nextQuiz!.id, 'inf_t1/lesson/0');
    expect(updated.quizzes, hasLength(3));
    expect(updated.quizzes.every((q) => !q.id.endsWith('/check')), isTrue);
    expect(updated.quizzes.last.isAccessible, true);
    expect(progress.weeklyXp, 80);
    expect(progress.gainFor('c'), 10);
  });
  test('Claimed goal stays fixed, repeats count and week resets separately',
      () async {
    await auth.updateDailyGoal(10);
    await progress.saveQuizResult(await attempt('a'));
    await progress.saveQuizResult(await attempt('b'));
    expect(progress.weeklyXp, 50);
    expect(progress.attemptCount, 2);
    expect(progress.getCompletedQuizzesCount(), 1);
    await rewards.claimGoal(
        day: rewards.state.day, dailySolved: progress.getDailySolvedCount);
    await auth.updateDailyGoal(30);
    expect(create().state.goalFor(30), 10);
    expect(await progress.claimFeedXp(), true);
    expect(await progress.claimFeedXp(), false);
    expect(progress.weeklyXp, 55);
    final xp = auth.currentUser!.xpPoints;
    now = DateTime(2026, 12, 31);
    expect(rewards.state.goalFor(30), 30);
    expect(progress.getDailySolvedCount(), 0);
    expect(progress.weeklyXp, 55);
    now = DateTime(2027, 1, 4);
    expect(progress.weeklyXp, 0);
    expect(auth.currentUser!.xpPoints, xp);
    await auth.logout();
    await auth.signInWithApple();
    expect(progress.feedRewarded, false);
    expect(progress.attemptCount, 0);
    expect(rewards.state.balance, 0);
  });
  test('Seven study days survive a gap and a single repair after restart',
      () async {
    for (var i = 0; i < 7; i++) {
      await progress.saveQuizResult(await attempt('day$i'));
      if (i < 2) await rewards.claim(null);
      now = now.add(const Duration(days: 1));
    }
    now = now.add(const Duration(days: 1));
    expect(rewards.state.longestStreak, 7);
    expect(rewards.state.streak, 0);
    await progress.saveQuizResult(await attempt('today'));
    final day = rewards.state.day;
    expect(
        await Future.wait([rewards.repair(day: day), rewards.repair(day: day)]),
        [true, false]);
    expect(create().state.balance, 0);
    expect(create().state.longestStreak, 9);
  });
}

class _Storage extends MemoryKeyValueStore {
  bool fail = false;
  @override
  Future<void> write(String key, dynamic value) async {
    if (fail) {
      fail = false;
      throw StateError('Full disk');
    }
    await super.write(key, value);
  }
}
