import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

void main() {
  late MemoryKeyValueStore store;
  late MockAuthRepository auth;
  late LocalProgressRepository progress;
  late DateTime now;
  late LocalRewardRepository rewards;

  LocalRewardRepository create() => LocalRewardRepository(
        store: store,
        auth: auth,
        catalog: MockCatalogRepository(progressRepository: progress),
        now: () => now,
      );

  setUp(() async {
    now = DateTime(2026, 12, 30, 23, 59);
    store = MemoryKeyValueStore();
    auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    progress =
        LocalProgressRepository(store: store, auth: auth, now: () => now);
    rewards = create();
    await rewards.checkIn();
  });

  test('Legacy quiz progress stays with the first signed-in account', () async {
    progress.dispose();
    await store.write('v2_quiz_progress', {
      'log_t2_q1': {
        'quizId': 'log_t2_q1',
        'attemptsCount': 1,
        'earnedStars': 2
      },
    });
    progress = LocalProgressRepository(store: store, auth: auth);
    expect(progress.getQuizProgress('log_t2_q1')?.earnedStars, 2);
    await auth.logout();
    await auth.signInWithApple();
    expect(progress.getQuizProgress('log_t2_q1'), isNull);
    await auth.logout();
    await auth.signInWithGoogle();
    expect(progress.getQuizProgress('log_t2_q1')?.earnedStars, 2);
  });

  test('Daily claims are serialized, persisted, and reset on local midnight',
      () async {
    final amounts =
        await Future.wait([rewards.claim(null), rewards.claim(null)]);
    expect(amounts, [10, 0]);
    rewards = create();
    expect(await rewards.claim(null), 0);
    expect(rewards.state.balance, 10);
    now = DateTime(2026, 12, 31);
    await rewards.checkIn();
    await rewards.checkIn();
    expect(rewards.state.streak, 2);
    expect(await rewards.claim(null), 10);
    expect(rewards.state.balance, 20);
    now = DateTime(2026, 12, 30);
    expect(await rewards.claim(null), 0);
    expect(rewards.state.streak, 2);
  });

  test('A one-day gap permits one repair, preserving other credits', () async {
    await rewards.claim(null);
    now = DateTime(2026, 12, 31);
    await rewards.checkIn();
    now = DateTime(2027, 1, 2);
    await rewards.checkIn();
    final day = rewards.state.day;
    expect(rewards.state.streak, 1);
    expect(rewards.state.repairedStreak, 4);
    expect(await rewards.repair(day: day), false);
    expect(rewards.state.balance, 10);
    await rewards.claim(null);
    expect(
        await Future.wait([rewards.repair(day: day), rewards.repair(day: day)]),
        [true, false]);
    rewards = create();
    expect(rewards.state.balance, 0);
    expect(rewards.state.streak, 4);
    expect(await rewards.claim(null), 0);
    now = DateTime(2027, 1, 3);
    await rewards.checkIn();
    expect(rewards.state.streak, 5);
  });

  test('An expired offer or multiple missed days cannot spend coins', () async {
    await rewards.claim(null);
    now = DateTime(2027, 1, 1);
    await rewards.claim(null);
    final offer = rewards.state;
    expect(offer.canRepair, true);
    now = DateTime(2027, 1, 2);
    expect(await rewards.repair(day: offer.day), false);
    await rewards.checkIn();
    expect(rewards.state.canRepair, false);
    now = DateTime(2027, 1, 5);
    await rewards.checkIn();
    expect(rewards.state.streak, 1);
    expect(await rewards.repair(day: rewards.state.day), false);
    expect(rewards.state.balance, 20);
  });

  test('Only unlocked milestones pay, once per account across restarts',
      () async {
    const chest = (subjectId: 'sub_log', topicId: 'log_t2');
    await expectLater(rewards.claim(chest), throwsStateError);
    for (final topic in ['log_t1', 'log_t2']) {
      final quiz = '${topic}_q1';
      final questions = await MockQuizRepository().getQuestions(quiz);
      expect(questions, isNotEmpty);
      await progress.saveQuizResult(QuizAttemptResult(
        quizId: quiz,
        topicId: topic,
        subjectId: chest.subjectId,
        quizTitle: quiz,
        answers: [
          for (final question in questions)
            AnsweredQuestion(
                question: question, selectedOptionId: question.correctOptionId)
        ],
        elapsed: const Duration(minutes: 1),
      ));
    }
    await expectLater(rewards.claim((subjectId: 'sub_log', topicId: 'log_t1')),
        throwsStateError);
    expect(await rewards.claim(chest), 25);
    expect(await rewards.claim(null), 10);
    now = DateTime(2026, 12, 31);
    await rewards.checkIn();
    expect(await create().claim(chest), 0);
    await auth.logout();
    await expectLater(rewards.claim(null), throwsStateError);
    await auth.signInWithApple();
    await rewards.checkIn();
    expect(rewards.state.balance, 0);
    expect(rewards.state.streak, 1);
    await expectLater(rewards.claim(chest), throwsStateError);
    expect(await rewards.claim(null), 10);
    await auth.logout();
    await auth.signInWithGoogle();
    expect(rewards.state.streak, 2);
    expect(rewards.state.balance, 35);
    expect(await rewards.claim(chest), 0);
  });
}
