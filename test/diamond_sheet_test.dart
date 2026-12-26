import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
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

void main() {
  testWidgets('Celebration lands a selected pack exactly once on rapid taps',
      (tester) async {
    final wallet = await _open(tester);
    await tester.tap(find.text('350 almaz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('350 almaz al · 4.99 ₼'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(wallet.state.balance, 0);
    await tester.tap(find.text('Təsdiqlə'));
    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(wallet.state.balance, 350);
    expect(find.text('+350'), findsOneWidget);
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
      'Wallet and checkout open as edge-to-edge fullscreen dialogs respecting insets',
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

    final route = ModalRoute.of(tester.element(find.text('Almaz balansın')));
    expect(route, isA<PageRoute<void>>());
    expect((route! as PageRoute<void>).fullscreenDialog, isTrue);
    expect(find.byType(ClipRRect), findsNothing);
    final overlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.ancestor(
            of: find.text('Almaz balansın'),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)));
    expect(overlay.value, SystemUiOverlayStyle.light);

    final walletSky = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is DiamondSky);
    expect(tester.getRect(walletSky.first).top, 0);
    expect(tester.getRect(walletSky.first).width, 393);
    expect(tester.getTopLeft(find.text('Almaz balansın')).dy,
        greaterThanOrEqualTo(59));
    final close = tester.getRect(find.bySemanticsLabel('Bağla'));
    expect(close.top, inInclusiveRange(59, 80));
    expect(close.left, lessThan(24));
    expect(find.text('2000 almaz'), findsOneWidget);
    expect(find.text('Ən sərfəli'), findsOneWidget);
    final demoNoteTop =
        tester.getTopLeft(find.text('Demo alış · Real ödəniş yoxdur')).dy;
    final lastBadgeBottom = tester.getBottomRight(find.text('Ən sərfəli')).dy;
    expect(lastBadgeBottom + 12, lessThanOrEqualTo(demoNoteTop));

    await tester.tap(find.text('50 almaz al · 0.99 ₼'));
    await tester.pumpAndSettle();
    final checkoutSky = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is DiamondSky);
    expect(tester.getRect(checkoutSky.last), const Rect.fromLTWH(0, 0, 393, 852));
    expect(tester.getTopLeft(find.text('Bir ovuc almaz').hitTestable()).dy,
        greaterThanOrEqualTo(59));
    final cancel = tester.getRect(find.byTooltip('Ləğv et'));
    expect(cancel.top, inInclusiveRange(59, 80));
    expect(cancel.left, lessThan(24));
    expect(tester.getBottomRight(find.text('Təsdiqlə')).dy,
        lessThanOrEqualTo(852 - 34));

    await tester.tap(find.text('Təsdiqlə'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Əla!')).dy, greaterThanOrEqualTo(59));
    expect(tester.getBottomRight(find.text('Davam et')).dy,
        lessThanOrEqualTo(852 - 34));
  });
}
