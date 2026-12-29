import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

void main() {
  testWidgets('TactileIconButton handles tap, tooltip, and ListTile trailing',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ListTile(
            title: const Text('Hekayə'),
            trailing: TactileIconButton(
              icon: PhosphorIconsBold.x,
              tooltip: 'Bağla',
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Bağla'), findsOneWidget);
    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('Back and close use matching flat icons in both themes',
      (tester) async {
    for (final theme in [AppTheme.dark(), AppTheme.dark()]) {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Row(children: [
            BackButton(),
            IziBackButton(),
            IziCloseButton(),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(TactileIconButton), findsNothing);
      expect(find.byIcon(PhosphorIconsBold.arrowLeft), findsNWidgets(2));
      expect(find.byIcon(PhosphorIconsBold.x), findsOneWidget);
      for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(icon.size, 28);
      }
      final close = find.descendant(
          of: find.byType(IziCloseButton), matching: find.byType(IconButton));
      expect(tester.widget<IconButton>(close).enableFeedback, isFalse);
      expect(tester.getSize(close).shortestSide, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('FindFriends closes cleanly via the standard X button',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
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

    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showFriendSearch(context),
                child: const Text('Dost tap'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Dost tap'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('find_friends_close_button')), findsOneWidget);
    expect(find.byTooltip('Bağla'), findsOneWidget);

    await tester.tap(find.byTooltip('Bağla'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('find_friends_close_button')), findsNothing);
    expect(find.text('Dost tap'), findsOneWidget);
  });

  testWidgets('ChunkyProgressBar with animate=false updates immediately',
      (tester) async {
    final progress = ValueNotifier<int>(25);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: progress,
            builder: (_, percent, __) => ChunkyProgressBar(
              value: percent / 100,
              animate: false,
              label: '$percent%',
            ),
          ),
        ),
      ),
    );

    final bar = find.byType(ChunkyProgressBar);
    final fill =
        find.descendant(of: bar, matching: find.byType(FractionallySizedBox));
    expect(find.text('25%'), findsOneWidget);
    expect(tester.getSize(fill).width,
        closeTo(tester.getSize(bar).width * .25, .01));

    progress.value = 65;
    await tester.pump();
    expect(find.text('25%'), findsNothing);
    expect(find.text('65%'), findsOneWidget);
    expect(tester.getSize(fill).width,
        closeTo(tester.getSize(bar).width * .65, .01));
    expect(
        find.descendant(
            of: bar, matching: find.byType(TweenAnimationBuilder<double>)),
        findsNothing);
  });
}
