import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
// The fake implements the platform contract used by the purchase plugin.
// ignore: depend_on_referenced_packages
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/energy/energy_charge.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/features/energy/pro_plans.dart';
import 'package:hazirol_mobile/features/energy/quiz_energy_options.dart';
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
  DateTime Function()? energyClock,
  MemoryKeyValueStore? store,
  ApiExtrasRepository? extras,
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
    energyController: EnergyController(kv, auth: auth, now: energyClock),
    extrasRepository: extras,
  );
}

Future<void> _seedDiamonds(AppDependencies deps) async {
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
  await deps.rewards.refreshDiamonds();
}

class _PurchaseStore extends InAppPurchasePlatform {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <PurchaseDetails>[];
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completed.add(purchase);
  }
}

class _PurchaseBackend implements ApiExtrasRepository {
  bool verify = false;
  int attempts = 0;
  @override
  Future<Map<String, dynamic>?> fetchStorefront() async => {
        'subscriptions': [
          {
            'code': 'FULL_YEARLY',
            'current': true,
            'storeProductIds': {'GOOGLE': 'yearly'}
          }
        ]
      };
  @override
  Future<bool> verifyProPurchase(
      {required String store,
      required String productId,
      required String token}) async {
    attempts++;
    return verify;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('late PRO purchase stays pending until backend verification succeeds',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final platform = _PurchaseStore();
    InAppPurchasePlatform.instance = platform;
    final backend = _PurchaseBackend();
    final deps = await _buildDeps(extras: backend);
    final coordinator = deps.proPurchases;
    coordinator.start();
    final purchase = PurchaseDetails(
      purchaseID: 'purchase',
      productID: 'yearly',
      transactionDate: null,
      status: PurchaseStatus.restored,
      verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: 'token',
          source: 'google_play'),
    )..pendingCompletePurchase = true;
    platform.updates.add([purchase]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(backend.attempts, greaterThan(0));
    expect(platform.completed, isEmpty);
    backend.verify = true;
    await coordinator.retry();
    expect(platform.completed, [purchase]);
    coordinator.dispose();
    await platform.updates.close();
    debugDefaultTargetPlatformOverride = null;
  });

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
    expect(find.text('İZİ PLUS'), findsNothing);
    expect(find.text('Limitsiz enerji'), findsNothing);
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
    await _seedDiamonds(deps);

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
      'Low balance opens free rewards and lets the learner opt into demo packs',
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
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    await tester.tap(find.text('Almaz al'));
    await tester.pumpAndSettle();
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

  testWidgets('Only usable offers are displayed with large text',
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
    expect(find.byKey(const Key('energy_watch_ad_card')), findsNothing);
    expect(find.byKey(const Key('energy_super_card')), findsNothing);
    expect(find.byKey(const Key('energy_refill_card')), findsOneWidget);
    expect(deps.energy.state.current, initial);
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

  testWidgets('App stays locked to dark theme with no theme picker in Settings',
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

  test('PRO includes only available full plans for the selected store', () {
    final catalog = {
      'subscriptions': [
        {
          'code': 'FULL_MONTHLY',
          'storeProductIds': {'APPLE': 'a', 'GOOGLE': 'g'}
        },
        {
          'code': 'FULL_YEARLY',
          'current': true,
          'storeProductIds': {'APPLE': 'y'}
        },
        {
          'code': 'SINGLE_SUBJECT_MONTHLY',
          'storeProductIds': {'APPLE': 's'}
        },
      ]
    };
    expect(proProducts(catalog, 'APPLE'), {'a': 'Aylıq'});
    expect(proProducts(catalog, 'APPLE', includeCurrent: true),
        {'a': 'Aylıq', 'y': 'İllik'});
    expect(proProducts(catalog, 'GOOGLE'), {'g': 'Aylıq'});
  });

  test('Demo rewards persist and reset daily separately from the free claim',
      () async {
    var now = DateTime(2026, 12, 19, 12);
    final store = MemoryKeyValueStore();
    final energy = EnergyController(store, now: () => now);
    addTearDown(energy.dispose);
    for (var i = 0; i < 3; i++) {
      expect(await energy.claimAdReward('ad-$i'), isTrue);
    }
    expect(energy.state.current, 21);
    await energy.consume(1);
    expect(await energy.claimAdReward('extra'), isFalse);
    expect(energy.state.current, 20);
    expect(energy.state.hasFreeClaim, isTrue);
    now = now.add(const Duration(days: 1));
    expect(energy.state.adsRemainingToday, 3);
  });

  testWidgets('Quiz refill spends diamonds once on a small screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final deps = await _buildDeps();
    await _seedDiamonds(deps);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Builder(
                builder: (ctx) => Scaffold(
                    body: TextButton(
                        onPressed: () => showLowEnergySheet(ctx),
                        child: const Text('Aç')))))));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('energy_offer_refill')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('60 ALMAZLA BƏRPA ET'));
    await tester.pumpAndSettle();
    expect(deps.energy.state.isFull, isTrue);
    expect(deps.rewards.state.balance, 40);
    expect(find.byKey(const Key('quiz_start_with_energy')), findsNothing);
  });

  testWidgets('Empty sheet counts down to one energy, then unlocks start',
      (tester) async {
    var now = DateTime(2026, 12, 27, 9);
    final deps = await _buildDeps(energyClock: () => now);
    await deps.energy.refillFull();
    await deps.energy.consume(25);
    now = now.add(const Duration(minutes: 58, seconds: 59));
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => showLowEnergySheet(ctx),
                    child: const Text('Aç')))),
      ),
    ));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    expect(find.text('01:01'), findsOneWidget);
    expect(find.byKey(const Key('quiz_start_with_energy')), findsNothing);
    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:59'), findsOneWidget);
    now = now.add(const Duration(seconds: 59));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(deps.energy.state.current, 1);
    expect(find.text('60:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('59:59'), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/izi_energy.png')),
        findsOneWidget);
    expect(find.text('1 ENERJİ İLƏ BAŞLA'), findsOneWidget);
    await tester.tap(find.text('1 ENERJİ İLƏ BAŞLA'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizEnergyOptions), findsNothing);
  });

  testWidgets(
      'İzi energy sheet keeps the timer and actions accessible at 2x text',
      (tester) async {
    final deps = await _buildDeps();
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => showLowEnergySheet(ctx),
                    child: const Text('Aç')))),
      ),
    ));
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    expect(find.text('Növbəti +1 enerji'), findsOneWidget);
    expect(find.byKey(const Key('next_energy_countdown')), findsOneWidget);
    final start = find.byKey(const Key('quiz_start_with_energy'));
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byType(QuizEnergyOptions), findsNothing);
  });

  for (final current in [0, 5, 10, 11]) {
    testWidgets('Quiz entry at $current energy', (tester) async {
      final deps = await _buildDeps();
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await deps.energy.refillFull();
      await deps.energy.consume(deps.energy.state.max - current);
      final subject = (await deps.catalogRepository.getSubjects()).first;
      final topic = (await deps.catalogRepository.getTopics(subject.id)).first;
      final quiz = topic.quizzes.first;
      await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: QuizScreen(
              // A +5 refill at the entry gate already showed these offers.
              energyPromptShown: current == 5,
              quizId: quiz.id,
              topicId: topic.id,
              subject: subject,
              quizTitle: quiz.title),
        ),
      ));
      await tester.pumpAndSettle();
      final start = find.byKey(const Key('quiz_start_with_energy'));
      expect(find.byKey(const Key('next_energy_countdown')),
          current == 0 || current == 10 ? findsOneWidget : findsNothing);
      if (current == 0) {
        expect(find.text('Enerjin bitdi'), findsOneWidget);
        expect(find.byKey(const Key('energy_offer_pro')), findsOneWidget);
        expect(find.byKey(const Key('energy_offer_refill')), findsOneWidget);
        expect(find.byKey(const Key('energy_offer_ad')), findsOneWidget);
      } else if (current == 5) {
        expect(find.byType(QuizEnergyOptions), findsNothing);
      } else if (current == 10) {
        expect(start, findsOneWidget);
        expect(find.text('PRO'), findsOneWidget);
        expect(find.text('Tam bərpa'), findsOneWidget);
        expect(find.text('+5 enerji'), findsOneWidget);
        await tester.tap(find.text('HazırOl PRO-YA KEÇ'));
        await tester.pumpAndSettle();
        expect(find.text('HazırOl PRO'), findsOneWidget);
        await tester.tap(find.text('Bağla'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('energy_offer_ad')));
        await tester.pumpAndSettle();
        final watch = find.widgetWithText(TactileButton, 'REKLAMA BAX');
        await tester.tap(watch);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Bağla'));
        await tester.pumpAndSettle();
        expect(deps.energy.state.current, 10);
        await tester.tap(watch);
        await tester.pumpAndSettle();
        expect(deps.energy.state.current, 15);
        expect(deps.energy.state.adsRemainingToday, 2);
        expect(deps.energy.state.hasFreeClaim, isTrue);
      }
      expect(start, findsNothing);
    });
  }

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

    await tester.tap(find.text('6 ENERJİ İLƏ BAŞLA'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quiz_energy_button')), findsOneWidget);
    expect(deps.energy.state.current, 6);

    expect(session.questions.length, greaterThanOrEqualTo(5));
    for (var i = 0; i < 5; i++) {
      final option = find.text(session.questions[i].correctOptionId);
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      await tester.tap(find.text('NÖVBƏTİ'));
      await tester.pumpAndSettle();
      expect(deps.energy.state.current, i == 4 ? 7 : 5 - i);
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
    expect(deps.energy.state.current, 7);
    expect(await deps.energy.claimFree(), 5);
    expect(await deps.energy.grantStreakBonus(), 6);
    expect(await deps.energy.grantStreakBonus(), 6);
    expect(await deps.energy.grantStreakBonus(), 1);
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

    await tester.tap(find.text('6 ENERJİ İLƏ BAŞLA'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quiz_energy_button')), findsOneWidget);
    expect(deps.energy.state.current, 6);

    await tester.ensureVisible(find.text(wrongOption.id));
    await tester.tap(find.text(wrongOption.id));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NÖVBƏTİ'));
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

    await tester.tap(find.text('Start regular'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('out_of_energy_sheet')), findsOneWidget);
    expect(find.text('Enerjin bitdi'), findsOneWidget);
    for (final offer in ['pro', 'refill', 'ad']) {
      expect(find.byKey(Key('energy_offer_$offer')), findsOneWidget);
    }
    expect(find.byKey(const Key('quiz_start_with_energy')), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(guardResult, isFalse);
    expect(deps.energy.state.current, 0);

    await tester.tap(find.text('Start regular'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('energy_offer_ad')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TactileButton, 'REKLAMA BAX'));
    await tester.pumpAndSettle();
    expect(deps.energy.state.current, 5);
    expect(guardResult, isTrue);
  });
}
