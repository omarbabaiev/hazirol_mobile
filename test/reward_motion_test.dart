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
    final progress = LocalProgressRepository(store: store);
    if (topic) {
      for (final topicId in ['log_t1', 'log_t2']) {
        final id = '${topicId}_q1';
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
    final rewards = LocalRewardRepository(
      store: store,
      auth: auth,
      now: () => date,
      catalog: MockCatalogRepository(progressRepository: progress),
    );
    for (var i = 1; i <= 7; i++) {
      date = DateTime(2026, 1, i);
      await rewards.checkIn();
    }
    if (missed) {
      await rewards.claim(null);
      date = DateTime(2026, 1, 9);
      await rewards.checkIn();
    }
    await tester.runAsync(() async {
      for (final motion in [
        RewardMotion.chestIdle,
        RewardMotion.chestOpen,
        RewardMotion.chestPress,
        RewardMotion.burst,
        RewardMotion.coin,
        RewardMotion.legendaryChest,
        RewardMotion.coinWallet,
        RewardMotion.coinSpend,
        RewardMotion.week
      ]) {
        await AssetLottie(motion.path).load();
      }
    });
    await tester.pumpWidget(MaterialApp(
      builder: (_, child) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: child!,
      ),
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => Dialog(
                          child: SingleChildScrollView(
                        child: StreakChest(
                          rewards: rewards,
                          chest: topic
                              ? (subjectId: 'sub_log', topicId: 'log_t2')
                              : null,
                        ),
                      )),
                    ),
                    child: const Text('Seriya'),
                  ))),
    ));
    await tester.tap(find.text('Seriya'));
    await tester.pumpAndSettle();
    expect(
        find.text(topic ? 'Mövzu sandığı' : '${missed ? 1 : 7} günlük seriya'),
        findsOneWidget);
    return rewards;
  }

  final chest = find.byKey(const Key('hold_chest'));
  final burst = find.byKey(const ValueKey(RewardMotion.burst));
  final coins = find.byKey(const ValueKey(RewardMotion.coin));
  final wallet = find.byKey(const ValueKey(RewardMotion.coinWallet));
  final spend = find.byKey(const ValueKey(RewardMotion.coinSpend));

  testWidgets('Topic chest stays closed until claimed, even in reduced motion',
      (tester) async {
    final rewards = await launch(tester, reduce: true, topic: true);
    final rare = find.byKey(const ValueKey(RewardMotion.legendaryChest));
    expect(tester.widget<LottieBuilder>(rare).controller!.value, 0);
    expect(wallet, findsNothing);
    await tester.tap(chest);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 25);
    expect(tester.widget<LottieBuilder>(rare).controller!.value, 1);
    expect(wallet, findsOneWidget);
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seriya'));
    await tester.pumpAndSettle();
    expect(tester.widget<LottieBuilder>(rare).controller!.value, 1);
    expect(wallet, findsNothing);
    expect(rewards.state.balance, 25);
  });

  testWidgets('Early release, cancel and leaving the chest cancel the hold',
      (tester) async {
    final rewards = await launch(tester);
    for (final action in ['release', 'cancel', 'move']) {
      final press = await tester.startGesture(tester.getCenter(chest));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
      expect(burst, findsNothing);
      expect(coins, findsNothing);
      expect(rewards.state.balance, 0);
      expect(
          find.byKey(const ValueKey(RewardMotion.chestIdle)), findsOneWidget);
    }
  });

  testWidgets('A full hold starts a single reveal and leaves the chest open',
      (tester) async {
    await launch(tester);
    final press = await tester.startGesture(tester.getCenter(chest));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(burst, findsNothing);
    await tester.pump(const Duration(milliseconds: 50));
    await press.up();
    await tester.pump();
    expect(tester.widget<LottieBuilder>(coins).controller!.value, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<LottieBuilder>(coins).controller!.value,
        inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(burst, findsOneWidget);
    expect(tester.widget<LottieBuilder>(burst).controller!.isCompleted, isTrue);
    await tester.tap(chest);
    await tester.pump();
    expect(tester.widget<LottieBuilder>(burst).controller!.isCompleted, isTrue);
    await tester.tap(find.text('Davam et'));
    await tester.pumpAndSettle();
    expect(chest, findsNothing);
  });

  testWidgets('Reduced motion opens on tap and skips the burst animation',
      (tester) async {
    final rewards = await launch(tester, reduce: true);
    await tester.tap(chest);
    await tester.pumpAndSettle();
    expect(tester.widget<LottieBuilder>(burst).controller!.value, 1);
    expect(coins, findsNothing);
    expect(rewards.state.balance, 10);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Daily coins can fund an explicit one-day repair',
      (tester) async {
    final rewards = await launch(tester, reduce: true, missed: true);
    final restore = find.byKey(const Key('repair_streak'));
    expect(tester.widget<FilledButton>(restore).onPressed, isNull);
    await tester.tap(chest);
    await tester.pumpAndSettle();
    expect(rewards.state.balance, 20);
    expect(wallet, findsOneWidget);
    expect(spend, findsNothing);
    await tester.ensureVisible(restore);
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(find.text('9 günlük seriya'), findsOneWidget);
    expect(rewards.state.balance, 0);
    expect(wallet, findsNothing);
    expect(spend, findsOneWidget);
    expect(restore, findsNothing);
    expect(find.byKey(const ValueKey(RewardMotion.repair)), findsOneWidget);
  });
}
