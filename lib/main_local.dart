import 'package:hazirol_mobile/features/rewards/demo/reward_demo.dart';
// Offline development entry point. Use demo credentials only.
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Sfx.init();
  AppHaptics.init();
  const box = 'izi_local';
  await GetStorage.init(box);
  final store = SecureHybridKeyValueStore(
    storage: GetStorage(box),
    protectedKeys: MockAuthRepository.protectedKeys,
  );
  await store.init();
  final authRepository = MockAuthRepository(store: store);
  unawaited(PushNotificationCoordinator(authRepository, store: store).init());
  late final LocalRewardRepository rewardRepository;
  final progressRepository = LocalProgressRepository(
    store: store,
    auth: authRepository,
    xpMultiplier: () =>
        rewardRepository.state.isXpBoostActive(DateTime.now()) ? 2 : 1,
  );
  final catalogRepository = MockCatalogRepository(
    progressRepository: progressRepository,
  );
  final quizRepository = MockQuizRepository();
  rewardRepository = LocalRewardRepository(
    store: store,
    auth: authRepository,
    catalog: catalogRepository,
  );
  final leaderboardRepository = MockLeaderboardRepository(
    auth: authRepository,
    rewards: rewardRepository,
    weeklyXp: () => progressRepository.weeklyXp,
  );
  final themeController = ThemeController(store: store);

  runApp(
    HazirolApp(
      dependencies: AppDependencies(
        rewardDemoBuilder: (_) => const RewardDemo(),
        rewards: rewardRepository,
        authRepository: authRepository,
        catalogRepository: catalogRepository,
        quizRepository: quizRepository,
        progressRepository: progressRepository,
        themeController: themeController,
        highlightStore: store,
        leaderboardRepository: leaderboardRepository,
      ),
    ),
  );
}
