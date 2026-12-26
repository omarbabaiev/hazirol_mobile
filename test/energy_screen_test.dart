import 'package:hazirol_mobile/features/energy/energy_charge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/onboarding/welcome_screen.dart';
import 'package:hazirol_mobile/features/profile/more_screens.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';

Future<AppDependencies> _buildDeps({
  bool signedIn = true,
  MemoryKeyValueStore? store,
}) async {
  final kv = store ?? MemoryKeyValueStore();
  final auth = MockAuthRepository(store: kv);
  if (signedIn) await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: kv, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final rewards = LocalRewardRepository(
    store: kv,
    auth: auth,
    catalog: catalog,
  );
  return AppDependencies(
    rewards: rewards,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: kv),
    highlightStore: kv,
  );
}

void main() {
  test('EnergyController recharges over time and claims daily +5 bonus',
      () async {
    var now = DateTime(2026, 12, 19, 12, 0);
    final store = MemoryKeyValueStore();
    final controller = EnergyController(store, now: () => now);
    addTearDown(controller.dispose);

    expect(controller.state.current, 6);
    expect(controller.state.max, 25);
    expect(controller.state.hasFreeClaim, isTrue);

    final gained = await controller.claimFree();
    expect(gained, 5);
    expect(controller.state.current, 11);
    expect(controller.state.hasFreeClaim, isFalse);

    // Second free claim on the same day returns 0.
    expect(await controller.claimFree(), 0);
    expect(controller.state.current, 11);

    // Two hours later -> +2 energy accrued.
    now = now.add(const Duration(hours: 2));
    controller.sync();
    expect(controller.state.current, 13);

    // Cross midnight while still below max -> free claim becomes available again.
    now = DateTime(2026, 12, 20, 0, 10);
    expect(controller.state.current, 23);
    expect(controller.state.hasFreeClaim, isTrue);
  });

  testWidgets('Top bar energy badge opens EnergyScreen and claims free +5',
      (tester) async {
    final deps = await _buildDeps();
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('theme_toggle_button')), findsNothing);
    expect(find.byKey(const Key('top_bar_energy_button')), findsOneWidget);
    expect(find.byKey(const Key('energy_notification_dot')), findsOneWidget);

    await tester.tap(find.byKey(const Key('top_bar_energy_button')));
    await tester.pumpAndSettle();

    expect(find.text('Enerji'), findsOneWidget);
    expect(find.text('YÜKLƏNİR'), findsOneWidget);
    expect(find.text('6 / 25'), findsOneWidget);
    expect(find.text('İZİ PLUS'), findsOneWidget);
    expect(find.text('Limitsiz enerji'), findsOneWidget);
    expect(find.text('Enerjini tam bərpa et'), findsOneWidget);
    expect(find.text('PULSUZ'), findsOneWidget);
    expect(find.byKey(const Key('energy_free_badge_dot')), findsOneWidget);

    await tester.tap(find.byKey(const Key('energy_free_card')));
    await tester.pumpAndSettle();

    expect(find.text('11 / 25'), findsOneWidget);
    expect(find.text('ALINDI'), findsOneWidget);
    expect(find.byKey(const Key('energy_free_badge_dot')), findsNothing);

    await tester.tap(find.byKey(const Key('energy_close_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('energy_notification_dot')), findsNothing);
  });

  testWidgets(
      'Daily gift shows the actual gain and continue returns to the quiz or map',
      (tester) async {
    final deps = await _buildDeps();
    await deps.energy.refillFull();
    await deps.energy.consume(1);
    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('top_bar_energy_button')));
    await tester.pumpAndSettle();

    final gift = find.byKey(const Key('energy_free_card'));
    expect(find.descendant(of: gift, matching: find.text('+1 enerji')),
        findsOneWidget);
    await tester.tap(gift);
    await tester.pumpAndSettle();

    expect(find.text('25 / 25'), findsOneWidget);
    expect(find.text('Testə hazırsan!'), findsOneWidget);
    expect(find.text('Sabah yenilənəcək'), findsOneWidget);
    expect(find.text('ALINDI'), findsOneWidget);
    await tester.tap(find.byKey(const Key('energy_refill_card')));
    await tester.pumpAndSettle();
    expect(find.text('60 almaz çatmır'), findsNothing);
    await tester.tap(find.byKey(const Key('energy_continue_button')));
    await tester.pumpAndSettle();
    expect(find.byType(EnergyScreen), findsNothing);
    expect(find.byKey(const Key('top_bar_energy_button')), findsOneWidget);
  });

  testWidgets('Diamond refill restores full energy when balance is sufficient',
      (tester) async {
    final deps = await _buildDeps();
    final rewards = deps.rewards as LocalRewardRepository;
    // Earn 60+ diamonds via daily + topic chests? Direct claim mock:
    // Use store seeding for deterministic 100 diamonds.
    final user = deps.authRepository.currentUser!;
    final day = DateTime.utc(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        ).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    await deps.profileStore.write('v3_rewards_${user.accountKey}', {
      'day': day,
      'streak': 3,
      'balance': 100,
      'dailyClaimed': false,
      'goalClaimed': false,
      'topics': <String>[],
      'repairedStreak': 0,
      'best': 3,
      'repairs': <int>[],
      'frozenDays': <int>[],
      'freezeCount': 0,
      'hintCount': 0,
    });
    await rewards.refreshDiamonds();

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: const EnergyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100'), findsOneWidget);
    expect(find.text('6 / 25'), findsOneWidget);

    await tester.tap(find.byKey(const Key('energy_refill_card')));
    await tester.pumpAndSettle();

    expect(find.text('25 / 25'), findsOneWidget);
    expect(find.text('TAM DOLUDUR'), findsOneWidget);
    expect(rewards.state.balance, 40);
  });

  testWidgets(
      'Low balance suggests a pack, supports cancellation and returns to energy',
      (tester) async {
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child:
            MaterialApp(theme: AppTheme.dark(), home: const EnergyScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('energy_refill_card')));
    await tester.pumpAndSettle();
    expect(find.text('60 almaz çatmır'), findsOneWidget);
    final buy = find.text('120 almaz al · 1.99 ₼');
    await tester.tap(buy);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ləğv et'));
    await tester.pumpAndSettle();
    expect(deps.rewards.state.balance, 0);
    await tester.tap(buy);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(deps.rewards.state.balance, 120);
    expect(find.text('Almaz balansın'), findsNothing);
    await tester.tap(find.byKey(const Key('energy_refill_card')));
    await tester.pumpAndSettle();
    expect(deps.rewards.state.balance, 60);
  });

  testWidgets(
      'Upcoming offers stay informative with large text and do not grant energy',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const EnergyScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    final initial = deps.energy.state.current;
    for (final (key, title) in const [
      ('energy_watch_ad_card', 'Reklam izlə · +5 enerji'),
      ('energy_super_card', 'İZİ Plus · Limitsiz enerji'),
    ]) {
      final card = find.byKey(Key(key));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      Navigator.of(tester.element(find.text(title))).pop();
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(deps.energy.state.current, initial);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('EnergyScreen fits 320px viewport at 1.5x text scale',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    final deps = await _buildDeps();
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: const EnergyScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'App stays locked to dark theme with no theme picker in Settings',
      (tester) async {
    final guestDeps = await _buildDeps(signedIn: false);
    expect(guestDeps.themeController.mode, ThemeMode.dark);

    await tester.pumpWidget(
      AppScope(
        dependencies: guestDeps,
        child: MaterialApp(theme: AppTheme.dark(), home: const WelcomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome_theme_toggle')), findsNothing);

    final deps = await _buildDeps(signedIn: true);
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const PreferencesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(deps.themeController.mode, ThemeMode.dark);
    await tester.tap(find.text('Parametrlər'));
    await tester.pumpAndSettle();
    expect(find.text('Avtomatik'), findsNothing);
    expect(find.text('İşıqlı'), findsNothing);
    expect(find.text('Tünd'), findsNothing);
    expect(find.byKey(const Key('theme_mode_light')), findsNothing);
    expect(find.byKey(const Key('theme_mode_dark')), findsNothing);
    expect(find.byKey(const Key('theme_mode_system')), findsNothing);

    await deps.themeController.setMode(ThemeMode.light);
    expect(deps.themeController.mode, ThemeMode.dark);
  });

  test(
      'EnergyController.consume decrements, clamps at zero, and restarts full timer',
      () async {
    var now = DateTime(2026, 12, 19, 12, 0);
    final store = MemoryKeyValueStore();
    final controller = EnergyController(store, now: () => now);
    addTearDown(controller.dispose);

    expect(await controller.consume(2), isTrue);
    expect(controller.state.current, 4);

    expect(await controller.consume(10), isTrue);
    expect(controller.state.current, 0);
    expect(controller.state.isEmpty, isTrue);

    expect(await controller.consume(1), isFalse);
    expect(controller.state.current, 0);

    await controller.refillFull();
    expect(controller.state.isFull, isTrue);

    now = now.add(const Duration(minutes: 30));
    expect(await controller.consume(1), isTrue);
    expect(controller.state.current, 24);
    expect(controller.state.lastRechargeAt.toUtc(), now.toUtc());
  });

  testWidgets(
      'Five correct answers grant energy and play charge before results',
      (tester) async {
    final deps = await _buildDeps();
    final subjects = await deps.catalogRepository.getSubjects();
    final subject = subjects.first;
    final topics = await deps.catalogRepository.getTopics(subject.id);
    final topic = topics.first;
    final quiz = topic.quizzes.first;
    final session = await deps.quizRepository.startSession(quiz.id);
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: QuizScreen(
            quizId: quiz.id,
            topicId: topic.id,
            subject: subject,
            quizTitle: quiz.title,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quiz_energy_button')), findsOneWidget);
    expect(deps.energy.state.current, 6);

    expect(session.questions.length, greaterThanOrEqualTo(5));
    for (var i = 0; i < 5; i++) {
      final option = find.text(session.questions[i].correctOptionId);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      await tester.tap(find.text('YOXLA'));
      await tester.pumpAndSettle();
      expect(deps.energy.state.current, i == 4 ? 12 : 6);
      await tester.tap(find.text(
          i + 1 == session.questions.length ? 'NƏTİCƏYƏ BAX' : 'DAVAM ET'));
      if (i == 4) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        expect(
            tester.widget<EnergyCharge>(find.byType(EnergyCharge)).amount, 6);
      }
      await tester.pumpAndSettle();
    }
    expect(deps.energy.state.current, 12);
    expect(await deps.energy.claimFree(), 5);
    expect(await deps.energy.grantStreakBonus(), 6);
    expect(await deps.energy.grantStreakBonus(), 2);
    expect(await deps.energy.grantStreakBonus(), 0);
  });

  testWidgets(
      'Wrong answer in regular quiz consumes 1 energy and updates quiz badge',
      (tester) async {
    final deps = await _buildDeps();
    final subjects = await deps.catalogRepository.getSubjects();
    final subject = subjects.first;
    final topics = await deps.catalogRepository.getTopics(subject.id);
    final topic = topics.first;
    final quiz = topic.quizzes.first;
    final session = await deps.quizRepository.startSession(quiz.id);
    final firstQuestion = session.questions.first;
    final wrongOption = firstQuestion.options
        .firstWhere((o) => o.id != firstQuestion.correctOptionId);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: QuizScreen(
            quizId: quiz.id,
            topicId: topic.id,
            subject: subject,
            quizTitle: quiz.title,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('quiz_energy_button')), findsOneWidget);
    expect(deps.energy.state.current, 6);

    await tester.ensureVisible(find.text(wrongOption.id));
    await tester.tap(find.text(wrongOption.id));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YOXLA'));
    await tester.pumpAndSettle();

    expect(deps.energy.state.current, 5);
    expect(
      find.descendant(
        of: find.byKey(const Key('quiz_energy_button')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Out-of-energy sheet blocks regular quiz until refilled, while practice stays free',
      (tester) async {
    final deps = await _buildDeps();
    await deps.energy.consume(25);
    expect(deps.energy.state.current, 0);

    bool? guardResult;
    bool? practiceResult;
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () async {
                      guardResult = await ensureEnergyToStart(context);
                    },
                    child: const Text('Start regular'),
                  ),
                  TextButton(
                    onPressed: () async {
                      practiceResult = await ensureEnergyToStart(
                        context,
                        isPractice: true,
                      );
                    },
                    child: const Text('Start practice'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Practice bypasses energy gate immediately.
    await tester.tap(find.text('Start practice'));
    await tester.pumpAndSettle();
    expect(practiceResult, isTrue);

    // Regular quiz opens out-of-energy sheet -> open Energy -> claim free +5.
    await tester.tap(find.text('Start regular'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('out_of_energy_sheet')), findsOneWidget);
    expect(find.text('Enerjin bitdi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('out_of_energy_open_button')));
    await tester.pumpAndSettle();
    expect(find.text('0 / 25'), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/izi_energy_empty.png')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('energy_free_card')));
    await tester.pumpAndSettle();
    expect(find.text('5 / 25'), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/izi_energy.png')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('energy_close_button')));
    await tester.pumpAndSettle();
    expect(guardResult, isTrue);
  });
}
