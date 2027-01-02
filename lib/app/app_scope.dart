import 'package:hazirol_mobile/core/streak_icon.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_extras_repository.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'package:hazirol_mobile/features/energy/pro_purchase_coordinator.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:flutter/widgets.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/core/design_system/theme_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_games_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_leaderboard_repository.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/games_repository.dart';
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
    this.rewardDemoBuilder,
    this.socialRepository,
    this.extrasRepository,
    EnergyController? energyController,
    KeyValueStore? highlightStore,
    LeaderboardRepository? leaderboardRepository,
    GamesRepository? gamesRepository,
  })  : _energyController = energyController,
        _gamesRepository = gamesRepository,
        profileStore = highlightStore ?? MemoryKeyValueStore(),
        weeklyChanges = WeeklyChanges(highlightStore ?? MemoryKeyValueStore()),
        leaderboardRepository = leaderboardRepository ??
            MockLeaderboardRepository(
              auth: authRepository,
              rewards: rewards,
              weeklyXp: () => progressRepository is LocalProgressRepository
                  ? progressRepository.weeklyXp
                  : 0,
            );

  void _clearInactiveFollows() {
    final active = authRepository.currentUser?.id;
    _follows.removeWhere((id, statuses) {
      if (id == active) return false;
      for (final status in statuses.values) {
        status.dispose();
      }
      return true;
    });
    if (_follows.isEmpty) {
      authRepository.changes.removeListener(_clearInactiveFollows);
    }
  }

  final WidgetBuilder? rewardDemoBuilder;
  final RewardRepository rewards;
  final AuthRepository authRepository;
  final CatalogRepository catalogRepository;
  final QuizRepository quizRepository;
  final ProgressRepository progressRepository;
  final ThemeController themeController;
  final LeaderboardRepository leaderboardRepository;
  final ApiSocialRepository? socialRepository;
  final ApiExtrasRepository? extrasRepository;
  final EnergyController? _energyController;
  final GamesRepository? _gamesRepository;
  final WeeklyChanges weeklyChanges;
  final outfitRevision = ValueNotifier<int>(0);
  final KeyValueStore profileStore;
  final _follows = <String, Map<String, ValueNotifier<bool>>>{};
  ValueNotifier<bool> followStatus(String userId, String personId) {
    if (_follows.isEmpty && authRepository is MockAuthRepository) {
      authRepository.changes.addListener(_clearInactiveFollows);
    }
    final key = 'profile.following.$userId';
    final statuses = _follows.putIfAbsent(userId, () => {});
    return statuses.putIfAbsent(personId, () {
      final signal = ValueNotifier(
          profileStore.read<List>(key)?.contains(personId) ?? false);
      signal.addListener(() {
        final ids = Set<String>.from(profileStore.read<List>(key) ?? const []);
        if (signal.value) {
          ids.add(personId);
        } else {
          ids.remove(personId);
        }
        profileStore.write(key, ids.toList());
      });
      return signal;
    });
  }

  late final streakIcon = StreakIconController(
    profileStore,
    () => authRepository.currentUser?.id,
    () => rewards.state,
  );

  late final studyPreferences = StudyPreferences(
    profileStore,
    authRepository,
    fetchRemote: authRepository is ApiAuthRepository &&
            (authRepository as ApiAuthRepository).syncPostLoginWithServer
        ? (authRepository as ApiAuthRepository).fetchPreferences
        : null,
    saveRemote: authRepository is ApiAuthRepository &&
            (authRepository as ApiAuthRepository).syncPostLoginWithServer
        ? (authRepository as ApiAuthRepository).updatePreferences
        : null,
  );
  late final avatars = AvatarStore(profileStore, auth: authRepository);
  late final achievements = AchievementStore(profileStore);
  late final proPurchases = ProPurchaseCoordinator(this);
  late final energy =
      _energyController ?? EnergyController(profileStore, auth: authRepository);
  late final GamesRepository gamesRepository = _gamesRepository ??
      MockGamesRepository(
        store: profileStore,
        auth: authRepository,
        progress: progressRepository,
        catalog: catalogRepository,
        rewards: rewards,
        energyProvider: () => energy,
      );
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
