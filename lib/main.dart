import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/home_widgets.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_catalog_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_games_repository.dart';
import 'package:hazirol_mobile/data/api/api_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Sfx.init();
  AppHaptics.init();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase initialization skipped: $e');
    }
  }

  final store = SecureHybridKeyValueStore();
  await store.init();
  final authRepository = ApiAuthRepository(
    store: store,
    syncPostLoginWithServer: true,
  );

  final progressRepository = ApiProgressRepository(
    client: authRepository.client,
    auth: authRepository,
    store: store,
  );
  unawaited(PushNotificationCoordinator(authRepository, store: store).init());
  final catalogRepository = ApiCatalogRepository(
    client: authRepository.client,
    auth: authRepository,
    progressRepository: progressRepository,
    store: store,
  );
  final quizRepository = ApiQuizRepository(client: authRepository.client);
  final rewardRepository = ApiRewardRepository(
    client: authRepository.client,
    store: store,
    auth: authRepository,
    catalog: catalogRepository,
    onDailySolvedSynced: progressRepository.observeRewardDailySolved,
  );
  final energyController = ApiEnergyController(
    client: authRepository.client,
    store: store,
    auth: authRepository,
    onWalletChanged: rewardRepository.refreshDiamonds,
  );
  final leaderboardRepository = ApiLeaderboardRepository(
    client: authRepository.client,
    auth: authRepository,
  );
  final socialRepository = ApiSocialRepository(client: authRepository.client);
  final extrasRepository = ApiExtrasRepository(client: authRepository.client);
  final gamesRepository = ApiGamesRepository(
    client: authRepository.client,
    store: store,
    auth: authRepository,
  );
  AppLifecycleListener(
      onResume: () => energyController.refreshRemote(force: true));
  bindHomeWidgets(
    authRepository,
    progressRepository,
    rewardRepository,
    extras: extrasRepository,
  );
  final themeController = ThemeController(store: store);

  final dependencies = AppDependencies(
    rewards: rewardRepository,
    authRepository: authRepository,
    catalogRepository: catalogRepository,
    quizRepository: quizRepository,
    progressRepository: progressRepository,
    themeController: themeController,
    highlightStore: store,
    leaderboardRepository: leaderboardRepository,
    socialRepository: socialRepository,
    extrasRepository: extrasRepository,
    energyController: energyController,
    gamesRepository: gamesRepository,
  );
  dependencies.proPurchases.start();
  runApp(HazirolApp(dependencies: dependencies));
}
