import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/sheets/backend_sheet_prompt.dart';
import 'package:hazirol_mobile/features/sheets/backend_sheet_view.dart';

class _FakeExtras implements ApiExtrasRepository {
  _FakeExtras(this.sheets);

  final List<BackendSheet> sheets;
  final events = <(String, String)>[];

  @override
  Future<List<BackendSheet>> fetchSheets() async => sheets;

  @override
  Future<void> recordSheetEvent({
    required String sheetKey,
    required String event,
  }) async {
    events.add((sheetKey, event));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<AppDependencies> _buildDeps({ApiExtrasRepository? extras}) async {
  final store = MemoryKeyValueStore();
  final auth = MockAuthRepository(store: store);
  await auth.signInWithGoogle();
  final progress = LocalProgressRepository(store: store, auth: auth);
  final catalog = MockCatalogRepository(progressRepository: progress);
  final rewards = LocalRewardRepository(
    store: store,
    auth: auth,
    catalog: catalog,
  );
  return AppDependencies(
    rewards: rewards,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(),
    highlightStore: store,
    extrasRepository: extras,
  );
}

void main() {
  test('BackendSheet parses streak freeze payload safely', () {
    final sheet = BackendSheet.fromJson({
      'key': 'STREAK_FREEZE_SAVED:20819',
      'source': 'SYSTEM',
      'template': 'STREAK_FREEZE',
      'accent': 'INFO',
      'title': 'Seriya qorumaları 10 günlük seriyanı qorudu!',
      'highlightText': 'Seriya qorumaları',
      'showBalance': true,
      'balance': 182,
      'primaryAction': {
        'label': 'TAMAMLA',
        'type': 'PURCHASE_SHOP_ITEM',
        'target': 'STREAK_FREEZE',
        'priceDiamonds': 30,
      },
      'secondaryLabel': 'XEYR, SAĞ OL',
      'streakDays': 10,
      'freezeUsedCount': 2,
      'freezeRemainingCount': 0,
      'priority': 1000,
    });

    expect(sheet, isNotNull);
    expect(sheet!.template, BackendSheetTemplate.streakFreeze);
    expect(sheet.accent, BackendSheetAccent.info);
    expect(sheet.highlightText, 'Seriya qorumaları');
    expect(sheet.showBalance, isTrue);
    expect(sheet.balance, 182);
    expect(sheet.primaryAction.type, BackendSheetActionType.purchaseShopItem);
    expect(sheet.primaryAction.target, 'STREAK_FREEZE');
    expect(sheet.primaryAction.priceDiamonds, 30);
    expect(sheet.secondaryLabel, 'XEYR, SAĞ OL');
    expect(sheet.freezeUsedCount, 2);
    expect(sheet.freezeRemainingCount, 0);
  });

  test('BackendSheet rejects incomplete or unknown action payloads', () {
    expect(BackendSheet.fromJson({'key': 'x', 'title': 'Hi'}), isNull);
    expect(
      BackendSheet.fromJson({
        'key': 'x',
        'title': 'Hi',
        'primaryAction': {'label': 'GO', 'type': 'UNKNOWN_ACTION'},
      }),
      isNull,
    );
  });

  testWidgets('BackendSheetView renders İzi streak freeze layout and dismisses',
      (tester) async {
    final deps = await _buildDeps();
    BackendSheetOutcome? outcome;

    const sheet = BackendSheet(
      key: 'STREAK_FREEZE_SAVED:20819',
      source: 'SYSTEM',
      template: BackendSheetTemplate.streakFreeze,
      accent: BackendSheetAccent.info,
      title: 'Seriya qorumaları 10 günlük seriyanı qorudu!',
      highlightText: 'Seriya qorumaları',
      showBalance: true,
      balance: 182,
      primaryAction: BackendSheetAction(
        label: 'TAMAMLA',
        type: BackendSheetActionType.purchaseShopItem,
        target: 'STREAK_FREEZE',
        priceDiamonds: 30,
      ),
      secondaryLabel: 'XEYR, SAĞ OL',
      streakDays: 10,
      freezeUsedCount: 2,
      freezeRemainingCount: 0,
      priority: 1000,
    );

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showBackendSheet(
                    context,
                    sheet: sheet,
                    onOutcome: (result) async => outcome = result,
                  );
                },
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Seriya qorumaları 10 günlük seriyanı qorudu!'),
      findsOneWidget,
    );
    expect(find.byType(StreakFreezeSlotsArt), findsOneWidget);
    expect(find.text('TAMAMLA'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('XEYR, SAĞ OL'), findsOneWidget);

    await tester.tap(find.byKey(const Key('backend_sheet_secondary_button')));
    await tester.pumpAndSettle();

    expect(outcome, BackendSheetOutcome.dismiss);
  });

  testWidgets('BackendSheetView primary button purchases streak freeze',
      (tester) async {
    final deps = await _buildDeps();
    final rewards = deps.rewards as LocalRewardRepository;
    // Fund balance so streak freeze purchase succeeds cleanly.
    await rewards.simulateCredit(DemoCredit.pouch);
    final beforeFreeze = rewards.state.freezeCount;
    BackendSheetOutcome? outcome;

    const sheet = BackendSheet(
      key: 'STREAK_FREEZE_SAVED:20820',
      source: 'SYSTEM',
      template: BackendSheetTemplate.streakFreeze,
      accent: BackendSheetAccent.info,
      title: 'Seriya qoruması 10 günlük seriyanı qorudu!',
      highlightText: 'Seriya qoruması',
      showBalance: true,
      balance: 35,
      primaryAction: BackendSheetAction(
        label: 'TAMAMLA',
        type: BackendSheetActionType.purchaseShopItem,
        target: 'STREAK_FREEZE',
        priceDiamonds: 30,
      ),
      secondaryLabel: 'XEYR, SAĞ OL',
      streakDays: 10,
      freezeUsedCount: 1,
      freezeRemainingCount: 0,
      priority: 1000,
    );

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showBackendSheet(
                    context,
                    sheet: sheet,
                    onOutcome: (result) async => outcome = result,
                  );
                },
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    final cost = rewards.itemCost(ShopItem.streakFreeze);
    expect(rewards.state.balance, greaterThanOrEqualTo(cost));

    await tester.tap(find.byKey(const Key('backend_sheet_primary_button')));
    await tester.pumpAndSettle();

    expect(outcome, BackendSheetOutcome.primary);
    expect(rewards.state.freezeCount, beforeFreeze + 1);
  });

  testWidgets('BackendSheetPrompt opens sheet and reports SHOWN and DISMISS',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    const sheet = BackendSheet(
      key: 'STREAK_FREEZE_SAVED:20821',
      source: 'SYSTEM',
      template: BackendSheetTemplate.streakFreeze,
      accent: BackendSheetAccent.info,
      title: 'Seriya qoruması 7 günlük seriyanı qorudu!',
      highlightText: 'Seriya qoruması',
      showBalance: true,
      balance: 100,
      primaryAction: BackendSheetAction(
        label: 'TAMAMLA',
        type: BackendSheetActionType.purchaseShopItem,
        target: 'STREAK_FREEZE',
        priceDiamonds: 30,
      ),
      secondaryLabel: 'XEYR, SAĞ OL',
      streakDays: 7,
      freezeUsedCount: 1,
      freezeRemainingCount: 0,
      priority: 1000,
    );
    final extras = _FakeExtras([sheet]);
    final deps = await _buildDeps(extras: extras);

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: Stack(
              children: [
                Text('HOME'),
                BackendSheetPrompt(),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Seriya qoruması 7 günlük seriyanı qorudu!'),
      findsOneWidget,
    );
    expect(extras.events, [('STREAK_FREEZE_SAVED:20821', 'SHOWN')]);

    await tester.tap(find.byKey(const Key('backend_sheet_secondary_button')));
    await tester.pumpAndSettle();

    expect(
      extras.events,
      [
        ('STREAK_FREEZE_SAVED:20821', 'SHOWN'),
        ('STREAK_FREEZE_SAVED:20821', 'DISMISS'),
      ],
    );
    expect(BackendSheetPrompt.isPresenting, isFalse);
  });
}
