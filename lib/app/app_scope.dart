import 'package:flutter/widgets.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/quiz_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

class AppDependencies {
  AppDependencies({
    required this.rewards,
    required this.authRepository,
    required this.catalogRepository,
    required this.quizRepository,
    required this.progressRepository,
    required this.themeController,
    KeyValueStore? highlightStore,
    LeaderboardRepository? leaderboardRepository,
  })  : profileStore = highlightStore ?? MemoryKeyValueStore(),
        weeklyChanges = WeeklyChanges(highlightStore ?? MemoryKeyValueStore()),
        leaderboardRepository = leaderboardRepository ??
            MockLeaderboardRepository(
              auth: authRepository,
              rewards: rewards,
            );

  final RewardRepository rewards;
  final AuthRepository authRepository;
  final CatalogRepository catalogRepository;
  final QuizRepository quizRepository;
  final ProgressRepository progressRepository;
  final ThemeController themeController;
  final LeaderboardRepository leaderboardRepository;
  final WeeklyChanges weeklyChanges;
  final KeyValueStore profileStore;
}

/// Lightweight dependency container for the v2 app tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  final AppDependencies dependencies;

  static AppDependencies? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()?.dependencies;
  }

  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
