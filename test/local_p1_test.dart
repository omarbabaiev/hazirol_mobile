import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';

class _DelayedStore extends MemoryKeyValueStore {
  @override
  Future<void> write(String key, dynamic value) async {
    await Future<void>.delayed(Duration.zero);
    await super.write(key, value);
  }
}

void main() {
  test('Social profiles survive restart and remain separate until deletion',
      () async {
    final store = MemoryKeyValueStore();
    var auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle(
        dailyGoalQuestions: 30, initialXp: 60, remindersEnabled: true);
    await auth.awardLocalXp(10);
    await auth.logout();
    await auth.signInWithApple(dailyGoalQuestions: 15);
    await auth.logout();
    auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    expect(auth.currentUser!.dailyGoalQuestions, 30);
    expect(auth.currentUser!.xpPoints, 70);
    expect(auth.currentUser!.remindersEnabled, isTrue);
    await auth.deleteLocalAccount(auth.currentUser!.accountKey);
    await auth.signInWithGoogle();
    expect(auth.currentUser!.dailyGoalQuestions, 10);
    await auth.signInWithApple();
    expect(auth.currentUser!.dailyGoalQuestions, 15);
    expect(auth.currentUser!.email, 'apple_user@hazirol.az');
  });

  test('Existing social session migrates before logout', () async {
    final store = MemoryKeyValueStore();
    final original = MockAuthRepository(store: MemoryKeyValueStore());
    await original.signInWithApple(dailyGoalQuestions: 25);
    await store.write('v2_user_profile', original.currentUser!.toJson());
    final auth = MockAuthRepository(store: store);
    await auth.logout();
    await auth.signInWithApple(dailyGoalQuestions: 10);
    expect(auth.currentUser!.dailyGoalQuestions, 25);
  });

  test('Queued energy cannot be spent from the next account', () async {
    final store = _DelayedStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final energy = EnergyController(store, auth: auth);
    addTearDown(energy.dispose);
    final first = energy.consume();
    final rejected = expectLater(energy.consume(), throwsStateError);
    await Future<void>.microtask(() {});
    await auth.logout();
    await first;
    await rejected;
    await auth.signInWithApple();
    expect(energy.state.current, 6);
    await energy.consume();
    expect(energy.state.current, 5);
  });

  test('Recommendation leaves a completed subject', () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    for (final topic in await catalog.getTopics('sub_inf')) {
      for (final quiz in topic.quizzes) {
        final questions = await MockQuizRepository().getQuestions(quiz.id);
        await progress.saveQuizResult(QuizAttemptResult(
            quizId: quiz.id,
            topicId: topic.id,
            subjectId: 'sub_inf',
            quizTitle: quiz.title,
            answers: [
              for (final q in questions)
                AnsweredQuestion(
                    question: q, selectedOptionId: q.correctOptionId)
            ],
            elapsed: Duration.zero,
            attemptId: quiz.id));
      }
    }
    final rec = (await catalog.getRecommendedStudy())!;
    expect(rec.subject.id, isNot('sub_inf'));
    expect(rec.topic.isCompleted, isFalse);
  });

  test('Concurrent energy writes preserve both spends and only one free claim',
      () async {
    final energy = EnergyController(_DelayedStore());
    addTearDown(energy.dispose);
    expect(energy.state.current, 6);
    expect(
        await Future.wait([energy.consume(), energy.consume()]), [true, true]);
    expect(energy.state.current, 4);
    expect(await Future.wait([energy.claimFree(), energy.claimFree()]), [5, 0]);
    expect(energy.state.current, 9);
    await Future.wait([energy.refillFull(), energy.consume()]);
    expect(energy.state.current, 24);
  });

  for (final delivered in [false, true]) {
    test('Restart during purchase, delivered = $delivered', () async {
      final store = MemoryKeyValueStore();
      final auth = MockAuthRepository(store: store);
      await auth.signInWithGoogle();
      final key = 'v3_rewards_${auth.currentUser!.accountKey}';
      final energyKey = 'v1_energy_${auth.currentUser!.accountKey}';
      final energy = EnergyController(store, auth: auth);
      final catalog = MockCatalogRepository(
          progressRepository:
              LocalProgressRepository(store: store, auth: auth));
      LocalRewardRepository fresh(KeyValueStore data) =>
          LocalRewardRepository(store: data, auth: auth, catalog: catalog);
      final rewards = fresh(store);
      await rewards.checkIn();
      await store.write(key, {...store.read<Map>(key)!, 'balance': 120});
      await energy.consume();
      final snapshot = MemoryKeyValueStore();
      await rewards.spendForEnergyRefill(
          canRefill: () => !energy.state.isFull,
          refill: () async {
            if (delivered) await energy.refillFull();
            for (final k in [key, energyKey]) {
              await snapshot.write(k, Map.of(store.read<Map>(k)!));
            }
            if (!delivered) await energy.refillFull();
          });
      final restarted = fresh(snapshot);
      expect(restarted.state.balance, delivered ? 60 : 120);
      await restarted.checkIn();
      await fresh(snapshot).checkIn();
      expect(fresh(snapshot).state.balance, delivered ? 60 : 120);
      expect(EnergyController(snapshot, auth: auth).state.current,
          delivered ? 25 : 5);
    });
  }
}
