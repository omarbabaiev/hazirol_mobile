import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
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
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/feed/feed_question.dart';
import 'package:hazirol_mobile/features/quiz/result_reveal.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/rewards/rewards_screen.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_screen.dart';

class _FailAchievements extends MemoryKeyValueStore {
  int failures = 0;
  @override
  Future<void> write(String key, dynamic value) async {
    if (key.startsWith('achievements_v1_')) {
      failures++;
      throw StateError('Storage unavailable');
    }
    await super.write(key, value);
  }
}

class _FailAfterCommit extends MemoryKeyValueStore {
  int writes = 0;
  @override
  Future<void> write(String key, dynamic value) async {
    await super.write(key, value);
    if (++writes == 1) throw StateError('Commit acknowledgement lost');
  }
}

void main() {
  test('Local quiz retries without double counting corrections', () async {
    final storage = _FailAfterCommit();
    final achievements = AchievementStore(storage);
    addTearDown(achievements.dispose);
    await achievements.recordLocalQuiz('user', goalDay: 42, fixes: 2);
    expect(storage.writes, 2);
    expect(achievements.goalDays('user'), {42});
    expect(achievements.mistakesFixed('user'), 2);
  });

  const quizId = 'log_t1_q1';
  const topicId = 'log_t1';
  const subjectId = 'sub_log';
  final quizzes = MockQuizRepository();
  late List<Question> questions;
  late MemoryKeyValueStore store;
  late MockAuthRepository auth;
  late LocalProgressRepository progress;
  late MockCatalogRepository catalog;
  late LocalRewardRepository rewards;
  late DateTime now;

  void start() {
    progress = LocalProgressRepository(
      store: store,
      auth: auth,
      now: () => now,
      xpMultiplier: () => rewards.state.isXpBoostActive(now) ? 2 : 1,
    );
    catalog = MockCatalogRepository(progressRepository: progress);
    rewards = LocalRewardRepository(
        store: store, auth: auth, catalog: catalog, now: () => now);
    addTearDown(progress.dispose);
    addTearDown(rewards.dispose);
  }

  setUp(() async {
    now = DateTime(2026, 12, 28, 12);
    store = MemoryKeyValueStore();
    auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    questions = await quizzes.getQuestions(quizId);
  });

  void days(int n) => now = now.add(Duration(days: n));

  Future<void> collect(int count) async {
    for (var i = 0; i < count; i++) {
      if (i > 0) days(1);
      expect(await rewards.claim(null), 10);
    }
  }

  AnsweredQuestion answer(int i, {bool right = true, bool blank = false}) =>
      AnsweredQuestion(
          question: questions[i],
          selectedOptionId: right ? questions[i].correctOptionId : '',
          outcome: blank ? 'BLANK' : null);

  QuizAttemptResult attempt(String id, List<AnsweredQuestion> answers) =>
      QuizAttemptResult(
          quizId: quizId,
          topicId: topicId,
          subjectId: subjectId,
          quizTitle: 'Sıralar',
          attemptId: id,
          answers: answers,
          elapsed: Duration.zero);

  Future<void> review(List<AnsweredQuestion> answers) =>
      progress.recordReviewResults(
          subjectId: subjectId,
          topicId: topicId,
          quizId: quizId,
          answers: answers);

  Future<QuizController> load(
      {Set<String> ids = const {}, bool spaced = false}) async {
    final controller = QuizController(
        quizId: quizId,
        topicId: topicId,
        subjectId: subjectId,
        quizTitle: 'Sıralar',
        quizRepository: quizzes,
        progressRepository: progress,
        practiceIds: ids,
        isSpacedReview: spaced);
    addTearDown(controller.dispose);
    await controller.load();
    return controller;
  }

  void check(QuizController controller, bool correct) {
    final q = controller.currentQuestion!;
    controller.selectOption(correct
        ? q.correctOptionId
        : q.options.firstWhere((o) => o.id != q.correctOptionId).id);
    controller.checkAnswer();
  }

  group('Local learning and reward ledgers', () {
    setUp(start);

    test('Skip is a blank, gives no credit and returns in the retry queue',
        () async {
      final c = await load();
      c.skipQuestion();
      c.skipQuestion();
      expect(c.answers.single.isBlank, true);
      expect(c.canSkip, false);
      await c.nextQuestion();
      for (var i = 1; i < questions.length; i++) {
        check(c, true);
        await c.nextQuestion();
      }
      expect(c.isInRetryPhase, true);
      expect(c.currentQuestion!.id, questions.first.id);
      expect(c.canSkip, false);
      check(c, true);
      final result = (await c.nextQuestion())!;
      expect(result.blankCount, 1);
      expect(result.wrongCount, 0);
      expect(result.scorePercent, 80);
      expect(progress.getDailySolvedCount(), 4);
      expect(progress.weeklyXp, 40);
      expect(progress.remainingXp(quizId, questions.length), 10);
      days(1);
      expect(progress.remainingXp(quizId, questions.length), 50);
    });

    test('Question reports persist and stay with their owner', () async {
      final id = questions.first.id;
      await progress.reportQuestion(quizId, id, 'İzah yanlışdır');
      start();
      expect(progress.reportReason(quizId, id), 'İzah yanlışdır');
      await auth.logout();
      await auth.signInWithApple();
      expect(progress.reportReason(quizId, id), isNull);
    });
    test(
        'FIFO retries rotate misses and never rescore, inflate XP or advance boxes',
        () async {
      final c = await load();
      var last = 0.0;
      for (var i = 0; i < 5; i++) {
        check(c, i != 0 && i != 3);
        c.checkAnswer();
        expect(c.progress, inInclusiveRange(last, .99));
        last = c.progress;
        expect(c.isLastQuestion, false);
        expect(await c.nextQuestion(), isNull);
        expect(c.progress, closeTo(last, .00001));
      }
      expect(c.isInRetryPhase, true);
      expect(c.retryRemaining, 2);
      expect(progress.attemptCount, 0);
      expect(c.currentQuestion, questions[0]);
      check(c, false);
      expect(c.retryRemaining, 2);
      expect(c.progress, last);
      await c.nextQuestion();
      expect(c.currentQuestion, questions[3]);
      check(c, true);
      expect(c.retryRemaining, 1);
      expect(c.progress, greaterThan(last));
      await c.nextQuestion();
      expect(c.currentQuestion, questions[0]);
      check(c, false);
      expect(c.isLastQuestion, false);
      await c.nextQuestion();
      expect(c.selectedOptionId, isNull);
      check(c, true);
      expect(c.retryRemaining, 0);
      expect(c.progress, 1);
      expect(c.isLastQuestion, true);
      final result = (await c.nextQuestion())!;
      expect(result.totalCount, 5);
      expect(result.correctCount, 3);
      expect(result.wrongCount, 2);
      expect(result.scorePercent, 60);
      expect(result.earnedStars, 1);
      expect(result.longestCorrectRun, 2);
      expect(result.mistakeIds, {questions[0].id, questions[3].id});
      expect(result.answers.first.selectedOptionId,
          isNot(questions.first.correctOptionId));
      expect(progress.gainFor(result.attemptId), 30);
      expect(progress.getDailySolvedCount(), 5);
      days(1);
      expect(progress.dueQuestionIdsForQuiz(quizId), result.mistakeIds);
    });

    test('Mistake practice recycles but leaves progress and schedule alone',
        () async {
      final c = await load(ids: {questions.first.id});
      check(c, false);
      await c.nextQuestion();
      expect(c.isInRetryPhase, true);
      check(c, true);
      expect((await c.nextQuestion())!.correctCount, 0);
      expect(progress.attemptCount, 0);
      days(10);
      expect(progress.dueReviewCount, 0);
    });

    test('Goal and purchased boosts stack, expire and reconcile exactly once',
        () async {
      await collect(3);
      final initial = auth.currentUser!.xpPoints;
      expect(await rewards.purchase(ShopItem.xpBoost), true);
      expect(rewards.state.balance, 5);
      now = now.add(const Duration(minutes: 5));
      Future<int> claim() =>
          rewards.claimGoal(day: rewards.state.day, dailySolved: () => 200);
      expect(await Future.wait([claim(), claim()]), [10, 0]);
      start();
      expect(rewards.state.balance, 15);
      expect(rewards.state.xpBoostRemaining(now), const Duration(minutes: 25));
      final quiz = attempt('one', [answer(0), answer(1, right: false)]);
      await Future.wait(
          [progress.saveQuizResult(quiz), progress.saveQuizResult(quiz)]);
      expect(progress.gainFor('one'), 20);
      expect(progress.multiplierFor('one'), 2);
      expect(progress.multiplierFor('other'), 1);
      expect(await progress.claimFeedXp(), true);
      expect(await progress.claimFeedXp(), false);
      expect(progress.lastFeedGain, 10);
      expect(progress.weeklyXp, 30);
      now = now.add(const Duration(minutes: 25));
      expect(rewards.state.isXpBoostActive(now), false);
      expect(rewards.state.xpBoostRemaining(now), Duration.zero);
      await progress.saveQuizResult(quiz);
      expect(progress.multiplierFor('one'), 2);
      await progress.saveQuizResult(attempt('two', [answer(0), answer(1)]));
      expect(progress.gainFor('two'), 10);
      expect(progress.multiplierFor('two'), 1);
      await progress.claimFeedXp(questionId: 'another');
      await progress.reconcileXp();
      expect(progress.weeklyXp, 45);
      expect(auth.currentUser!.xpPoints, initial + 45);
      days(7);
      expect(progress.weeklyXp, 0);
      expect(auth.currentUser!.xpPoints, initial + 45);
      await rewards.claim(null);
      await rewards.purchase(ShopItem.xpBoost);
      expect(rewards.state.xpBoostRemaining(now), const Duration(minutes: 15));
    });

    test(
        'Retrying a failed profile write after expiry honors the original boosted entitlement',
        () async {
      final flakyAuth = _FailFirstAward(store: store);
      await flakyAuth.signInWithGoogle();
      final before = flakyAuth.currentUser!.xpPoints;
      var multiplier = 2;
      final local = LocalProgressRepository(
          store: store,
          auth: flakyAuth,
          now: () => now,
          xpMultiplier: () => multiplier);
      addTearDown(local.dispose);
      final result = attempt('recover', [answer(0)]);
      await expectLater(local.saveQuizResult(result), throwsStateError);
      expect(flakyAuth.currentUser!.xpPoints, before);
      multiplier = 1;
      await Future.wait(
          [local.saveQuizResult(result), local.saveQuizResult(result)]);
      expect(local.weeklyXp, 20);
      expect(local.multiplierFor('recover'), 2);
      expect(local.attemptCount, 1);
      expect(flakyAuth.currentUser!.xpPoints, before + 20);
      days(2);
      expect(local.getDueReviewItems().single.box, 1);
    });

    test('Nonpositive multipliers preserve normal quiz and feed credits',
        () async {
      final local = LocalProgressRepository(
          store: store, auth: auth, xpMultiplier: () => -4);
      addTearDown(local.dispose);
      await local.saveQuizResult(attempt('normal', [answer(0)]));
      await local.claimFeedXp();
      expect(local.weeklyXp, 15);
      expect(local.multiplierFor('normal'), 1);
    });

    test('A new freeze leaves yesterday repairable and protects the next gap',
        () async {
      await collect(5);
      final day0 = rewards.state.day;
      await progress.saveQuizResult(attempt('day0', [answer(0)]));
      days(2);
      await rewards.checkIn();
      expect(rewards.state.freezeCount, 0);
      expect(await rewards.purchase(ShopItem.streakFreeze), true);
      start();
      expect(rewards.state.balance, 20);
      expect(rewards.state.freezeCount, 1);
      expect(rewards.state.frozenDays, isNot(contains(day0 + 1)));
      expect(rewards.state.streak, 0);

      await progress.saveQuizResult(attempt('day2', [answer(0)]));
      expect(rewards.state.canRepair, true);
      expect(await rewards.repair(day: day0 + 2), true);
      expect(rewards.state.balance, 0);
      expect(rewards.state.freezeCount, 1);
      expect(rewards.state.streak, 3);

      days(2);
      await rewards.checkIn();
      expect(rewards.state.freezeCount, 0);
      expect(rewards.state.frozenDays, {day0 + 3});
      expect(rewards.state.streak, 4);
    });

    test('Freeze preview is pure and concurrent check-ins spend only once',
        () async {
      await collect(6);
      for (var i = 0; i < 2; i++) {
        expect(await rewards.purchase(ShopItem.streakFreeze), true);
      }
      await progress.saveQuizResult(attempt('before', [answer(0)]));
      days(2);
      final yesterday = rewards.state.day - 1;
      final key = 'v3_rewards_${auth.currentUser!.accountKey}';
      expect(rewards.state.streak, 2);
      expect(rewards.state.frozenDays, {yesterday});
      expect(store.read<Map>(key)!['freezeCount'], 2);
      expect(store.read<Map>(key)!['frozenDays'], isEmpty);
      await Future.wait([rewards.checkIn(), rewards.checkIn()]);
      expect(store.read<Map>(key)!['freezeCount'], 1);
      await progress.saveQuizResult(attempt('after', [answer(0)]));
      expect(rewards.state.streak, 3);
      expect(rewards.state.canRepair, false);
      days(2);
      await rewards.claim(null);
      start();
      expect(store.read<Map>(key)!['freezeCount'], 0);
      expect(rewards.state.frozenDays, {yesterday, yesterday + 2});
      expect(rewards.state.streak, 4);
      expect(rewards.state.practiceDays, isNot(contains(yesterday)));
      await progress.saveQuizResult(attempt('last', [answer(0)]));
      days(2);
      await rewards.claim(null);
      await progress.saveQuizResult(attempt('repair', [answer(0)]));
      expect(await rewards.repair(day: rewards.state.day), true);
      expect(rewards.state.balance, 0);
      expect(rewards.state.streak, 7);
      expect(rewards.state.frozenDays, hasLength(2));
    });

    test('Two freezes cover two missed days, including after restart',
        () async {
      await collect(6);
      await rewards.purchase(ShopItem.streakFreeze);
      await rewards.purchase(ShopItem.streakFreeze);
      await progress.saveQuizResult(attempt('before', [answer(0)]));
      final first = rewards.state.day;
      days(3);
      await Future.wait([rewards.checkIn(), rewards.checkIn()]);
      start();
      expect(rewards.state.frozenDays, {first + 1, first + 2});
      expect(rewards.state.freezeCount, 0);
      expect(rewards.state.streak, 3);
    });

    test('No freeze for consecutive practice or a gap of two days', () async {
      await collect(3);
      await rewards.purchase(ShopItem.streakFreeze);
      await progress.saveQuizResult(attempt('a', [answer(0)]));
      days(1);
      await progress.saveQuizResult(attempt('b', [answer(0)]));
      days(1);
      await rewards.checkIn();
      expect(rewards.state.freezeCount, 1);
      days(2);
      await rewards.checkIn();
      expect(rewards.state.streak, 0);
      expect(rewards.state.freezeCount, 1);
    });

    test(
        'Atomic purchases, hint consumption, legacy defaults and account isolation',
        () async {
      expect(rewards.state.xpBoostUntil, isNull);
      expect(rewards.state.hintCount, 0);
      expect(rewards.state.freezeCount, 0);
      expect(rewards.state.frozenDays, isEmpty);
      expect(await rewards.purchase(ShopItem.xpBoost), false);
      await collect(1);
      expect(
          await Future.wait([
            rewards.purchase(ShopItem.hint),
            rewards.purchase(ShopItem.hint)
          ]),
          [true, false]);
      expect(rewards.state.balance, 0);
      await progress.saveQuizResult(attempt('a', [answer(0)]));
      days(2);
      await auth.logout();
      await auth.signInWithApple();
      expect(rewards.state.hintCount, 0);
      expect(progress.dueReviewCount, 0);
      await auth.logout();
      await auth.signInWithGoogle();
      expect(rewards.state.hintCount, 1);
      expect(progress.dueReviewCount, 1);
      expect(await Future.wait([rewards.consumeHint(), rewards.consumeHint()]),
          [true, false]);
      start();
      expect(rewards.state.hintCount, 0);
    });

    test('Leitner intervals advance, cap and reset on a blank across restarts',
        () async {
      final original = attempt('once', [answer(0)]);
      await progress.saveQuizResult(original);
      await progress.saveQuizResult(original);
      for (final (box, interval) in [
        (1, 2),
        (2, 4),
        (3, 7),
        (4, 14),
        (4, 14)
      ]) {
        days(interval - 1);
        expect(progress.dueReviewCount, 0);
        days(1);
        expect(progress.getDueReviewItems().single.box, box);
        expect(progress.hasDueReviewForTopic(topicId), true);
        await review([answer(0)]);
      }
      await review([answer(0, blank: true)]);
      days(1);
      start();
      expect(progress.getDueReviewItems().single.box, 0);
      expect(progress.getQuizProgress(quizId)!.earnedStars, 3);
      expect(progress.attemptCount, 1);
      expect(progress.getDailySolvedCount(), 0);
    });

    test(
        'Oldest due and lowest box sort first, spaced retries use only first pass',
        () async {
      await progress.saveQuizResult(
          attempt('first', [answer(0), answer(1, right: false)]));
      days(1);
      await review([answer(2, right: false)]);
      days(1);
      expect(progress.getDueReviewItems().map((q) => q.questionId),
          [questions[1].id, questions[2].id, questions[0].id]);
      final c = await load(ids: {questions[0].id}, spaced: true);
      check(c, false);
      await c.nextQuestion();
      check(c, true);
      await c.nextQuestion();
      expect(progress.dueReviewCount, 2);
      days(1);
      expect(progress.getDueReviewItems().last.box, 0);
      expect(progress.getQuizProgress(quizId)!.bestScorePercent, 50);
      expect(progress.weeklyXp, 10);
      expect(progress.attemptCount, 1);
    });

    test('All lessons and free checks have nonempty hints', () async {
      var count = 0;
      for (final subject in await catalog.getSubjects()) {
        for (final topic in await catalog.getTopics(subject.id)) {
          for (final quiz in topic.quizzes) {
            count++;
            for (final question in await quizzes.getQuestions(quiz.id)) {
              expect(question.hint?.trim(), isNotNull);
              expect(question.hint!.trim(), isNotEmpty, reason: question.id);
            }
          }
        }
      }
      expect(count, 27);
    });
  });

  Future<void> show(WidgetTester tester, Widget screen,
      {KeyValueStore? profileStore}) async {
    final deps = AppDependencies(
      highlightStore: profileStore,
      authRepository: auth,
      progressRepository: progress,
      catalogRepository: catalog,
      quizRepository: quizzes,
      rewards: rewards,
      themeController: ThemeController(store: store),
    );
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: screen)));
    await tester.pumpAndSettle();
    if (screen is QuizScreen && screen.practiceIds.isEmpty) {
      await tester.tap(find.byKey(const Key('quiz_start_with_energy')));
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<QuizScreen> quizScreen({bool practice = false}) async => QuizScreen(
      quizId: quizId,
      topicId: topicId,
      subject:
          (await catalog.getSubjects()).firstWhere((s) => s.id == subjectId),
      quizTitle: 'Sıralar',
      practiceIds: practice ? {questions.first.id} : const {});

  testWidgets('Local result survives achievement write failures',
      (tester) async {
    await auth.updateDailyGoal(5);
    start();
    final failing = _FailAchievements();
    await show(tester, await quizScreen(), profileStore: failing);
    for (final q in questions) {
      await tap(tester, q.correctOptionId);
      await tap(tester, 'NÖVBƏTİ');
      await tap(tester, q == questions.last ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET');
    }
    expect(failing.failures, greaterThan(0));
    expect(find.byType(ResultReveal), findsOneWidget);
    expect(progress.attemptCount, 1);
    expect(progress.weeklyXp, 50);
    expect(tester.takeException(), isNull);
  });

  test('Local deletion clears persisted and cached follows and course history',
      () async {
    start();
    final deps = AppDependencies(
        authRepository: auth,
        catalogRepository: catalog,
        progressRepository: progress,
        quizRepository: quizzes,
        rewards: rewards,
        themeController: ThemeController(store: store),
        highlightStore: store);
    final user = auth.currentUser!;
    deps.followStatus(user.id, 'friend').value = true;
    await store.write('course_history_${user.id}', ['track_mag']);
    await store.write('profile.following.other', ['friend']);
    await store.write('course_history_other', ['track_mag']);
    expect(store.read<List>('profile.following.${user.id}'), ['friend']);
    await auth.deleteLocalAccount(user.accountKey);
    await auth.signInWithGoogle();
    expect(auth.currentUser!.id, user.id);
    expect(deps.followStatus(user.id, 'friend').value, isFalse);
    expect(store.read<List>('profile.following.${user.id}'), isNull);
    expect(store.read<List>('course_history_${user.id}'), isNull);
    expect(store.read<List>('profile.following.other'), ['friend']);
    expect(store.read<List>('course_history_other'), ['track_mag']);
  });

  testWidgets('Feed shows the boosted amount once for the same question',
      (tester) async {
    start();
    await rewards.claimGoal(day: rewards.state.day, dailySolved: () => 200);
    await show(tester,
        const Scaffold(body: SingleChildScrollView(child: FeedQuestion())));
    await tap(tester, '5');
    await tap(tester, 'Yoxla');
    expect(find.text('+10 XP'), findsOneWidget);
    await tap(tester, 'Yenidən həll et');
    await tap(tester, '5');
    await tap(tester, 'Yoxla');
    expect(find.text('+10 XP'), findsNothing);
    expect(progress.weeklyXp, 10);
  });

  testWidgets('Last wrong answer at one energy opens the free retry',
      (tester) async {
    start();
    await show(tester, await quizScreen());
    final energy = AppScope.of(tester.element(find.byType(QuizScreen))).energy;
    await energy.consume(energy.state.current - questions.length);
    for (final q in questions) {
      final wrong = q.correctOptionId == 'A' ? 'B' : 'A';
      await tap(tester, q == questions.last ? wrong : q.correctOptionId);
      await tap(tester, 'NÖVBƏTİ');
      await tap(tester, 'DAVAM ET');
    }
    expect(energy.state.current, 0);
    expect(find.text('Enerjin bitdi'), findsNothing);
    expect(find.text('Səhv təkrarı'), findsOneWidget);
    await tap(tester, questions.last.correctOptionId);
    await tap(tester, 'NÖVBƏTİ');
    expect(find.text('NƏTİCƏYƏ BAX'), findsOneWidget);
    expect(energy.state.current, 0);
  });

  testWidgets(
      'Quiz shows the hint under the prompt and a centered next action',
      (tester) async {
    start();
    await show(tester, await quizScreen());
    expect(find.byType(IziSpeechBubble), findsNothing);
    expect(find.text('Keç'), findsNothing);
    expect(find.text('İpucu (0)'), findsOneWidget);
    expect(tester.getCenter(find.text('NÖVBƏTİ')).dx,
        tester.getCenter(find.byType(QuizScreen)).dx);
    expect(tester.getBottomLeft(find.text('İpucu (0)')).dy,
        lessThan(tester.getTopLeft(find.text('A')).dy));
    await tap(tester, questions.first.correctOptionId);
    await tap(tester, 'NÖVBƏTİ');
    await tester.tap(find.byTooltip('Sualı bildir'));
    await tester.pumpAndSettle();
    await tap(tester, 'Sual aydın deyil');
    expect(
        progress.reportReason(quizId, questions.first.id), 'Sual aydın deyil');
    await tap(tester, 'DAVAM ET');
    expect(find.text('2/5'), findsOneWidget);
  });

  testWidgets('Quick purchase reveals once and keeps the same hint on a retry',
      (tester) async {
    start();
    await collect(1);
    await show(tester, await quizScreen(practice: true));
    await tap(tester, 'İpucu (0)');
    await tap(tester, 'Al · 10 almaz');
    expect(find.text(questions.first.hint!), findsOneWidget);
    expect(rewards.state.balance, 0);
    expect(rewards.state.hintCount, 0);
    await tap(tester, 'A');
    await tap(tester, 'NÖVBƏTİ');
    await tap(tester, 'DAVAM ET');
    expect(find.text('Səhv təkrarı'), findsOneWidget);
    expect(find.text(questions.first.hint!), findsOneWidget);
    expect(find.text('İpucu (0)'), findsNothing);
    await tap(tester, questions.first.correctOptionId);
    await tap(tester, 'NÖVBƏTİ');
    await tap(tester, 'NƏTİCƏYƏ BAX');
    expect(progress.attemptCount, 0);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets(
      'Owned hint is consumed once and zero balance gives earning guidance',
      (tester) async {
    start();
    await collect(1);
    await rewards.purchase(ShopItem.hint);
    await show(tester, await quizScreen());
    await tap(tester, 'İpucu (1)');
    expect(find.text(questions.first.hint!), findsOneWidget);
    await tap(tester, questions.first.correctOptionId);
    await tap(tester, 'NÖVBƏTİ');
    await tap(tester, 'DAVAM ET');
    await tap(tester, 'İpucu (0)');
    expect(find.textContaining('10 almaz çatmır'), findsOneWidget);
    expect(find.text('Al · 10 almaz'), findsNothing);
    expect(find.text(questions[1].hint!), findsNothing);
  });

  testWidgets('Shop hides the wardrobe but keeps inventory', (tester) async {
    start();
    await show(tester, const ShopScreen(), profileStore: store);
    expect(find.text('İnventar'), findsOneWidget);
    expect(find.text('İzinin geyimləri'), findsNothing);
  });

  testWidgets('Shop chest switches to free tasks after one claim',
      (tester) async {
    start();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await show(tester, const ShopScreen());
    expect(find.text('Sandığı aç').hitTestable(), findsOneWidget);
    await tap(tester, 'Sandığı aç');
    final press = await tester
        .startGesture(tester.getCenter(find.byKey(const Key('hold_chest'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await press.up();
    await tester.pumpAndSettle();
    expect(rewards.state.balance, rewards.amount(null));
    expect(find.text('Sandığı aç'), findsNothing);
    expect(find.text('Sandıq açıldı!'), findsOneWidget);
    await tap(tester, 'Almaz qazan');
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    expect(find.text('Gündəlik hədəf'), findsOneWidget);
    expect(find.text('Alındı'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(rewards.state.balance, rewards.amount(null));
  });

  testWidgets('Shop previews remaining diamonds and lets the learner cancel',
      (tester) async {
    start();
    await collect(7);
    await show(tester, const ShopScreen());
    await tap(tester, 'Seriya qoruması');
    expect(find.text('Alışdan sonra 40 almaz qalacaq'), findsOneWidget);
    await tester.tap(find.byTooltip('İmtina et'));
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 70);
    expect(rewards.state.freezeCount, 0);
    await tap(tester, 'Seriya qoruması');
    final buy = find.text('Al · 30 almaz');
    await tester.ensureVisible(buy);
    final position = tester.getCenter(buy);
    await tester.tap(buy);
    await tester.tapAt(position);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 40);
    expect(find.text('Ehtiyatda · 1'), findsOneWidget);
    expect(find.text('Mağaza'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Shop offers a repair only for an eligible streak',
      (tester) async {
    start();
    await collect(2);
    await progress.saveQuizResult(attempt('day0', [answer(0)]));
    days(2);
    await rewards.checkIn();
    await progress.saveQuizResult(attempt('day2', [answer(0)]));
    await show(tester, const ShopScreen());
    await tap(tester, 'Seriyanı bərpa et');
    await tap(tester, 'Bərpa et · 20 almaz');
    await tap(tester, 'Davam et');
    expect(find.text('Seriyanı bərpa et'), findsNothing);
    expect(rewards.state.balance, 0);
    expect(rewards.state.streak, 3);
  });

  testWidgets(
      'Shop purchases update inventory, balance and the live boost badge',
      (tester) async {
    start();
    now = DateTime.now().subtract(const Duration(days: 6));
    await collect(7);
    await show(tester, const ShopScreen());
    await tap(tester, 'Seriya qoruması');
    await tap(tester, 'Al · 30 almaz');
    expect(rewards.state.freezeCount, 1);
    await tap(tester, 'İpucu');
    await tap(tester, 'Al · 10 almaz');
    expect(rewards.state.hintCount, 1);
    await tap(tester, '2× XP Boost');
    await tap(tester, 'Al · 25 almaz');
    expect(rewards.state.balance, 5);
    expect(find.textContaining('2× XP · '), findsWidgets);
    await tap(tester, 'İpucu');
    expect(find.textContaining('5 almaz çatmır'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Rewards and quiz result show the goal boost and doubled quiz XP',
      (tester) async {
    start();
    now = DateTime.now();
    await rewards.claimGoal(day: rewards.state.day, dailySolved: () => 200);
    await show(tester, const RewardsScreen());
    expect(find.textContaining('2× XP · '), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await show(tester, await quizScreen());
    for (final q in questions) {
      await tap(tester, q.correctOptionId);
      await tap(tester, 'NÖVBƏTİ');
      await tap(tester, q == questions.last ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET');
    }
    for (var i = 0; i < 20 && find.text('NÖVBƏTİ').evaluate().isNotEmpty; i++) {
      await tap(tester, 'NÖVBƏTİ');
    }
    for (var i = 0; i < 20 && find.text('Növbəti').evaluate().isNotEmpty; i++) {
      await tap(tester, 'Növbəti');
    }
    await tester.tap(find.text('Keç'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('+100 XP'), findsOneWidget);
    expect(find.text('2×'), findsOneWidget);
    expect(progress.weeklyXp, 100);
  });

  testWidgets(
      'Home opens only due IDs for the earliest quiz and clears its card on completion',
      (tester) async {
    start();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 730);
    addTearDown(tester.view.reset);
    await progress.saveQuizResult(
        attempt('before', [answer(0, right: false), answer(1)]));
    days(1);
    await show(tester, const SubjectsScreen());
    expect(find.text('1 sual təkrar gözləyir'), findsOneWidget);
    await tap(tester, 'Təkrarla');
    final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
    expect(quiz.isSpacedReview, true);
    expect(quiz.practiceIds, {questions.first.id});
    expect(find.text('1/1'), findsOneWidget);
    await tap(tester, questions.first.correctOptionId);
    await tap(tester, 'NÖVBƏTİ');
    await tap(tester, 'NƏTİCƏYƏ BAX');
    expect(progress.dueReviewCount, 0);
    expect(progress.attemptCount, 1);
    expect(progress.weeklyXp, 10);
    expect(progress.getQuizProgress(quizId)!.earnedStars, 1);
    await tap(tester, 'Dərslərə qayıt');
    expect(find.text('Təkrar vaxtı'), findsNothing);
    expect(find.text('Say sistemləri'), findsOneWidget);
  });
}

class _FailFirstAward extends MockAuthRepository {
  _FailFirstAward({required super.store});
  bool _fail = true;

  @override
  Future<void> awardLocalXp(int delta) async {
    if (_fail) {
      _fail = false;
      throw StateError('Profile write failed');
    }
    await super.awardLocalXp(delta);
  }
}
