import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/feed/feed_screen.dart';
import 'package:hazirol_mobile/features/leaderboard/leaderboard_screen.dart';
import 'package:hazirol_mobile/features/onboarding/welcome_screen.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/rewards/rewards_screen.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class _AppTextScaler extends TextScaler {
  const _AppTextScaler(this.system, this.layoutScale);

  final TextScaler system;
  final double layoutScale;

  // Compensate for the outer transform so it doesn't scale text twice.
  @override
  double scale(double fontSize) => system.scale(fontSize) * 1.04 / layoutScale;

  @override
  double get textScaleFactor => scale(14) / 14;
}

class HazirolApp extends StatefulWidget {
  const HazirolApp({
    super.key,
    required this.dependencies,
  });

  final AppDependencies dependencies;

  @override
  State<HazirolApp> createState() => _HazirolAppState();
}

class _HazirolAppState extends State<HazirolApp> with WidgetsBindingObserver {
  AppDependencies get dependencies => widget.dependencies;
  final _navigatorKey = GlobalKey<NavigatorState>();
  Timer? _midnight;
  String? _checkedInUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    dependencies.authRepository.changes.addListener(_onAuthChanged);
    _checkInIfSessionChanged();
  }

  @override
  void didUpdateWidget(HazirolApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dependencies == dependencies) return;
    oldWidget.dependencies.authRepository.changes
        .removeListener(_onAuthChanged);
    dependencies.authRepository.changes.addListener(_onAuthChanged);
    _checkedInUserId = null;
    _checkInIfSessionChanged();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _midnight?.cancel();
    if (state == AppLifecycleState.resumed) _checkIn();
  }

  void _onAuthChanged() {
    final msg = dependencies.authRepository.takeSessionMessage();
    if (msg != null && msg.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final overlay = _navigatorKey.currentState?.overlay;
        if (overlay != null && overlay.mounted) {
          showIziNotice(overlay.context, msg);
        }
      });
    }
    _checkInIfSessionChanged();
  }

  void _checkInIfSessionChanged() {
    if (!dependencies.authRepository.isAuthenticated) {
      _midnight?.cancel();
      if (_checkedInUserId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !dependencies.authRepository.isAuthenticated) {
            _navigatorKey.currentState?.popUntil((route) => route.isFirst);
          }
        });
      }
      _checkedInUserId = null;
      return;
    }
    final userId = dependencies.authRepository.currentUser?.id;
    if (userId != null && userId == _checkedInUserId) return;
    _checkedInUserId = userId;
    if (dependencies.authRepository is MockAuthRepository) {
      dependencies.profileStore.remove(OnboardingController.draftKey);
    }
    _checkIn();
  }

  void _checkIn() {
    _midnight?.cancel();
    if (!dependencies.authRepository.isAuthenticated) return;
    final now = BakuClock.now();
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), _checkIn);
    dependencies.rewards.checkIn().catchError((Object error) {
      if (kDebugMode) {
        debugPrint('Daily check-in failed: $error');
      }
    });
    dependencies.energy.sync();
    unawaited(dependencies.studyPreferences.syncFromRemote());
  }

  @override
  void dispose() {
    _midnight?.cancel();
    dependencies.authRepository.changes.removeListener(_onAuthChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: dependencies,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          dependencies.authRepository.changes,
          dependencies.rewards,
          dependencies.progressRepository.changes,
        ]),
        builder: (context, _) {
          final isAuthenticated = dependencies.authRepository.isAuthenticated;
          final rewardState = dependencies.rewards.state;
          final goalTarget = rewardState
              .goalFor(
                  dependencies.authRepository.currentUser?.dailyGoalQuestions ??
                      10)
              .clamp(1, 200);
          final goalReady = isAuthenticated &&
              dependencies.rewards is GoalRewardRepository &&
              !rewardState.goalClaimed &&
              dependencies.progressRepository.getDailySolvedCount() >=
                  goalTarget;

          final profile = AppDestination(
            id: 'profile',
            label: 'Profil',
            icon: PhosphorIconsDuotone.userCircle,
            activeIcon: PhosphorIconsFill.userCircle,
            svgAsset: AppIconAssets.navProfile,
            activeSvgAsset: AppIconAssets.navProfileActive,
            builder: (_) => const ProfileScreen(),
          );
          return MaterialApp(
            title: 'Hazır Ol',
            navigatorKey: _navigatorKey,
            debugShowCheckedModeBanner: false,
            themeMode: ThemeMode.dark,
            theme: AppTheme.dark(),
            darkTheme: AppTheme.dark(),
            builder: (context, child) {
              const scale = 1.1;
              return LayoutBuilder(
                builder: (context, constraints) {
                  if (!constraints.hasBoundedWidth ||
                      !constraints.hasBoundedHeight) {
                    return child ?? const SizedBox.shrink();
                  }
                  final logicalWidth = constraints.maxWidth / scale;
                  final logicalHeight = constraints.maxHeight / scale;
                  final mq = MediaQuery.of(context);
                  final scaledMq = mq.copyWith(
                    textScaler: _AppTextScaler(mq.textScaler, scale),
                    size: Size(logicalWidth, logicalHeight),
                    padding: mq.padding / scale,
                    viewPadding: mq.viewPadding / scale,
                    viewInsets: mq.viewInsets / scale,
                    devicePixelRatio: mq.devicePixelRatio * scale,
                  );
                  return OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: logicalWidth,
                    maxWidth: logicalWidth,
                    minHeight: logicalHeight,
                    maxHeight: logicalHeight,
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.topLeft,
                      child: MediaQuery(
                        data: scaledMq,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  );
                },
              );
            },
            home: isAuthenticated
                ? AppShell(
                    key: ValueKey<String?>(
                      dependencies.authRepository.currentUser?.id,
                    ),
                    destinations: [
                      AppDestination(
                        id: 'subjects',
                        label: 'Fənlər',
                        icon: PhosphorIconsDuotone.house,
                        activeIcon: PhosphorIconsFill.house,
                        svgAsset: AppIconAssets.navHome,
                        activeSvgAsset: AppIconAssets.navHome,
                        builder: (_) => const SubjectsScreen(),
                      ),
                      AppDestination(
                        id: 'rewards',
                        label: 'Tapşırıqlar',
                        icon: PhosphorIconsDuotone.treasureChest,
                        activeIcon: PhosphorIconsFill.treasureChest,
                        svgAsset: AppIconAssets.navChest,
                        activeSvgAsset: AppIconAssets.navChest,
                        showBadge: !rewardState.dailyClaimed ||
                            rewardState.canRepair ||
                            goalReady,
                        builder: (_) => const RewardsScreen(),
                      ),
                      AppDestination(
                        id: 'leaderboard',
                        label: 'Liderlər',
                        icon: PhosphorIconsDuotone.trophy,
                        activeIcon: PhosphorIconsFill.trophy,
                        svgAsset: AppIconAssets.navLeaderboard,
                        activeSvgAsset: AppIconAssets.navLeaderboardActive,
                        builder: (_) => const LeaderboardScreen(),
                      ),
                      AppDestination(
                        id: 'feed',
                        label: 'Lent',
                        icon: PhosphorIconsDuotone.chatCircle,
                        activeIcon: PhosphorIconsFill.chatCircle,
                        svgAsset: AppIconAssets.navFeed,
                        builder: (_) => const FeedScreen(),
                      ),
                      profile,
                    ],
                    moreItems: [
                      AppDestination(
                          id: 'shop',
                          label: 'Mağaza',
                          icon: Icons.storefront,
                          activeIcon: Icons.storefront,
                          builder: (_) => const ShopScreen()),
                    ],
                  )
                : const WelcomeScreen(),
          );
        },
      ),
    );
  }
}
