import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/app/hazirol_app.dart';
import 'package:hazirol_mobile/app/izi_launch.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_catalog_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_quiz_repository.dart';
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
    syncPostLoginWithServer: false,
  );
  unawaited(PushNotificationCoordinator(authRepository).init());
  final progressRepository = LocalProgressRepository(
    store: store,
    auth: authRepository,
  );
  final catalogRepository = MockCatalogRepository(
    progressRepository: progressRepository,
  );
  final quizRepository = MockQuizRepository();
  final rewardRepository = LocalRewardRepository(
    store: store,
    auth: authRepository,
    catalog: catalogRepository,
  );
  final leaderboardRepository = MockLeaderboardRepository(
    auth: authRepository,
    rewards: rewardRepository,
  );
  final themeController = ThemeController(store: store);

  runApp(
    IziLaunch(
        child: HazirolApp(
      dependencies: AppDependencies(
        rewards: rewardRepository,
        authRepository: authRepository,
        catalogRepository: catalogRepository,
        quizRepository: quizRepository,
        progressRepository: progressRepository,
        themeController: themeController,
        highlightStore: store,
        leaderboardRepository: leaderboardRepository,
      ),
    )),
  );
}
