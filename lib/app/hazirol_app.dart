import '../features/profile/referral_result.dart';
import '../features/profile/profile_invite.dart' show parseProfileDeepLink;
import '../features/profile/public_profile_screen.dart';
import '../data/api/api_social_repository.dart'
    show SocialPerson, SocialPreferences;
import '../core/network/push_notifications.dart';
import '../features/notifications/notification_dispatcher.dart';
import '../features/profile/weekly_report.dart';
import '../features/profile/settings/subscription_notice.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'dart:async';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/feed/feed_screen.dart';
import 'package:hazirol_mobile/features/leaderboard/leaderboard_screen.dart';
import 'package:hazirol_mobile/features/onboarding/welcome_screen.dart';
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
  Timer? _tokenRefresh;
  Timer? _sessionHeartbeat;
  String? _scheduledRefreshForToken;
  String? _checkedInUserId;
  bool _sessionAlertOpen = false;
  final _applyingReferrals = <String>{};
  ({String? username, String? userId})? _pendingProfileLink;
  bool _openingProfileLink = false;
  static const _unclaimedReferral = 'unclaimed_referral_link';
  static const _sessionHeartbeatInterval = Duration(seconds: 45);

  void _handleDeepLink(String? route) {
    _captureReferral(route);
    final profileTarget = parseProfileDeepLink(route);
    if (profileTarget != null) {
      _pendingProfileLink = profileTarget;
      unawaited(_openPendingProfileLink());
    }
  }

  Future<void> _openPendingProfileLink() async {
    final target = _pendingProfileLink;
    if (target == null || _openingProfileLink) return;
    final auth = dependencies.authRepository;
    final social = dependencies.socialRepository;
    if (!auth.isAuthenticated || social == null) return;
    final nav = _navigatorKey.currentState;
    if (nav == null) return;

    _pendingProfileLink = null;
    _openingProfileLink = true;
    try {
      final SocialPerson initial;
      if (target.userId != null) {
        initial = SocialPerson(userId: target.userId!, displayName: '');
      } else {
        final profile =
            await social.getPublicProfileByUsername(target.username!);
        initial = SocialPerson(
          userId: profile.userId,
          displayName: profile.displayName,
          username: profile.username,
          photoFileId: profile.photoFileId,
          avatar: profile.avatar,
          totalXp: profile.totalXp,
          rankTier: profile.rankTier,
          rankLabel: profile.rankLabel,
          isFollowing: profile.isFollowing,
          followsMe: profile.followsMe ?? false,
          mutualFriendsCount: profile.mutualFriendsCount,
        );
      }
      if (!mounted || !auth.isAuthenticated) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !auth.isAuthenticated) return;
        _navigatorKey.currentState?.push(MaterialPageRoute<void>(
          builder: (_) => PublicProfileScreen(social: social, initial: initial),
        ));
      });
    } on ApiException catch (e) {
      final overlay = _navigatorKey.currentState?.overlay;
      if (overlay != null && overlay.mounted) {
        showIziNotice(
          overlay.context,
          e.status == 404 ? 'Bu profil tapılmadı.' : e.message,
        );
      }
    } catch (e) {
      logIgnoredError('hazirol_app.open_profile_link', e);
    } finally {
      _openingProfileLink = false;
      if (_pendingProfileLink != null && mounted && auth.isAuthenticated) {
        unawaited(_openPendingProfileLink());
      }
    }
  }

  void _captureReferral(String? route) {
    if (route == null || route.isEmpty) return;
    final uri = Uri.tryParse(route);
    if (uri == null) return;
    if (uri.hasAuthority &&
        (uri.scheme != 'https' || uri.host != 'hazirol.az')) {
      return;
    }
    final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (parts.length != 2 ||
        parts.first != 'i' ||
        !RegExp(r'^[A-Za-z0-9_-]{1,32}$').hasMatch(parts.last)) {
      return;
    }
    final code = parts.last;
    final id = dependencies.authRepository.currentUser?.id;
    final key = id == null
        ? _unclaimedReferral
        : ApiAuthRepository.pendingReferralKey(id);
    unawaited(
      dependencies.profileStore.write(key, code).then((_) {
        if (mounted) {
          unawaited(_applyPendingReferral());
        }
      }),
    );
  }

  Future<void> _applyPendingReferral() async {
    final auth = dependencies.authRepository;
    if (auth is! ApiAuthRepository ||
        !auth.syncPostLoginWithServer ||
        !auth.isAuthenticated) {
      return;
    }
    final userId = auth.currentUser?.id;
    if (userId == null || !_applyingReferrals.add(userId)) return;
    final store = dependencies.profileStore;
    final key = ApiAuthRepository.pendingReferralKey(userId);
    final unclaimed = store.read<String>(_unclaimedReferral);
    final code = unclaimed ?? store.read<String>(key);
    if (code == null || code.isEmpty) {
      _applyingReferrals.remove(userId);
      return;
    }
    Future<void> clearIfUnchanged() async {
      if (store.read<String>(key) == code) {
        await store.remove(key);
      }
    }

    String message;
    var success = false;
    try {
      if (unclaimed != null) {
        // Only the first authenticated account can claim a signed-out link.
        await Future.wait([
          store.remove(_unclaimedReferral),
          store.write(key, code),
        ]);
      }
      await auth.waitUntilBootstrapped();
      if (!mounted || auth.currentUser?.id != userId) return;
      final result =
          await (dependencies.extrasRepository?.applyReferralCode(code) ??
              auth.client.post(
                ApiConstants.billingReferralApply,
                auth: true,
                body: {'code': code},
              ));
      if (!mounted || auth.currentUser?.id != userId) return;
      await clearIfUnchanged();
      final outcome = referralResult(result);
      success = outcome.rewarded;
      message = outcome.message;
      if (success) {
        unawaited(
          dependencies.rewards.refreshDiamonds().catchError((Object e) =>
              logIgnoredError(
                  'hazirol_app.apply_referral.refresh_diamonds', e)),
        );
      }
    } on ApiException catch (e) {
      if (auth.currentUser?.id != userId) return;
      if (e.status == 400 || e.status == 404 || e.status == 409) {
        await clearIfUnchanged();
      }
      message = e.message;
    } catch (_) {
      if (auth.currentUser?.id != userId) return;
      message = 'Dəvət tətbiq olunmadı. İnternet bağlantısını yoxlayın.';
    } finally {
      _applyingReferrals.remove(userId);
      final next = store.read<String>(key);
      if (mounted &&
          auth.currentUser?.id == userId &&
          next != null &&
          next != code) {
        // A second link arrived while the previous request was in flight.
        unawaited(_applyPendingReferral());
      }
    }
    if (!mounted || auth.currentUser?.id != userId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || auth.currentUser?.id != userId) return;
      final overlay = _navigatorKey.currentState?.overlay;
      if (overlay != null && overlay.mounted) {
        showIziNotice(overlay.context, message, success: success);
      }
    });
  }

  void _syncIcon() => unawaited(dependencies.streakIcon.sync());

  void _bindIcon() {
    dependencies.rewards.addListener(_syncIcon);
    dependencies.authRepository.changes.addListener(_syncIcon);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncIcon();
    });
  }

  void _unbindIcon(AppDependencies deps) {
    deps.rewards.removeListener(_syncIcon);
    deps.authRepository.changes.removeListener(_syncIcon);
  }

  void _openWeekly() {
    if (!PushNotificationCoordinator.weeklyRequested.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !PushNotificationCoordinator.weeklyRequested.value) {
        return;
      }
      final user = dependencies.authRepository.currentUser;
      final nav = _navigatorKey.currentState;
      if (nav == null || user == null) return;
      PushNotificationCoordinator.weeklyRequested.value = false;
      final monday = BakuClock.monday(BakuClock.now()).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      dependencies.profileStore.write('weeklyBanner.${user.id}', monday);
      nav.push(MaterialPageRoute<void>(
          builder: (_) => WeeklyReport(
              previous: true,
              onPractice: () {
                PushNotificationCoordinator.studyRequested.value = true;
              })));
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _openPendingRoute() {
    final pending = PushNotificationCoordinator.routeRequested.value;
    if (pending == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = PushNotificationCoordinator.routeRequested.value;
      final nav = _navigatorKey.currentState;
      if (route == null ||
          nav == null ||
          !dependencies.authRepository.isAuthenticated) {
        return;
      }
      PushNotificationCoordinator.routeRequested.value = null;
      NotificationDispatcher.dispatch(
        route,
        navigator: nav,
        dependencies: dependencies,
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _syncEnergyReminder() {
    final push = PushNotificationCoordinator.active;
    if (push == null) return;
    final user = dependencies.authRepository.currentUser;
    if (!dependencies.authRepository.isAuthenticated || user == null) {
      unawaited(push.cancelScheduledExtras());
      return;
    }
    final state = dependencies.energy.state;
    final fullAt = state.isFull
        ? null
        : (state.fullAt ??
            DateTime.now().add(state.timeUntilFull(DateTime.now(), state.interval)));
    unawaited(push.syncEnergyFullReminder(
      userId: user.id,
      fullAt: fullAt,
      isFull: state.isFull,
    ));
  }

  void _bindPushActions() {
    final push = PushNotificationCoordinator.active;
    if (push == null) return;
    push.onAcceptFriendStreak = (streakId) async {
      final social = dependencies.socialRepository;
      if (social == null || !dependencies.authRepository.isAuthenticated) {
        return false;
      }
      try {
        await social.acceptFriendStreak(streakId);
        social.notifySocialChanged();
        return true;
      } catch (e) {
        logIgnoredError('push.accept_friend_streak', e);
        return false;
      }
    };
  }

  @override
  void initState() {
    super.initState();
    PushNotificationCoordinator.weeklyRequested.addListener(_openWeekly);
    PushNotificationCoordinator.routeRequested.addListener(_openPendingRoute);
    dependencies.energy.addListener(_syncEnergyReminder);
    _bindPushActions();
    WidgetsBinding.instance.addObserver(this);
    _bindIcon();
    dependencies.proPurchases.start();
    dependencies.authRepository.changes.addListener(_onAuthChanged);
    final auth = dependencies.authRepository;
    if (auth is ApiAuthRepository) {
      auth.tokenChanges.addListener(_scheduleProactiveTokenRefresh);
    }
    _handleDeepLink(
        WidgetsBinding.instance.platformDispatcher.defaultRouteName);
    _checkInIfSessionChanged();
    _scheduleProactiveTokenRefresh();
    _startSessionHeartbeat();
  }

  @override
  void didUpdateWidget(HazirolApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dependencies == dependencies) return;
    _unbindIcon(oldWidget.dependencies);
    oldWidget.dependencies.proPurchases.dispose();
    _bindIcon();
    dependencies.proPurchases.start();
    oldWidget.dependencies.authRepository.changes
        .removeListener(_onAuthChanged);
    final oldAuth = oldWidget.dependencies.authRepository;
    if (oldAuth is ApiAuthRepository) {
      oldAuth.tokenChanges.removeListener(_scheduleProactiveTokenRefresh);
    }
    dependencies.authRepository.changes.addListener(_onAuthChanged);
    final newAuth = dependencies.authRepository;
    if (newAuth is ApiAuthRepository) {
      newAuth.tokenChanges.addListener(_scheduleProactiveTokenRefresh);
    }
    _checkedInUserId = null;
    _scheduledRefreshForToken = null;
    _checkInIfSessionChanged();
    _scheduleProactiveTokenRefresh();
    _startSessionHeartbeat();
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    final location = routeInformation.uri.toString();
    if (parseProfileDeepLink(location) != null) {
      _handleDeepLink(location);
      return Future.value(true);
    }
    _captureReferral(location);
    return super.didPushRouteInformation(routeInformation);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _midnight?.cancel();
    _tokenRefresh?.cancel();
    _sessionHeartbeat?.cancel();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(dependencies.streakIcon.pause());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(dependencies.proPurchases.retry());
      _scheduledRefreshForToken = null;
      _refreshSessionOnResume();
      _verifySessionOnResume();
      _startSessionHeartbeat();
      _checkIn(refreshProgress: true);
      _syncIcon();
    }
  }

  void _verifySessionOnResume() {
    final auth = dependencies.authRepository;
    if (auth is ApiAuthRepository &&
        auth.syncPostLoginWithServer &&
        auth.isAuthenticated) {
      unawaited(
        auth.verifyActiveSession(registerDevice: true, force: true).catchError(
              (Object e) =>
                  logIgnoredError('hazirol_app.verify_session_resume', e),
            ),
      );
    }
  }

  void _startSessionHeartbeat() {
    _sessionHeartbeat?.cancel();
    final auth = dependencies.authRepository;
    if (auth is! ApiAuthRepository ||
        !auth.syncPostLoginWithServer ||
        !auth.isAuthenticated) {
      return;
    }
    _sessionHeartbeat = Timer.periodic(_sessionHeartbeatInterval, (_) {
      if (!mounted) return;
      final current = dependencies.authRepository;
      if (current is! ApiAuthRepository ||
          !current.syncPostLoginWithServer ||
          !current.isAuthenticated) {
        _sessionHeartbeat?.cancel();
        return;
      }
      unawaited(
        current.verifyActiveSession().catchError(
              (Object e) =>
                  logIgnoredError('hazirol_app.verify_session_heartbeat', e),
            ),
      );
    });
  }

  void _refreshSessionOnResume() {
    final auth = dependencies.authRepository;
    if (auth is ApiAuthRepository && auth.isAuthenticated) {
      unawaited(
        auth.ensureValidAccessToken().then<void>((_) {
          if (mounted) _scheduleProactiveTokenRefresh();
        }).catchError((Object e) =>
            logIgnoredError('hazirol_app.refresh_access_token', e)),
      );
    }
  }

  void _scheduleProactiveTokenRefresh() {
    _tokenRefresh?.cancel();
    final auth = dependencies.authRepository;
    if (auth is! ApiAuthRepository ||
        !auth.isAuthenticated ||
        !auth.hasRefreshToken) {
      _scheduledRefreshForToken = null;
      return;
    }
    final refreshAt = auth.nextProactiveRefreshAt;
    if (refreshAt == null) return;
    final token = auth.accessToken;
    final delay = refreshAt.difference(auth.nowUtc());
    if (delay <= Duration.zero) {
      if (_scheduledRefreshForToken == token) return;
      _scheduledRefreshForToken = token;
      unawaited(
        auth.ensureValidAccessToken().then<void>((ok) {
          if (mounted && ok) _scheduleProactiveTokenRefresh();
        }).catchError((Object e) =>
            logIgnoredError('hazirol_app.refresh_access_token', e)),
      );
      return;
    }
    _scheduledRefreshForToken = token;
    _tokenRefresh = Timer(delay + const Duration(milliseconds: 100), () {
      if (!mounted) return;
      unawaited(
        auth.ensureValidAccessToken().then<void>((ok) {
          if (mounted && ok) _scheduleProactiveTokenRefresh();
        }).catchError((Object e) =>
            logIgnoredError('hazirol_app.refresh_access_token', e)),
      );
    });
  }

  void _onAuthChanged() {
    final auth = dependencies.authRepository;
    final msg = auth.takeSessionMessage();
    final requiresAlert =
        auth is ApiAuthRepository ? auth.takeSessionAlertFlag() : false;
    final subscription =
        auth is ApiAuthRepository ? auth.takeSubscriptionNotice() : null;
    // Schedule the route reset before showing any post-deletion dialog.
    _checkInIfSessionChanged();
    if (msg != null && msg.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final overlay = _navigatorKey.currentState?.overlay;
        if (overlay == null || !overlay.mounted || auth.isAuthenticated) return;
        if (subscription != null) {
          showSubscriptionNotice(overlay.context, msg, subscription.url);
        } else if (requiresAlert && !_sessionAlertOpen) {
          _sessionAlertOpen = true;
          showDialog<void>(
            context: overlay.context,
            builder: (ctx) => AlertDialog(
              title: const Text('Sessiya bağlandı'),
              content: Text(msg),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Başa düşdüm'),
                ),
              ],
            ),
          ).whenComplete(() => _sessionAlertOpen = false);
        } else {
          showIziNotice(overlay.context, msg);
        }
      });
    }
    _scheduleProactiveTokenRefresh();
    if (auth.isAuthenticated) {
      _startSessionHeartbeat();
    } else {
      _sessionHeartbeat?.cancel();
    }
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
    final store = dependencies.profileStore;
    const pendingTime = PushNotificationCoordinator.onboardingTimeKey;
    final time = store.read<String>(pendingTime);
    if (userId != null && time != null) {
      unawaited(store.remove(pendingTime));
      if (dependencies.authRepository.currentUser?.remindersEnabled == true &&
          StudyPreferences.validTime(time) &&
          store.read<Map>(StudyPreferences.key(userId))?['reminderTime'] ==
              null) {
        unawaited(dependencies.studyPreferences
            .setReminderTime(time)
            .catchError(
                (Object e) => logIgnoredError('onboarding.reminder_time', e)));
      }
    }
    if (dependencies.authRepository is MockAuthRepository) {
      dependencies.profileStore.remove(OnboardingController.draftKey);
    }
    _checkIn();
  }

  void _checkIn({bool refreshProgress = false}) {
    _midnight?.cancel();
    if (!dependencies.authRepository.isAuthenticated) return;
    final now = BakuClock.now();
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    _midnight = Timer(
      tomorrow.difference(now),
      () => _checkIn(refreshProgress: true),
    );
    unawaited(_applyPendingReferral());
    unawaited(_openPendingProfileLink());
    dependencies.rewards.checkIn().catchError((Object error) {
      if (kDebugMode) {
        debugPrint('Daily check-in failed: $error');
      }
    });
    dependencies.energy.sync();
    _bindPushActions();
    _syncEnergyReminder();
    unawaited(dependencies.studyPreferences.syncFromRemote());
    if (refreshProgress &&
        dependencies.progressRepository is ApiProgressRepository) {
      unawaited(
        (dependencies.progressRepository as ApiProgressRepository)
            .refreshDailySolved(),
      );
    }
  }

  @override
  void dispose() {
    PushNotificationCoordinator.weeklyRequested.removeListener(_openWeekly);
    PushNotificationCoordinator.routeRequested
        .removeListener(_openPendingRoute);
    dependencies.energy.removeListener(_syncEnergyReminder);
    if (PushNotificationCoordinator.active?.onAcceptFriendStreak != null) {
      PushNotificationCoordinator.active?.onAcceptFriendStreak = null;
    }
    _midnight?.cancel();
    _tokenRefresh?.cancel();
    _sessionHeartbeat?.cancel();
    _unbindIcon(dependencies);
    dependencies.proPurchases.dispose();
    dependencies.authRepository.changes.removeListener(_onAuthChanged);
    final auth = dependencies.authRepository;
    if (auth is ApiAuthRepository) {
      auth.tokenChanges.removeListener(_scheduleProactiveTokenRefresh);
    }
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
          if (isAuthenticated) {
            _openWeekly();
            _openPendingRoute();
          }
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

          return MaterialApp(
            title: 'HazırOl',
            initialRoute: '/',
            onGenerateRoute: (settings) {
              _handleDeepLink(settings.name);
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _navigatorKey.currentState
                    ?.popUntil((route) => route.isFirst),
              );
              return PageRouteBuilder<void>(
                settings: settings,
                opaque: false,
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
                pageBuilder: (_, __, ___) => const SizedBox.shrink(),
              );
            },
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
