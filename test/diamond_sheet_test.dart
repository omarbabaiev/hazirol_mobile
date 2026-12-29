import 'dart:async';
import 'package:hazirol_mobile/core/network/api_exception.dart';

import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';

import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/features/shop/diamond_history.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/features/shop/diamond_art.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

class _ServerWallet extends ChangeNotifier implements ApiRewardRepository {
  @override
  RewardState state = const RewardState(day: 1, streak: 1, balance: 20);
  @override
  int get goalChestAmount => 18;
  @override
  int get adsRemainingToday => 1;
  @override
  int amount(TopicChest? chest) => 12;
  int claims = 0;
  @override
  Future<int> claim(TopicChest? chest) async {
    claims++;
    state =
        const RewardState(day: 1, streak: 1, dailyClaimed: true, balance: 32);
    notifyListeners();
    return 12;
  }

  @override
  Future<void> refreshDiamonds() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedHistory extends _ServerWallet {
  final requests = <Completer<List<Map<String, dynamic>>>>[];

  @override
  Future<List<Map<String, dynamic>>> fetchWalletTransactions(
      {int page = 0, int size = 30}) {
    final request = Completer<List<Map<String, dynamic>>>();
    requests.add(request);
    return request.future;
  }
}

class _PagedWallet extends _ServerWallet {
  final pages = <int>[];

  @override
  Future<List<Map<String, dynamic>>> fetchWalletTransactions(
      {int page = 0, int size = 30}) async {
    pages.add(page);
    if (pages.length == 1) throw Exception('offline');
    if (page == 1) {
      return [
        {'id': 'last', 'delta': 21, 'reason': 'REFUND', 'balanceAfter': 21}
      ];
    }
    return List.generate(
        size,
        (index) => {
              'id': 'tx$index',
              'delta': -1,
              'reason': 'SHOP_HINT',
              'balanceAfter': 20 + index,
              'createdAt': '2026-12-01T22:05:00Z',
            });
  }
}

class _LongCatalog extends _Store {
  @override
  Future<Map<String, dynamic>> fetchStorefront() async => {
        'currency': 'AZN',
        'diamonds': [
          for (var i = 1; i <= 10; i++) {'diamonds': i * 100, 'price': i}
        ],
      };
}

class _Store extends Fake implements ApiExtrasRepository {
  bool offline = false;
  final codes = <String>[];
  final delayed = Completer<Map<String, dynamic>>();
  @override
  Future<Map<String, dynamic>?> quotePromoCode(
      String code, String productCode) async {
    if (code == 'SLOW') return delayed.future;
    if (code == 'BAD') return {'valid': false, 'rejection': 'NOT_FOUND'};
    if (code == 'OFF') throw const ApiException.connection(message: 'offline');
    return {'valid': true, 'discountPct': 20};
  }

  VoidCallback? credit;

  @override
  Future<Map<String, dynamic>?> fetchStorefront() async {
    if (offline) throw Exception('offline');
    return {
      'currency': 'AZN',
      'diamonds': [
        {'diamonds': 800, 'price': 17},
        {'diamonds': 350, 'price': 3.49, 'title': 'İzi paketi'},
        {'diamonds': 50, 'price': 0.95},
        {'diamonds': 100, 'price': -1},
      ]
    };
  }

  @override
  Future<Map<String, dynamic>?> redeemPromoCode(String code) async {
    codes.add(code);
    if (code == 'USED') {
      throw const ApiException(
          status: 400, message: 'Promo kod qəbul edilmədi: ALREADY_USED');
    }
    if (code == 'PENDING') return {'type': 'COIN_BONUS', 'status': 'USED'};
    if (credit != null) {
      credit!();
      return {'type': 'COIN_BONUS', 'status': 'USED'};
    }
    return {'status': 'ACTIVE', 'discountPct': 20};
  }
}

Future<AppDependencies> _buildDeps(
    {_ServerWallet? server, _Store? store}) async {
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
    rewards: server ?? rewards,
    extrasRepository: store,
    authRepository: auth,
    catalogRepository: catalog,
    quizRepository: MockQuizRepository(),
    progressRepository: progress,
    themeController: ThemeController(store: kv),
    highlightStore: kv,
  );
}

Future<LocalRewardRepository> _open(WidgetTester tester,
    {bool compact = false}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize =
      compact ? const Size(320, 640) : const Size(390, 820);
  addTearDown(tester.view.reset);
  final deps = await _buildDeps();
  await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
          theme: compact ? AppTheme.dark() : AppTheme.dark(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  disableAnimations: compact,
                  textScaler: TextScaler.linear(compact ? 1.5 : 1)),
              child: child!),
          home: Builder(
              builder: (context) => GestureDetector(
                  onTap: () => showDiamondSheet(context),
                  child: const ColoredBox(color: Colors.white))))));
  await tester.tapAt(const Offset(50, 50));
  await tester.pumpAndSettle();
  return deps.rewards as LocalRewardRepository;
}

Future<void> _openServer(
    WidgetTester tester, _ServerWallet wallet, _Store store,
    {bool free = false, double scale = 1, int cost = 0}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.reset);
  final deps = await _buildDeps(server: wallet, store: store);
  await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Builder(
              builder: (context) => GestureDetector(
                  onTap: () =>
                      showDiamondSheet(context, startFree: free, cost: cost),
                  child: const ColoredBox(color: Colors.white))))));
  await tester.tapAt(const Offset(50, 50));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('History keeps the balance and existing rows while refreshing',
      (tester) async {
    final wallet = _DelayedHistory();
    final deps = await _buildDeps(server: wallet);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => showDiamondHistory(context),
                        child: const Text('Open')))))));
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Balansım'), findsOneWidget);
    expect(find.byType(IziTransactionsSkeleton), findsOneWidget);
    wallet.requests.single.complete([
      {'id': 'a', 'reason': 'REFUND'}
    ]);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(wallet.requests, hasLength(2));
    expect(find.text('Geri qaytarılma'), findsOneWidget);
    expect(find.byType(IziTransactionsSkeleton), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    wallet.requests.last.complete([
      {'id': 'b', 'reason': 'PROMO_CODE'}
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Geri qaytarılma'), findsNothing);
    expect(find.text('Promo kod'), findsOneWidget);
  });

  testWidgets(
      'Remote history retries a failed page, uses Baku time and fetches older rows',
      (tester) async {
    final wallet = _PagedWallet();
    final deps = await _buildDeps(server: wallet, store: _Store());
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => showDiamondHistory(context),
                        child: const Text('Open')))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yenidən cəhd et'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 dekabr'), findsOneWidget);
    expect(find.text('02:05'), findsWidgets);
    expect(find.text('Qalıq · 20'), findsOneWidget);
    final older = find.text('Daha çox göstər');
    await tester.scrollUntilVisible(older, 350);
    await tester.pumpAndSettle();
    await tester.tap(older);
    await tester.pumpAndSettle();
    expect(find.text('Geri qaytarılma'), findsOneWidget);
    expect(older, findsNothing);
    expect(wallet.pages, [0, 0, 1]);
  });

  testWidgets('History separates Baku days on a narrow screen with large text',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await (FontLoader('IziRounded')
          ..addFont(rootBundle.load('assets/fonts/IziRounded-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/IziRounded-Bold.ttf')))
        .load();
    final wallet = _DelayedHistory();
    final deps = await _buildDeps(server: wallet);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!),
            home: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showDiamondHistory(context),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pump();
    wallet.requests.single.complete([
      {
        'createdAt': '2024-12-31T20:00:00Z',
        'reason': 'STREAK_REPAIR',
        'delta': -10,
        'balanceAfter': 20,
      },
      {
        'createdAt': '2024-12-31T19:59:00Z',
        'reason': 'UNKNOWN',
        'delta': 10,
        'balanceAfter': 30,
      },
    ]);
    await tester.pumpAndSettle();
    expect(find.text('1 yanvar 2025'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('Seriyanın bərpası'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('23:59'), 200);
    await tester.pumpAndSettle();
    expect(find.text('31 dekabr 2024'), findsOneWidget);
    expect(find.text('Almaz əməliyyatı'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Empty history opens the free tasks directly', (tester) async {
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: const ShopScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Almaz tarixçəsi'));
    await tester.pumpAndSettle();
    expect(find.text('Hələ almaz əməliyyatın yoxdur.'), findsOneWidget);
    await tester.tap(find.text('Pulsuz qazan'));
    await tester.pumpAndSettle();
    expect(find.text('Almaz tarixçəsi'), findsNothing);
    expect(find.text('Mükafatını götür'), findsOneWidget);
  });

  testWidgets(
      'Live shortfall goes straight to free tasks, even when prices fail',
      (tester) async {
    await _openServer(tester, _ServerWallet(), _Store()..offline = true,
        cost: 35);
    expect(find.text('15 almaz çatmır'), findsOneWidget);
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    expect(find.text('Promo kod'), findsOneWidget);
    expect(find.text('Almaz al'), findsNothing);
    expect(find.textContaining('tezliklə'), findsNothing);
  });

  testWidgets('Shop balance opens the purchase tab directly', (tester) async {
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: const ShopScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AppBar), matching: find.byType(DiamondCount)));
    await tester.pumpAndSettle();
    expect(find.text('50 almaz al · 0.99 ₼'), findsOneWidget);
    expect(find.text('Almaz tarixçəsi'), findsNothing);
  });

  testWidgets('Shop history button opens newest-first credit and debit history',
      (tester) async {
    final deps = await _buildDeps();
    final wallet = deps.rewards as LocalRewardRepository;
    await wallet.claim(null);
    await wallet.purchase(ShopItem.hint);
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: const ShopScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Almaz tarixçəsi'));
    await tester.pumpAndSettle();
    expect(find.text('Almaz tarixçəsi'), findsOneWidget);
    expect(find.text('Qalıq · 0'), findsOneWidget);
    expect(tester.getTopLeft(find.text('-10 almaz')).dy,
        lessThan(tester.getTopLeft(find.text('+10 almaz')).dy));
  });

  testWidgets(
      'Top-up returns to the original purchase for separate confirmation',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.dark(), home: const ShopScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Almaz paketləri').hitTestable(), findsOneWidget);
    expect(find.text('Pulsuz qazan').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('İpucu'));
    await tester.tap(find.text('İpucu'));
    await tester.pumpAndSettle();
    expect(find.text('10 almaz çatmır'), findsOneWidget);
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    await tester.tap(find.text('Almaz al'));
    await tester.pumpAndSettle();
    final action = find.text('50 almaz al · 0.99 ₼');
    final point = tester.getCenter(action);
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(deps.rewards.state.balance, 0);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(deps.rewards.state.balance, 50);
    expect(deps.rewards.state.hintCount, 0);
    const channel = MethodChannel('hazirol/sounds');
    final messenger = tester.binding.defaultBinaryMessenger;
    final sounds = <Object?>[];
    final enabled = Sfx.enabled.value;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Sfx.enabled.value = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'play') sounds.add(call.arguments);
      return null;
    });
    addTearDown(() {
      Sfx.enabled.value = enabled;
      messenger.setMockMethodCallHandler(channel, null);
    });
    await tester.tap(find.text('Al · 10 almaz'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('İpucu alındı!'), findsOneWidget);
    expect(find.byKey(const ValueKey(RewardMotion.burst)), findsOneWidget);
    expect(sounds.where((path) => path == Sfx.xpGain.path), hasLength(1));
    await tester.pumpAndSettle();
    expect(find.text('İpucu alındı!'), findsNothing);
    expect(deps.rewards.state.balance, 40);
    expect(deps.rewards.state.hintCount, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Live offer preview uses server prices and never credits a demo pack',
      (tester) async {
    final wallet = _ServerWallet();
    await _openServer(tester, wallet, _Store());
    expect(find.text('100 almaz'), findsNothing);
    expect(find.text('Ən sərfəli'), findsOneWidget);
    expect(tester.getCenter(find.text('Ən sərfəli')).dy,
        lessThan(tester.getCenter(find.text('800 almaz')).dy));
    await tester.tap(find.text('350 almaz'));
    await tester.pumpAndSettle();
    expect(find.text('Alışdan sonra 370'), findsOneWidget);
    await tester.tap(find.text('Paketə bax · 3.49 AZN'));
    await tester.pumpAndSettle();
    expect(find.text('İzi paketi'), findsOneWidget);
    expect(find.text('Təsdiqlə'), findsNothing);
    await tester.tap(find.text('Pulsuz qazan').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Gündəlik sandıq'), findsOneWidget);
    expect(wallet.state.balance, 20);
    await tester.tap(find.text('Gündəlik sandıq'));
    await tester.tap(find.text('Gündəlik sandıq'));
    await tester.pumpAndSettle();
    expect(wallet.claims, 1);
    expect(find.text('+12'), findsOneWidget);
    expect(find.text('32'), findsOneWidget);
  });

  testWidgets(
      'Free entry supports promo redemption even if the catalog is offline',
      (tester) async {
    final wallet = _ServerWallet();
    final store = _Store()..offline = true;
    await _openServer(tester, wallet, store, free: true);
    expect(find.text('+18'), findsOneWidget);
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  TEST  ');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(store.codes, isEmpty);
    expect(find.textContaining('20% endirim'), findsOneWidget);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(store.codes, ['TEST']);
    expect(find.text('Promo kod tətbiq olundu!'), findsOneWidget);
    expect(wallet.state.balance, 20);
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qiymətlər'));
    await tester.pumpAndSettle();
    expect(find.text('Paketlər yüklənmədi.'), findsOneWidget);
    store.offline = false;
    await tester.tap(find.text('Yenidən yoxla'));
    await tester.pumpAndSettle();
    expect(find.text('Paketə bax · 0.95 AZN'), findsOneWidget);
    expect(find.text('Promo kod'), findsNothing);
    await tester.tap(find.text('Pulsuz qazan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue);
  });

  testWidgets(
      'Promo ignores late quotes and explains lookup and redemption failures',
      (tester) async {
    final store = _Store();
    await _openServer(tester, _ServerWallet(), store, free: true);
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    Future<void> enter(String code) async {
      await tester.enterText(find.byType(TextField), code);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }

    await enter('SLOW');
    await enter('BAD');
    store.delayed.complete({'valid': true});
    await tester.pumpAndSettle();
    expect(find.textContaining('tapılmadı'), findsOneWidget);
    expect(find.text('Təsdiqlə'), findsNothing);
    await enter('OFF');
    expect(find.textContaining('İnternet'), findsOneWidget);
    await enter('USED');
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(find.textContaining('artıq istifadə etmisən'), findsOneWidget);
    expect(find.textContaining('ALREADY_USED'), findsNothing);
    expect(store.codes, ['USED']);
  });

  testWidgets('Promo code can be cleared and rechecked above the keyboard',
      (tester) async {
    final store = _Store();
    await _openServer(tester, _ServerWallet(), store, free: true);
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Yoxla')).dy, lessThan(320));
    await tester.enterText(find.byType(TextField), 'SLOW');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byTooltip('Kodu sil'));
    await tester.pump();
    store.delayed.complete({'valid': true, 'discountPct': 90});
    await tester.pumpAndSettle();
    expect(find.text('Təsdiqlə'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode!.hasFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'TEST');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.textContaining('20% endirim'), findsOneWidget);
    expect(tester.getBottomLeft(find.text('Təsdiqlə')).dy, lessThan(320));
    expect(store.codes, isEmpty);
  });

  testWidgets(
      'A redeemed promo without a balance change never invents diamonds',
      (tester) async {
    final store = _Store();
    await _openServer(tester, _ServerWallet(), store, free: true);
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'PENDING');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('PENDING'), findsOneWidget);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hələ balansda görünmür'), findsOneWidget);
    expect(find.text('Təsdiqlə'), findsNothing);
    expect(store.codes, ['PENDING']);
  });

  testWidgets('Confirmed promo celebrates credited diamonds once',
      (tester) async {
    final wallet = _ServerWallet();
    final store = _Store()
      ..credit = () {
        wallet.state = const RewardState(day: 1, streak: 1, balance: 30);
      };
    await _openServer(tester, wallet, store, free: true);
    await tester.tap(find.text('Promo kod'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'GIFT');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(store.codes, isEmpty);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.tap(find.text('Təsdiqlə'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(store.codes, ['GIFT']);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('Large catalogs keep the preview action visible while scrolling',
      (tester) async {
    await _openServer(tester, _ServerWallet(), _LongCatalog());
    expect(find.text('Paketə bax · 1.00 AZN').hitTestable(), findsOneWidget);
    final last = find.text('1000 almaz');
    await tester.scrollUntilVisible(last, 200);
    await tester.pumpAndSettle();
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(find.text('Alışdan sonra 1020'), findsOneWidget);
    expect(find.text('Paketə bax · 10.00 AZN').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Pulsuz qazan'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 2'), findsOneWidget);
    await tester.tap(find.text('Qiymətlər'));
    await tester.pumpAndSettle();
    expect(find.text('Paketə bax · 10.00 AZN').hitTestable(), findsOneWidget);
    expect(last.hitTestable(), findsOneWidget);
  });

  testWidgets('All five offers fit without scrolling across screen sizes',
      (tester) async {
    await _open(tester, compact: true);
    for (final size in [
      const Size(320, 568),
      const Size(568, 320),
      const Size(740, 360),
      const Size(1024, 1366)
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.byType(Scrollable), findsNothing);
      for (final pack in DemoCredit.packs) {
        expect(find.text('${pack.amount} almaz').hitTestable(), findsOneWidget);
      }
      expect(find.text('50 almaz al · 0.99 ₼').hitTestable(), findsOneWidget);
    }
  });

  testWidgets(
      'Large text leaves room for the live checkout and back navigation',
      (tester) async {
    final wallet = _ServerWallet();
    await _openServer(tester, wallet, _Store(), scale: 2);
    await tester.tap(find.text('Paketə bax · 0.95 AZN'));
    await tester.pumpAndSettle();
    expect(find.text('Pulsuz qazan').hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(640, 320);
    await tester.pumpAndSettle();
    expect(find.text('Pulsuz qazan').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Paketə bax · 0.95 AZN'), findsOneWidget);
  });

  testWidgets('Celebration lands a selected pack exactly once on rapid taps',
      (tester) async {
    final wallet = await _open(tester);
    await tester.tap(find.text('350 almaz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('350 almaz al · 4.99 ₼'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('100 almaz ≈ 1.43 ₼').hitTestable(), findsOneWidget);
    expect(find.byType(TreasureReveal), findsOneWidget);
    expect(wallet.state.balance, 0);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(wallet.state.balance, 350);
    expect(find.text('+350'), findsOneWidget);
    expect(
        tester.widget<Treasure>(find.byType(Treasure)).pack, DemoCredit.sack);
    expect(find.text('350'), findsOneWidget);
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();
    expect(find.text('Əla!'), findsNothing);
  });
  testWidgets('A cancelled ad gives no credit, a completed ad pays once',
      (tester) async {
    final wallet = await _open(tester);
    await tester.tap(find.text('Pulsuz qazan'));
    await tester.pumpAndSettle();
    Future<void> start() async {
      await tester.tap(find.text('Reklam izlə'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İzlə'));
      await tester.pump();
    }

    await start();
    await tester.pump(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(wallet.state.balance, 0);
    await start();
    await tester.pumpAndSettle();
    expect(wallet.state.balance, 5);
    expect(wallet.remaining(DemoCredit.ad), 2);
  });
  testWidgets('Compact dark wallet supports large text and reduced motion',
      (tester) async {
    final wallet = await _open(tester, compact: true);
    await tester.tap(find.text('50 almaz al · 0.99 ₼'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kartından').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(wallet.state.balance, 50);
    expect(find.text('50'), findsOneWidget);
  });
  testWidgets(
      'Wallet and package details keep cards and controls inside the safe area',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    final deps = await _buildDeps();
    await tester.pumpWidget(AppScope(
        dependencies: deps,
        child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(top: 59, bottom: 34)),
                child: child!),
            home: Builder(
                builder: (context) => GestureDetector(
                    onTap: () => showDiamondSheet(context),
                    child: const ColoredBox(color: Colors.white))))));
    await tester.tapAt(const Offset(50, 120));
    await tester.pumpAndSettle();

    final route = ModalRoute.of(tester.element(find.text('Balansım')));
    expect(route, isA<PageRoute<void>>());
    expect((route! as PageRoute<void>).fullscreenDialog, isTrue);
    expect(tester.getRect(find.byType(Scaffold).last),
        const Rect.fromLTWH(0, 0, 393, 852));
    final overlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.ancestor(
            of: find.text('Balansım'),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)));
    expect(overlay.value, SystemUiOverlayStyle.light);

    final walletSky = find
        .byWidgetPredicate((w) => w is CustomPaint && w.painter is DiamondSky);
    final banner = tester.getRect(walletSky);
    expect(banner.left, 16);
    expect(banner.right, 393 - 16);
    expect(banner.top,
        greaterThan(tester.getBottomLeft(find.text('Almazlar')).dy));
    expect(
        banner.bottom, lessThan(tester.getTopLeft(find.text('Almaz al')).dy));
    expect(tester.getTopLeft(find.text('Balansım')).dy,
        greaterThanOrEqualTo(59));
    final close = tester.getRect(find.bySemanticsLabel('Bağla'));
    expect(close.top, inInclusiveRange(59, 80));
    expect(close.left, lessThanOrEqualTo(24));
    expect(tester.getTopLeft(find.text('Almazlar')).dx,
        greaterThanOrEqualTo(close.right));
    expect(find.text('2000 almaz'), findsOneWidget);
    expect(find.text('Ən sərfəli'), findsOneWidget);
    final demoNoteTop =
        tester.getTopLeft(find.text('Demo alış · Real ödəniş yoxdur')).dy;
    final lastBadgeBottom = tester.getBottomRight(find.text('Ən sərfəli')).dy;
    expect(lastBadgeBottom + 12, lessThanOrEqualTo(demoNoteTop));

    await tester.tap(find.text('50 almaz al · 0.99 ₼'));
    await tester.pumpAndSettle();
    final checkoutSky = find
        .byWidgetPredicate((w) => w is CustomPaint && w.painter is DiamondSky);
    final detailCard = tester.getRect(checkoutSky.last);
    expect(detailCard.left, banner.left);
    expect(detailCard.right, banner.right);
    expect(detailCard.top, greaterThanOrEqualTo(59));
    expect(
        detailCard.bottom, lessThan(tester.getTopLeft(find.text('Qiymət')).dy));
    expect(tester.getTopLeft(find.text('Bir ovuc almaz').hitTestable()).dy,
        greaterThanOrEqualTo(59));
    final cancel = tester.getRect(find.byTooltip('Ləğv et'));
    expect(cancel.top, inInclusiveRange(59, 80));
    expect(cancel.left, lessThanOrEqualTo(24));
    expect(tester.getTopLeft(find.text('Bir ovuc almaz').hitTestable()).dx,
        greaterThanOrEqualTo(cancel.right));
    expect(tester.getBottomRight(find.text('Təsdiqlə')).dy,
        lessThanOrEqualTo(852 - 34));

    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Əla!')).dy, greaterThanOrEqualTo(59));
    expect(tester.getBottomRight(find.text('Davam et')).dy,
        lessThanOrEqualTo(852 - 34));
  });
}
