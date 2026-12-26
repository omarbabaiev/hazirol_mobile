import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';

class _FakeGetStorage implements GetStorage {
  final Map<String, dynamic> _data = {};

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingDeleteSecureStorage extends FlutterSecureStorage {
  const _FailingDeleteSecureStorage();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw StateError('Keychain locked');
  }
}

void main() {
  test('All-blank attempt does not count as completed quiz until answered',
      () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final questions = await MockQuizRepository().getQuestions('inf_t1_q1');

    await progress.saveQuizResult(QuizAttemptResult(
      attemptId: 'blank1',
      quizId: 'inf_t1_q1',
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Say sistemləri',
      elapsed: const Duration(seconds: 10),
      answers: [
        for (final q in questions)
          AnsweredQuestion(question: q, selectedOptionId: '', outcome: 'BLANK'),
      ],
    ));
    expect(progress.getCompletedQuizzesCount(), 0);

    await progress.saveQuizResult(QuizAttemptResult(
      attemptId: 'ans1',
      quizId: 'inf_t1_q1',
      topicId: 'inf_t1',
      subjectId: 'sub_inf',
      quizTitle: 'Say sistemləri',
      elapsed: const Duration(seconds: 15),
      answers: [
        AnsweredQuestion(
            question: questions.first,
            selectedOptionId: questions.first.correctOptionId),
        for (final q in questions.skip(1))
          AnsweredQuestion(question: q, selectedOptionId: '', outcome: 'BLANK'),
      ],
    ));
    expect(progress.getCompletedQuizzesCount(), 1);
  });

  test('deleteLocalAccount removes weekly/league keys across previous tracks',
      () async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle(trackId: 'track_a');
    final user = auth.currentUser!;
    final key = user.accountKey;
    await store.write('course_history_${user.id}', ['track_a', 'track_b']);
    await store.write('weekly_changes:$key|track_a', {'old': 1});
    await store.write('league_changes:$key|track_a', {'old': 2});
    await auth.updateActiveTrack('track_b');
    await store.write('weekly_changes:$key|track_b', {'cur': 3});

    await auth.deleteLocalAccount(key);
    expect(store.read<Map>('weekly_changes:$key|track_a'), isNull);
    expect(store.read<Map>('league_changes:$key|track_a'), isNull);
    expect(store.read<Map>('weekly_changes:$key|track_b'), isNull);
  });

  test(
      'SecureHybridKeyValueStore.remove surfaces delete errors and keeps cache',
      () async {
    final store = SecureHybridKeyValueStore(
      storage: _FakeGetStorage(),
      secureStorage: const _FailingDeleteSecureStorage(),
      protectedKeys: const {'secret_profile'},
    );
    await store.write('secret_profile', 'saved');
    await expectLater(store.remove('secret_profile'), throwsStateError);
    expect(store.read<String>('secret_profile'), 'saved');
  });

  testWidgets('TactileButton chooses high-contrast ink for subject accents',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: const Scaffold(
        body: Column(
          children: [
            TactileButton(
              label: 'Logic CTA',
              backgroundColor: Color(0xFF0EA5E9),
              onPressed: _noop,
            ),
            TactileButton(
              label: 'Info CTA',
              backgroundColor: Color(0xFF7C3AED),
              onPressed: _noop,
            ),
          ],
        ),
      ),
    ));

    final logicText = tester.widget<Text>(find.text('Logic CTA'));
    final infoText = tester.widget<Text>(find.text('Info CTA'));
    expect(logicText.style?.color, AppColors.darkBackground);
    expect(infoText.style?.color, Colors.white);
  });

  testWidgets('Shop exposes energy refill and Energy ad card shows TEZLİKLƏ',
      (tester) async {
    final store = MemoryKeyValueStore();
    final auth = MockAuthRepository(store: store);
    await auth.signInWithGoogle();
    final progress = LocalProgressRepository(store: store, auth: auth);
    final catalog = MockCatalogRepository(progressRepository: progress);
    final rewards =
        LocalRewardRepository(store: store, auth: auth, catalog: catalog);
    final deps = AppDependencies(
      rewards: rewards,
      authRepository: auth,
      catalogRepository: catalog,
      quizRepository: MockQuizRepository(),
      progressRepository: progress,
      themeController: ThemeController(store: store),
      highlightStore: store,
    );

    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.dark(), home: const ShopScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop_energy_refill_card')), findsOneWidget);

    final refill = find.byKey(const Key('shop_energy_refill_card'));
    await tester.ensureVisible(refill);
    await tester.pumpAndSettle();
    await tester.tap(refill);
    await tester.pumpAndSettle();
    expect(find.byType(EnergyScreen), findsOneWidget);
    expect(find.text('TEZLİKLƏ'), findsOneWidget);
    expect(find.byKey(const Key('energy_watch_ad_card')), findsOneWidget);
    expect(
        find.descendant(
          of: find.byKey(const Key('energy_refill_card')),
          matching: find.text('${rewards.energyRefillCost}'),
        ),
        findsOneWidget);
  });
}

void _noop() {}
