import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/widgets/medal_art.dart';
import 'package:hazirol_mobile/features/profile/medal_detail_screen.dart';
import 'package:hazirol_mobile/features/profile/profile_achievements.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';

class _SlowStore extends MemoryKeyValueStore {
  @override
  Future<void> write(String key, dynamic value) async {
    await Future<void>.delayed(Duration.zero);
    await super.write(key, value);
  }
}

void main() {
  test('Concurrent achievement updates preserve all counters', () async {
    final achievements = AchievementStore(_SlowStore());
    await Future.wait([
      achievements.recordMistakeFixed('u', 2),
      achievements.recordChestOpened('u', 'daily_1'),
      achievements.recordDailyGoalReached('u', 1),
      achievements.recordMistakeFixed('u', 3),
    ]);
    expect(achievements.mistakesFixed('u'), 5);
    expect(achievements.chestsOpened('u'), {'daily_1'});
    expect(achievements.goalDays('u'), {1});
  });

  test('Medals require every goal and persist once per account', () async {
    final storage = MemoryKeyValueStore();
    final store = AchievementStore(storage);
    final empty = AchievementEvaluator.evaluate();
    expect(Medal.earned(empty, {}), isEmpty);
    final report =
        AchievementEvaluator.evaluate(fallbackTests: 1, fallbackStreak: 3);
    expect(Medal.earned(report, {}), {Medal.start});
    await Future.wait([
      store.awardMedals('a', ['start']),
      store.awardMedals('a', ['start', 'aim']),
      store.recordMistakeFixed('a', 1),
    ]);
    final restored = AchievementStore(storage);
    expect(restored.mistakesFixed('a'), 1);
    expect(Medal.earned(empty, restored.medals('a')), {Medal.start, Medal.aim});
    expect(restored.medals('b'), isEmpty);
  });

  testWidgets('Full-screen medals spin only when earned and return to the grid',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.35)),
            child: child!),
        home: const Scaffold(body: ProfileAchievements(tests: 1))));
    expect(find.text('Nailiyyətlər'), findsOneWidget);
    expect(find.text('1 / 12'), findsOneWidget);
    await tester.tap(find.text('Medallar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İzi ilə ilk addım'));
    await tester.pumpAndSettle();
    expect(find.byType(MedalDetailScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Qazanılıb'), findsOneWidget);
    final mascot = find.descendant(
        of: find.byType(SpinningMedal), matching: find.byType(Image));
    expect(mascot, findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Medalı fırlat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 725));
    // The reverse carries the goal symbol instead of a mirrored mascot.
    expect(mascot, findsNothing);
    expect(find.byType(SpinningMedal), findsOneWidget);
    await tester.pumpAndSettle();
    expect(mascot, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sərrast'));
    await tester.pumpAndSettle();
    expect(find.text('Bir testi 100% nəticə ilə bitir'), findsOneWidget);
    expect(find.text('Kilidlidir'), findsOneWidget);
    expect(find.text('0 / 1'), findsOneWidget);
    expect(find.byType(MedalDetailScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(SpinningMedal), findsNothing);
    expect(find.bySemanticsLabel('Medalı fırlat'), findsNothing);
    final locked = find.byType(MedalArt);
    expect(tester.widget<MedalArt>(locked).locked, isTrue);
    await tester.tap(locked);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('HazırOl əfsanəsi'), 280);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Medal detail respects reduced motion and scrolls to every goal',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(2)),
            child: child!),
        home: MedalDetailScreen(
            medal: Medal.legend,
            earned: true,
            report: AchievementEvaluator.evaluate())));
    await tester.pumpAndSettle();
    expect(find.byType(SpinningMedal), findsNothing);
    expect(find.bySemanticsLabel('Medalı fırlat'), findsNothing);
    expect(tester.widget<MedalArt>(find.byType(MedalArt)).locked, isFalse);
    final lastGoal = find.text(Medal.legend.goals.last.$3);
    await tester.ensureVisible(lastGoal);
    await tester.pumpAndSettle();
    expect(lastGoal.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final throughMore in [false, true]) {
    testWidgets(
        'Locked achievement opens practice from ${throughMore ? "More" : "Profile"}',
        (tester) async {
      final profile = AppDestination(
        id: 'profile',
        label: 'Profil',
        icon: Icons.person,
        activeIcon: Icons.person,
        builder: (_) => const Scaffold(body: ProfileAchievements()),
      );
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: AppShell(
          initialIndex: 1,
          destinations: [
            AppDestination(
                id: 'learn',
                label: 'Fənlər',
                icon: Icons.book,
                activeIcon: Icons.book,
                builder: (_) => const Text('Məşqlər')),
            if (throughMore)
              AppDestination(
                  id: 'other',
                  label: 'Digər',
                  icon: Icons.star,
                  activeIcon: Icons.star,
                  builder: (_) => const SizedBox.shrink())
            else
              profile,
          ],
          moreItems: [if (throughMore) profile],
        ),
      ));
      await tester.pumpAndSettle();
      if (throughMore) {
        await tester.tap(find.byTooltip('Daha çox'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Nailiyyətlər'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İlk test'));
      await tester.pumpAndSettle();
      final practice = find.text('Məşqə başla');
      await tester.ensureVisible(practice);
      await tester.pumpAndSettle();
      await tester.tap(practice);
      await tester.pumpAndSettle();
      expect(find.text('Məşqlər'), findsOneWidget);
    });
  }

  Question makeQuestion(String id) => Question(
        id: id,
        prompt: 'Sual $id',
        options: const [
          AnswerOption(id: 'A', text: 'Doğru'),
          AnswerOption(id: 'B', text: 'Yanlış'),
        ],
        correctOptionId: 'A',
        explanation: 'İzah $id',
      );

  QuizAttemptResult makeResult({
    required String quizId,
    required int correct,
    required int total,
    String subjectId = 'sub_inf',
    String topicId = 'inf_t1',
  }) {
    final answers = [
      for (var i = 0; i < total; i++)
        AnsweredQuestion(
          question: makeQuestion('${quizId}_$i'),
          selectedOptionId: i < correct ? 'A' : 'B',
        ),
    ];
    return QuizAttemptResult(
      attemptId: '${quizId}_${DateTime.now().microsecondsSinceEpoch}',
      quizId: quizId,
      topicId: topicId,
      subjectId: subjectId,
      quizTitle: 'Test $quizId',
      answers: answers,
      elapsed: const Duration(seconds: 25),
    );
  }

  group('AchievementCatalog & AchievementEvaluator', () {
    test('catalog defines 30 achievements with 3 strictly increasing tiers',
        () {
      expect(AchievementCatalog.all.length, 30);
      for (final spec in AchievementCatalog.all) {
        expect(spec.tiers.length, 3);
        expect(spec.tiers[0].target < spec.tiers[1].target, isTrue);
        expect(spec.tiers[1].target < spec.tiers[2].target, isTrue);
      }
    });

    test('evaluates quiz, star, perfection, topic, streak, XP, and store goals',
        () async {
      final store = MemoryKeyValueStore();
      final auth = MockAuthRepository(store: store);
      await auth.signInWithGoogle();
      final progress = LocalProgressRepository(store: store, auth: auth);
      final achStore = AchievementStore(store);
      final user = auth.currentUser!;

      // Save 1 imperfect attempt (<50%) -> unlocks tier 1 ("İlk test"), 0 stars.
      await progress.saveQuizResult(
        makeResult(quizId: 'q1', correct: 1, total: 5),
      );
      var report = AchievementEvaluator.evaluate(
        user: auth.currentUser,
        progress: progress,
        wallet: const RewardState(day: 100, streak: 3, longestStreak: 3),
        store: achStore,
        completedTopicsCount: 1,
      );
      expect(report.byId(AchievementId.quizExplorer).tier, 1);
      expect(report.byId(AchievementId.perfectionist).tier, 0);
      expect(report.byId(AchievementId.topicConqueror).tier, 1);
      expect(report.byId(AchievementId.streakKeeper).tier, 1);

      // Save 5 passing quizzes (all 100% -> 5 * 3 = 15 stars).
      for (var i = 1; i <= 5; i++) {
        await progress.saveQuizResult(
          makeResult(
            quizId: 'p_$i',
            correct: 5,
            total: 5,
          ),
        );
      }
      await achStore.recordDailyGoalReached(user.accountKey, 100);
      await achStore.recordDailyGoalReached(user.accountKey, 100); // deduped
      await achStore.recordMistakeFixed(user.accountKey, 5);
      await achStore.recordChestOpened(user.accountKey, 'daily_100');
      await achStore.recordChestOpened(user.accountKey, 'daily_100'); // deduped

      await auth.awardLocalXp(1000);
      final after = AchievementEvaluator.evaluate(
        user: auth.currentUser,
        progress: progress,
        wallet: const RewardState(
          day: 100,
          streak: 7,
          longestStreak: 7,
          topicClaims: {'sub_inf/inf_t2'},
        ),
        store: achStore,
        completedTopicsCount: 4,
      );

      expect(after.byId(AchievementId.quizExplorer).tier, 2);
      expect(after.byId(AchievementId.perfectionist).tier, 2);
      expect(after.byId(AchievementId.starCollector).tier, 2);
      expect(after.byId(AchievementId.topicConqueror).tier, 2);
      expect(after.byId(AchievementId.streakKeeper).tier, 2);
      expect(after.byId(AchievementId.leagueClimber).tier, 2);
      expect(after.byId(AchievementId.dailyDisciplined).tier, 1);
      expect(after.byId(AchievementId.mistakeFixer).tier, 2);
      expect(after.byId(AchievementId.chestHunter).tier, 1);

      final unlocked = AchievementEvaluator.diffUnlocked(report, after);
      expect(unlocked.length, greaterThanOrEqualTo(6));
    });

    test('daily badges, goal streak and chest pairs use independent counts',
        () async {
      final store = MemoryKeyValueStore();
      final auth = MockAuthRepository(store: store);
      await auth.signInWithGoogle();
      final progress = LocalProgressRepository(store: store, auth: auth);
      final achievements = AchievementStore(store);
      final key = auth.currentUser!.accountKey;
      for (final day in [1, 3, 4]) {
        await achievements.recordDailyGoalReached(key, day);
        await achievements.recordChestOpened(key, 'daily_$day');
        if (day != 3) await achievements.recordChestOpened(key, 'goal_$day');
      }
      for (final id in ['a', 'b', 'a', 'c', 'b', 'd']) {
        await progress.saveQuizResult(
            makeResult(quizId: id, correct: 10, total: 10, topicId: id));
      }
      final report = AchievementEvaluator.evaluate(
          user: auth.currentUser, progress: progress, store: achievements);
      int value(AchievementId id) => report.byId(id).value;
      expect(value(AchievementId.goalRun), 2);
      expect(value(AchievementId.doubleChest), 2);
      expect(value(AchievementId.answered), 60);
      expect(value(AchievementId.correct), 60);
      expect(value(AchievementId.triple), 6);
      expect(value(AchievementId.flawless), 6);
      expect(value(AchievementId.topics), 4);
      expect(value(AchievementId.variety), 4);
      expect(value(AchievementId.mastery), 4);
      expect(value(AchievementId.comeback), 2);
      expect(value(AchievementId.days), 1);
      expect(value(AchievementId.wisdom), 60);
      expect(value(AchievementId.weekCorrect), 60);
      expect(value(AchievementId.weekDays), 1);
      expect(value(AchievementId.weekStars), 18);
      expect(value(AchievementId.weekPerfect), 6);
      expect(value(AchievementId.weekTopics), 4);
      expect(value(AchievementId.weekImproved), 0);
      expect(value(AchievementId.strongDays), 1);
      expect(report.totalTiers, 90);
    });

    test('AchievementStore isolates counters by accountKey', () async {
      final store = MemoryKeyValueStore();
      final achStore = AchievementStore(store);
      await achStore.recordMistakeFixed('acc_a', 6);
      await achStore.recordDailyGoalReached('acc_a', 200);
      await achStore.recordChestOpened('acc_a', 'daily_200');

      expect(achStore.mistakesFixed('acc_a'), 6);
      expect(achStore.mistakesFixed('acc_b'), 0);
      expect(achStore.goalDays('acc_a'), {200});
      expect(achStore.goalDays('acc_b'), isEmpty);
      expect(achStore.chestsOpened('acc_a'), {'daily_200'});
      expect(achStore.chestsOpened('acc_b'), isEmpty);
    });
  });

  group('Achievements UI & Quiz Integration', () {
    Future<AppDependencies> createDeps({bool signIn = true}) async {
      final store = MemoryKeyValueStore();
      final auth = MockAuthRepository(store: store);
      if (signIn) {
        await auth.signInWithGoogle();
      }
      final progress = LocalProgressRepository(store: store, auth: auth);
      final catalog = MockCatalogRepository(progressRepository: progress);
      return AppDependencies(
        rewards:
            LocalRewardRepository(store: store, auth: auth, catalog: catalog),
        authRepository: auth,
        catalogRepository: catalog,
        quizRepository: MockQuizRepository(),
        progressRepository: progress,
        themeController: ThemeController(store: store),
        highlightStore: store,
      );
    }

    testWidgets(
        'Grid renders in narrow 320px dark mode with large text scale without overflow, filters & opens full-screen details',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      final deps = await createDeps();
      await deps.progressRepository.saveQuizResult(
        makeResult(quizId: 'inf_t1_q1', correct: 5, total: 5),
      );

      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: ProfileAchievements(expanded: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Şəxsi rekordlar'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('İlk test'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('İlk test'), findsOneWidget);
      expect(find.text('Qüsursuz zəka'), findsOneWidget);

      // Filter unlocked vs locked
      await tester.scrollUntilVisible(
        find.text('Açıq'),
        -180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Açıq'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('İlk test'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('İlk test'), findsOneWidget);
      expect(find.text('Xəzinə ovçusu'), findsNothing);

      // Earned badges open in the same full-screen viewer as medals.
      await tester.tap(find.text('İlk test'));
      await tester.pumpAndSettle();
      expect(find.text('Nəticəni paylaş'), findsOneWidget);
      expect(find.text('Səviyyə 1 · Bürünc'), findsOneWidget);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Növbəti hədəf'), findsOneWidget);
      expect(find.byType(SpinningMedal), findsOneWidget);
      await tester.tap(find.byType(SpinningMedal));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 725));
      expect(
          find.descendant(
              of: find.byType(SpinningMedal), matching: find.byType(Image)),
          findsOneWidget);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Switch to locked filter and open a locked badge
      await tester.scrollUntilVisible(
        find.text('Kilidli'),
        -180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kilidli'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Xəzinə ovçusu'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Xəzinə ovçusu'), findsOneWidget);
      await tester.tap(find.text('Xəzinə ovçusu'));
      await tester.pumpAndSettle();
      expect(find.text('Məşqə başla'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(SpinningMedal), findsNothing);
      expect(tester.widget<MedalArt>(find.byType(MedalArt)).locked, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('İlk test'), findsNothing);
    });

    testWidgets(
        'Preview card renders 4 badges on narrow screen and navigates to grid',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      final deps = await createDeps();
      await deps.progressRepository.saveQuizResult(
        makeResult(quizId: 'inf_t1_q1', correct: 5, total: 5),
      );

      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(20),
                child: ProfileAchievements(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Şəxsi rekordlar'), findsOneWidget);
      expect(find.text('Medallar'), findsOneWidget);
      expect(find.text('Nailiyyətlər'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Şəxsi rekordlar')).dy,
        lessThan(tester.getTopLeft(find.text('Medallar')).dy),
      );
      expect(find.text('2 / 30'), findsOneWidget);

      final icons = find.byType(MedalArt);
      expect(icons, findsNWidgets(6));
      for (var i = 0; i < 3; i++) {
        final medal = tester.getRect(icons.at(i));
        final achievement = tester.getRect(icons.at(i + 3));
        expect(achievement.size, medal.size);
        expect(achievement.center.dx, medal.center.dx);
      }

      await tester.tap(find.text('Nailiyyətlər'));
      await tester.pumpAndSettle();
      expect(find.text('Kolleksiyam'), findsOneWidget);
      expect(find.text('2 / 30'), findsOneWidget);
      expect(find.text('2 / 90 pillə'), findsOneWidget);
      expect(find.text('Şəxsi rekordlar'), findsNothing);
    });

    testWidgets(
        'Completing a 100% quiz unlocks İlk test and Qüsursuz zəka on QuizResultScreen',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 900);
      addTearDown(tester.view.reset);

      final deps = await createDeps();
      const subject = Subject(
        id: 'sub_log',
        code: 'LOG',
        name: 'Məntiq',
        description: 'Məntiq',
        accentKey: 'logic',
        iconKey: 'shapes',
        ordinal: 1,
        topicCount: 3,
        completedTopics: 0,
        earnedStars: 0,
        maxStars: 9,
      );

      final questions = await deps.quizRepository.getQuestions('log_t1_q1');
      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: QuizScreen(
              quizId: 'log_t1_q1',
              topicId: 'log_t1',
              subject: subject,
              quizTitle: 'Ardıcıllıqlar',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quiz_start_with_energy')));
      await tester.pumpAndSettle();

      const channel = MethodChannel('hazirol/sounds');
      final messenger = tester.binding.defaultBinaryMessenger;
      final sounds = <String>[];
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

      for (final q in questions) {
        final correctText =
            q.options.firstWhere((o) => o.id == q.correctOptionId).text;
        await tester.ensureVisible(find.text(correctText));
        await tester.tap(find.text(correctText));
        await tester.pump();
        await tester.ensureVisible(find.text('NÖVBƏTİ'));
        await tester.tap(find.text('NÖVBƏTİ'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        final continueLabel = q == questions.last ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET';
        await tester.ensureVisible(find.text(continueLabel));
        await tester.tap(find.text(continueLabel));
        if (q == questions.last) {
          // Step frames so ResultCues observes each counter cue threshold.
          for (var i = 0; i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          await tester.pumpAndSettle();
        } else {
          await tester.pumpAndSettle();
        }
      }

      expect(find.text('1 günlük seriya'), findsOneWidget);
      // Complete the result pages and achievement sequence.
      expect(find.text('NÖVBƏTİ'), findsOneWidget);
      for (var i = 0;
          i < 20 && find.text('NÖVBƏTİ').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('NÖVBƏTİ'));
        await tester.pumpAndSettle();
      }
      for (var i = 0;
          i < 20 && find.text('Növbəti').evaluate().isNotEmpty;
          i++) {
        await tester.tap(find.text('Növbəti'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Keç'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(milliseconds: 1500));
      expect(
          sounds,
          containsAllInOrder([
            Sfx.lessonPerfect.path,
            Sfx.xpCount.path,
            Sfx.xpGain.path,
            Sfx.star2.path,
            Sfx.star3.path,
          ]));
      // Dismissing returns to QuizResultScreen with no manual "İzlə" button.
      expect(find.byType(QuizResultScreen), findsOneWidget);
      expect(find.text('İzi ilə ilk addım'), findsOneWidget);
      expect(find.text('Sərrast'), findsOneWidget);
      expect(find.text('2 YENİ NAİLİYYƏT AÇILDI!'), findsOneWidget);
      expect(find.text('İzlə'), findsNothing);
      await tester.ensureVisible(find.text('İlk test'));
      expect(find.text('İlk test'), findsOneWidget);
      expect(find.text('Qüsursuz zəka'), findsOneWidget);
      expect(find.text('Mövzu fatehi'), findsNothing);
    });

    testWidgets(
        'Standard 390x844 light mode renders 3x10 medal grid and chest open unlocks chestHunter',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final deps = await createDeps();
      final user = deps.authRepository.currentUser!;
      await deps.achievements.recordChestOpened(user.accountKey, 'daily_1');
      await deps.achievements.recordMistakeFixed(user.accountKey, 2);

      await tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const ProfileAchievements(expanded: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('2 / 30'), findsOneWidget);
      final art = find.byType(MedalArt);
      expect(art, findsNWidgets(30));
      expect(tester.getTopLeft(art.first).dy, tester.getTopLeft(art.at(2)).dy);
      expect(tester.getTopLeft(art.at(3)).dy,
          greaterThan(tester.getTopLeft(art.first).dy));
      expect(find.text('Şəxsi rekordlar'), findsNothing);
      await tester.tap(find.text('Hədəfə yaxın'));
      await tester.pumpAndSettle();
      expect(find.text('İlk test'), findsNothing);
      expect(find.text('Səhv düzəldən'), findsOneWidget);
      await tester.tap(find.text('Hamısı'));
      await tester.pumpAndSettle();

      // Verify all achievement titles are present
      await tester.scrollUntilVisible(
        find.text('Xəzinə ovçusu'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      for (final spec in AchievementCatalog.all) {
        expect(find.text(spec.title), findsOneWidget);
      }
    });
  });
}
