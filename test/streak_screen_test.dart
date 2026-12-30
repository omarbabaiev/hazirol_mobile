import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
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
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';
import 'package:hazirol_mobile/features/streak/streak_calendar.dart';
import 'package:hazirol_mobile/features/streak/streak_friends_tab.dart';
import 'package:hazirol_mobile/features/streak/streak_screen.dart';

class _FakeRewards extends ChangeNotifier implements RewardRepository {
  _FakeRewards(this._state);

  final RewardState _state;

  @override
  RewardState get state => _state;

  @override
  int get repairCost => 20;

  @override
  int amount(TopicChest? chest) => 10;

  @override
  Future<void> refreshDiamonds() async {}

  @override
  Future<void> checkIn() async {}

  @override
  Future<int> claim(TopicChest? chest) async => 0;

  @override
  Future<bool> repair({required int day}) async => false;
}

Future<AppDependencies> _buildDeps(RewardRepository rewards) async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  return AppDependencies(
    rewards: rewards,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: store),
    highlightStore: store,
  );
}

class _FakeSocial extends ApiSocialRepository {
  _FakeSocial({
    this.items = const [],
  }) : super(client: ApiClient(tokenProvider: () => null));

  List<FriendStreakItem> items;
  final List<String> nudged = [];
  final List<String> accepted = [];

  @override
  Future<List<FriendStreakItem>> getFriendStreaks() async => items;

  @override
  Future<void> nudgeFriendStreak(String streakId) async {
    nudged.add(streakId);
  }

  @override
  Future<FriendStreakItem> acceptFriendStreak(String streakId) async {
    accepted.add(streakId);
    final idx = items.indexWhere((i) => i.id == streakId);
    final updated = FriendStreakItem(
      id: streakId,
      partner: items[idx].partner,
      status: 'ACTIVE',
      streakCount: 1,
      meDoneToday: true,
    );
    items = [
      for (final item in items) item.id == streakId ? updated : item,
    ];
    return updated;
  }
}

void main() {
  test('streakMilestoneRange advances start properly after 365 days', () {
    expect(streakMilestoneRange(0), (start: 1, target: 7));
    expect(streakMilestoneRange(7), (start: 7, target: 14));
    expect(streakMilestoneRange(365), (start: 365, target: 400));
    expect(streakMilestoneRange(405), (start: 400, target: 500));
    expect(streakMilestoneRange(520), (start: 500, target: 600));
  });

  test('streakGoalProgress keeps completed milestones full instead of empty',
      () {
    expect(isStreakMilestoneReached(7), isTrue);
    expect(isStreakMilestoneReached(8), isFalse);
    expect(streakGoalProgress(7, streakMilestoneRange(7)), 1.0);
    expect(streakGoalProgress(4, streakMilestoneRange(4)), closeTo(4 / 7, 0.001));
    expect(streakGoalProgress(9, streakMilestoneRange(9)), closeTo(2 / 7, 0.001));
  });

  test('suppressProjectedMilestone hides the milestone flag when repairable',
      () {
    const data = StreakCalendarData(
      todayOrdinal: 10,
      activeDays: {},
      frozenDays: {},
      repairedDays: {},
      currentStreak: 0,
      nextMilestone: 7,
      suppressProjectedMilestone: true,
    );
    expect(data.projectedMilestoneOrdinal, isNull);
  });

  test('The milestone starts counting today unless already practiced', () {
    int? projected(Set<int> studied) => StreakCalendarData(
            todayOrdinal: 10,
            activeDays: studied,
            frozenDays: const {},
            repairedDays: const {},
            currentStreak: 2,
            nextMilestone: 3)
        .projectedMilestoneOrdinal;
    expect(projected({8, 9}), 10);
    expect(projected({9, 10}), 11);
  });

  testWidgets(
      'StreakScreen matches Duo layout, shows active/frozen days, navigates months and tabs',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final today = dateToOrdinal(2026, 12, 19);
    final rewards = _FakeRewards(
      RewardState(
        day: today,
        streak: 4,
        longestStreak: 4,
        practiceDays: {
          dateToOrdinal(2026, 12, 15),
          dateToOrdinal(2026, 12, 16),
          dateToOrdinal(2026, 12, 17),
          dateToOrdinal(2026, 12, 19),
        },
        frozenDays: {dateToOrdinal(2026, 12, 18)},
        freezeCount: 1,
      ),
    );
    final deps = await _buildDeps(rewards);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: StreakScreen(now: () => DateTime(2026, 12, 19)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seriya'), findsOneWidget);
    expect(find.text('ŞƏXSİ'), findsOneWidget);
    expect(find.text('DOSTLARLA'), findsOneWidget);
    expect(find.text('4'), findsAtLeastNWidgets(2));
    expect(find.text('günlük seriya!'), findsOneWidget);
    expect(find.text('Dekabr 2026'), findsOneWidget);
    expect(find.text('Məşq günü'), findsOneWidget);
    expect(find.text('Dondurma işlədildi'), findsOneWidget);
    expect(find.text('Seriya hədəfi'), findsOneWidget);
    expect(find.text('4 / 7 gün · 3 gün qalıb'), findsOneWidget);
    expect(find.text('HazırOl Elita'), findsOneWidget);
    expect(
      find.text(
        '7 günlük seriya toplayaraq HazırOl Elitaya qoşul və eksklüziv nişanlara sahib ol.',
      ),
      findsOneWidget,
    );

    // Navigate to next month (Yanvar 2027) and verify zero counts for future month.
    await tester.tap(find.byKey(const Key('streak_month_next')));
    await tester.pumpAndSettle();
    expect(find.text('Yanvar 2027'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('streak_month_active_stat')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('streak_month_freeze_stat')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );

    // Navigate back to December 2026.
    await tester.tap(find.byKey(const Key('streak_month_prev')));
    await tester.pumpAndSettle();
    expect(find.text('Dekabr 2026'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('streak_month_active_stat')),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('streak_month_freeze_stat')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // Switch to DOSTLARLA tab.
    await tester.tap(find.byKey(const Key('streak_tab_btn_friends')));
    await tester.pumpAndSettle();
    expect(find.text('Dostlarla seriya'), findsOneWidget);
    expect(find.text('Dostları dəvət et'), findsOneWidget);
  });

  testWidgets(
      'StreakScreen unlocks HazırOl Elita at 7+ days and handles narrow light viewport at 1.5x text scale',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final today = dateToOrdinal(2026, 12, 19);
    final rewards = _FakeRewards(
      RewardState(
        day: today,
        streak: 9,
        longestStreak: 12,
        practiceDays: {for (var i = 0; i < 9; i++) today - i},
      ),
    );
    final deps = await _buildDeps(rewards);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: StreakScreen(now: () => DateTime(2026, 12, 19)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('9 / 14 gün · 5 gün qalıb'), findsOneWidget);
    expect(
      find.text(
        'Təbriklər! HazırOl Elitadasan. Ən uzun seriyan: 12 gün. Yeni hədəflərlə davam et.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Floating flame button opens full-screen StreakScreen',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final deps = AppDependencies(
      rewards:
          LocalRewardRepository(store: store, auth: auth, catalog: catalog),
      authRepository: auth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: store),
      highlightStore: store,
    );

    await tester.pumpWidget(HazirolApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('top_bar_streak_button')), findsNothing);
    final button = find.byKey(const Key('home_floating_streak'));
    expect(
        find.descendant(
            of: button,
            matching: find.byWidgetPredicate(
              (w) => w is AppSvgIcon && w.asset == AppIconAssets.streakFlame,
            )),
        findsOneWidget);
    expect(
        tester.getCenter(button).dy,
        lessThan(
            tester.getCenter(find.byKey(const Key('home_floating_goal'))).dy));
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byType(StreakScreen), findsOneWidget);
    expect(find.text('Seriya'), findsOneWidget);
    expect(find.text('ŞƏXSİ'), findsOneWidget);

    await tester.tap(find.byKey(const Key('streak_close_button')));
    await tester.pumpAndSettle();
    expect(find.byType(StreakScreen), findsNothing);
  });

  testWidgets(
      'Personal tab shows full goal state at 7 days, practice CTA when idle, and interactive Elita sheet',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    var started = false;
    final today = dateToOrdinal(2026, 12, 19);
    final rewards = _FakeRewards(
      RewardState(
        day: today,
        streak: 7,
        longestStreak: 7,
        practiceDays: {for (var i = 1; i <= 7; i++) today - i},
      ),
    );
    final deps = await _buildDeps(rewards);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: StreakScreen(
            now: () => DateTime(2026, 12, 19),
            onStartPractice: () => started = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('streak_start_practice_cta')), findsOneWidget);
    expect(find.text('Bugünkü testi başlat'), findsOneWidget);
    expect(
      find.text('7 günlük hədəf tamamlandı! · Növbəti: 14 gün'),
      findsOneWidget,
    );

    final elitaCard = find.byKey(const Key('streak_elita_card'));
    await tester.scrollUntilVisible(
      elitaCard,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(elitaCard);
    await tester.pumpAndSettle();
    expect(find.text('7 gün · HazırOl Elita & Ulduzlu ikon'), findsOneWidget);
    await tester.tap(find.text('Bağla'));
    await tester.pumpAndSettle();

    final cta = find.byKey(const Key('streak_start_practice_cta'));
    await tester.scrollUntilVisible(
      cta,
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(started, isTrue);
  });

  testWidgets('StreakFriendsTab renders live friend streaks, nudge and accept',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final social = _FakeSocial(
      items: [
        const FriendStreakItem(
          id: 's_active',
          partner: SocialPerson(userId: 'u1', displayName: 'Aysel Əliyeva'),
          status: 'ACTIVE',
          streakCount: 12,
          meDoneToday: true,
          partnerDoneToday: false,
          canNudge: true,
        ),
        const FriendStreakItem(
          id: 's_in',
          partner: SocialPerson(userId: 'u2', displayName: 'Kamran Həsənov'),
          status: 'PENDING',
          isIncomingRequest: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: StreakFriendsTab(
            social: social,
            isAuthenticated: true,
            onInvite: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aktiv ortaq seriyalar'), findsOneWidget);
    expect(find.text('1 / 5 dost yuvası doludur'), findsOneWidget);
    expect(find.text('Aysel Əliyeva'), findsOneWidget);
    expect(find.text('12 günlük seriya'), findsOneWidget);
    expect(find.text('Kamran Həsənov'), findsOneWidget);

    await tester.tap(find.text('Xatırlat'));
    await tester.pumpAndSettle();
    expect(social.nudged, ['s_active']);
    expect(find.text('Xatırladıldı'), findsOneWidget);

    await tester.tap(find.byTooltip('Qəbul et'));
    await tester.pumpAndSettle();
    expect(social.accepted, ['s_in']);
    expect(find.text('2 / 5 dost yuvası doludur'), findsOneWidget);
  });
}
