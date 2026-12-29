import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/features/leaderboard/pair_challenge.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

Future<AppDependencies> _buildDeps() async {
  final kv = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: kv);
  await auth.signInWithGoogle();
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
  testWidgets(
      'Entrance runs on tab entry, survives rebuilds and respects motion settings',
      (tester) async {
    Future<void> show(int tab, {bool reduced = false, bool animate = true}) =>
        tester.pumpWidget(MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: AppShellScope(
            selectedIndex: tab,
            selectTab: (_) {},
            child: Scaffold(
                body: Center(
                    child: PairChallengeButton(animateEntrance: animate))),
          ),
        )));
    final badge = find.text('+1080 XP');
    await show(0);
    expect(badge, findsNothing);
    await show(2);
    final start = tester.getCenter(badge);
    await tester.pump(const Duration(milliseconds: 120));
    final middle = tester.getCenter(badge);
    expect(middle.dx, lessThan(start.dx));
    expect(middle.dy, lessThan(start.dy));
    await tester.pumpAndSettle();
    final end = tester.getCenter(badge);
    await show(2);
    expect(tester.getCenter(badge), end);
    await show(1);
    await show(2);
    expect(tester.getCenter(badge), start);
    await show(2, reduced: true);
    expect(tester.getCenter(badge), end);
    await show(0);
    await show(2, animate: false);
    expect(tester.getCenter(badge), end);
  });

  testWidgets(
      'Challenge uses live energy and returns to the same level after a bonus',
      (tester) async {
    final deps = await _buildDeps();
    tester.view.physicalSize = const Size(360, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: const Scaffold(body: Center(child: PairChallengeButton())))));
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tester.pumpAndSettle();
    await tap('+1080 XP');
    Finder balance(int value) => find.descendant(
          of: find.byKey(const Key('pair_challenge_energy')),
          matching: find.text('$value'),
        );
    expect(balance(6), findsOneWidget);
    expect(find.text('∞'), findsNothing);
    final start = tester.getCenter(find.text('Başla'));
    final cost = tester.getCenter(find.text('15'));
    final icon = tester.getCenter(find.descendant(
        of: find.widgetWithText(TactileButton, 'Başla'),
        matching: find.byType(EnergyBatteryIcon)));
    expect(icon.dx, inExclusiveRange(start.dx, cost.dx));
    expect(icon.dy, closeTo(start.dy, 1));
    expect(find.text('60 XP'), findsOneWidget);
    await tap('Başla');
    expect(find.text('Başlamaq üçün daha 9 enerji lazımdır'), findsOneWidget);
    await tap('Pulsuz enerji al');
    expect(deps.energy.state.current, 11);
    expect(balance(11), findsOneWidget);
    await tap('Başla');
    expect(find.text('Başlamaq üçün daha 4 enerji lazımdır'), findsOneWidget);
    await tap('Xeyr, sağ ol');
    final user = deps.authRepository.currentUser!;
    await deps.profileStore.write('v3_rewards_${user.accountKey}', {
      'day': deps.rewards.state.day,
      'balance': 100,
      'streak': 0,
      'dailyClaimed': false,
      'topics': <String>[],
      'repairedStreak': 0,
    });
    await deps.rewards.refreshDiamonds();
    await tap('Başla');
    await tap('60 almazla bərpa et');
    expect(deps.energy.state.isFull, isTrue);
    expect(balance(25), findsOneWidget);
    expect(deps.rewards.state.balance, 40);
    await tester.pumpAndSettle();
    await tap('Başla');
    for (var i = 2; i <= 6; i++) {
      await tap('2 × $i');
      await tester.tap(find.widgetWithText(TactileButton, '${2 * i}'));
      await tester.pumpAndSettle();
    }
    expect(find.text('2 / 9'), findsOneWidget);
  });
}
