import 'package:flutter/services.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:lottie/lottie.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Every reward is an animated, self-contained vector asset', () async {
    for (final motion in RewardMotion.values) {
      final composition = await AssetLottie(motion.path).load();
      expect(composition.warnings, isEmpty, reason: motion.name);
      expect(composition.images, isEmpty, reason: motion.name);
      expect(composition.layers, isNotEmpty);
      expect(composition.durationFrames, greaterThan(1));
      if (motion == RewardMotion.chestOpen || motion == RewardMotion.burst) {
        expect(composition.frameRate, 30);
        expect(composition.durationFrames,
            closeTo(motion == RewardMotion.chestOpen ? 48 : 80, 0.1));
      }
    }
  });

  Future<LocalRewardRepository> launch(WidgetTester tester,
      {bool reduce = false, bool missed = false, bool topic = false}) async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    var date = DateTime(2026, 1, 1);
    final progress = LocalProgressRepository(store: store, now: () => date);
    Future<void> study() async {
      final q = (await MockQuizRepository().getQuestions('log_t1_q1')).first;
      await progress.saveQuizResult(QuizAttemptResult(
          quizId: 'log_t1_q1',
          topicId: 'log_t1',
          subjectId: 'sub_log',
          quizTitle: 'Test',
          answers: [
            AnsweredQuestion(question: q, selectedOptionId: q.correctOptionId)
          ],
          elapsed: Duration.zero));
    }

    if (topic) {
      for (final topicId in ['log_t1', 'log_t2']) {
        final nodes = await MockCatalogRepository(progressRepository: progress)
            .getTopics('sub_log');
        for (final lesson in nodes.firstWhere((t) => t.id == topicId).quizzes) {
          final id = lesson.id;
          final questions = await MockQuizRepository().getQuestions(id);
          await progress.saveQuizResult(QuizAttemptResult(
            quizId: id,
            topicId: topicId,
            subjectId: 'sub_log',
            quizTitle: id,
            answers: [
              for (final q in questions)
                AnsweredQuestion(
                    question: q, selectedOptionId: q.correctOptionId),
            ],
            elapsed: const Duration(minutes: 1),
          ));
        }
      }
    }
    final rewards = LocalRewardRepository(
      store: store,
      auth: auth,
      now: () => date,
      catalog: MockCatalogRepository(progressRepository: progress),
    );
    for (var i = 1; i <= 7; i++) {
      date = DateTime(2026, 1, i);
      await study();
      await rewards.checkIn();
    }
    if (missed) {
      await rewards.claim(null);
      date = DateTime(2026, 1, 9);
      await study();
      await rewards.checkIn();
    }
    await tester.runAsync(() async {
      for (final motion in [
        RewardMotion.diamondWallet,
        RewardMotion.diamondSpend,
        RewardMotion.week
      ]) {
        await AssetLottie(motion.path).load();
      }
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      builder: (_, child) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: child!,
      ),
      home: Scaffold(
          body: Builder(
              builder: (context) => Column(children: [
                    ListenableBuilder(
                        listenable: rewards,
                        builder: (_, __) => DiamondCount(rewards.state.balance,
                            wallet: rewards)),
                    for (final repair in [false, true])
                      TextButton(
                          onPressed: () => showGeneralDialog<void>(
                              context: context,
                              pageBuilder: (_, __, ___) => StreakChest(
                                  rewards: rewards,
                                  repair: repair,
                                  chest: topic
                                      ? (
                                          subjectId: 'sub_log',
                                          topicId: 'log_t2'
                                        )
                                      : null)),
                          child: Text(repair ? 'Bərpa' : 'Seriya')),
                  ]))),
    ));
    await tester.tap(find.text('Seriya'));
    await tester.pumpAndSettle();
    expect(find.text('Almaq üçün basıb saxla'), findsOneWidget);
    expect(find.text('Bağla'), findsNothing);
    expect(find.byKey(const Key('chest_balance')), findsNothing);
    return rewards;
  }

  Future<void> holdHint(WidgetTester tester) async {
    final hint = find.text('Almaq üçün basıb saxla');
    await tester.tap(hint);
    await tester.pumpAndSettle();
    expect(hint, findsOneWidget);
    final press = await tester.startGesture(tester.getCenter(hint));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await press.up();
  }

  final chest = find.byKey(const Key('hold_chest'));
  ChestArt art(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.byKey(const Key('chest_art'))).painter!
          as ChestArt;
  final diamonds = find
      .byWidgetPredicate((w) => w is CustomPaint && w.painter is BalanceFlight);
  final wallet = find.byKey(const ValueKey(RewardMotion.diamondWallet));

  testWidgets('Topic chest stays closed until claimed, even in reduced motion',
      (tester) async {
    final rewards = await launch(tester, reduce: true, topic: true);
    expect(art(tester).kind, Chest.legendary);
    expect(art(tester).open, 0);
    expect(wallet, findsNothing);
    await holdHint(tester);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 25);
    expect(chest, findsNothing);
    expect(find.text('25'), findsOneWidget);
    await tester.tap(find.text('Seriya'));
    await tester.pumpAndSettle();
    expect(art(tester).open, 1);
    expect(wallet, findsNothing);
    expect(rewards.state.balance, 25);
  });

  testWidgets('Repeated taps do not charge or open the chest', (tester) async {
    final rewards = await launch(tester);
    expect(find.textContaining('dəfə toxun'), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.tap(chest);
      await tester.pumpAndSettle();
      expect(rewards.state.balance, 0);
      expect(art(tester).hold, 0);
      expect(find.textContaining('dəfə toxun'), findsNothing);
    }
    await holdHint(tester);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, rewards.amount(null));
    expect(chest, findsNothing);
  });

  testWidgets('Early release, cancel and leaving the chest cancel the hold',
      (tester) async {
    final rewards = await launch(tester);
    for (final action in ['release', 'cancel', 'move']) {
      final press = await tester.startGesture(tester.getCenter(chest));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      expect(find.byKey(const Key('chest_hold_progress')), findsNothing);
      if (action == 'move') {
        await press.moveBy(const Offset(210, 0));
        await tester.pump(const Duration(seconds: 1));
      }
      if (action == 'cancel') {
        await press.cancel();
      } else {
        await press.up();
      }
      await tester.pumpAndSettle();
      expect(art(tester).open, 0);
      expect(diamonds, findsNothing);
      expect(rewards.state.balance, 0);
      expect(art(tester).hold, 0);
    }
  });

  testWidgets(
      'Portrait burst fills the screen and sends diamonds to the wallet',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await launch(tester);
    final burst = find
        .byWidgetPredicate((w) => w is CustomPaint && w.painter is ChestBurst);
    expect(tester.getSize(burst), const Size(390, 844));
    const channel = MethodChannel('hazirol/sounds');
    final messenger = tester.binding.defaultBinaryMessenger;
    final notes = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'play' &&
          Sfx.gemNotes.any((s) => s.path == call.arguments)) {
        notes.add(call.arguments as String);
      }
      return null;
    });
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Sfx.enabled.value = true;
    addTearDown(() {
      Sfx.enabled.value = false;
      messenger.setMockMethodCallHandler(channel, null);
    });
    await holdHint(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 850));
    expect(art(tester), isA<RevealChest>());
    expect(find.text('Almaq üçün basıb saxla'), findsNothing);
    expect(find.text('0'), findsOneWidget);
    expect(diamonds, findsNothing);
    await tester.pump(const Duration(milliseconds: 850));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 490));
    expect(chest, findsNothing);
    final stream = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is WalletDiamondFlight);
    expect(stream, findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(notes, isEmpty);
    for (int i = 1; i <= 10; i++) {
      await tester.pump(Duration(milliseconds: i == 1 ? 50 : 100));
      expect(find.text('$i'), findsOneWidget);
      expect(notes, hasLength(i));
    }
    await tester.pumpAndSettle();
    expect(stream, findsNothing);
    expect(notes.last, Sfx.gemNotes.last.path);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('A full hold starts a single reveal and returns automatically',
      (tester) async {
    final rewards = await launch(tester);
    final press = await tester.startGesture(tester.getCenter(chest));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(art(tester).open, 0);
    await tester.pump(const Duration(milliseconds: 50));
    await press.up();
    await tester.pump();
    expect(art(tester).open, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(art(tester).open, inExclusiveRange(0, 1));
    await tester.tap(chest);
    await tester.pumpAndSettle();
    expect(chest, findsNothing);
    expect(rewards.state.balance, 10);
  });

  testWidgets('Reduced motion requires holding and skips the burst animation',
      (tester) async {
    final rewards = await launch(tester, reduce: true);
    await holdHint(tester);
    await tester.pumpAndSettle();
    expect(chest, findsNothing);
    expect(diamonds, findsNothing);
    expect(rewards.state.balance, 10);
    expect(find.byKey(const Key('chest_hold_progress')), findsNothing);
  });

  testWidgets('Daily diamonds can fund an explicit one-day repair',
      (tester) async {
    final rewards = await launch(tester, reduce: true, missed: true);
    final restore = find.byKey(const Key('repair_streak'));
    expect(restore, findsNothing);
    await holdHint(tester);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 20);
    await tester.tap(find.text('Bərpa'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(restore, findsNothing);
    expect(rewards.state.balance, 20);
    await tester.tap(find.text('Bərpa'));
    await tester.pumpAndSettle();
    expect(tester.widget<TactileButton>(restore).onPressed, isNotNull);
    await tester.ensureVisible(restore);
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(rewards.state.streak, 9);
    expect(rewards.state.balance, 0);
    expect(wallet, findsNothing);

    expect(restore, findsNothing);
    expect(find.byKey(const ValueKey(RewardMotion.repair)), findsOneWidget);
  });
}
