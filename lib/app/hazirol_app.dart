import 'dart:async';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/navigation/app_shell.dart';
import 'package:hazirol_mobile/features/feed/feed_screen.dart';
import 'package:hazirol_mobile/features/leaderboard/leaderboard_screen.dart';
import 'package:hazirol_mobile/features/onboarding/welcome_screen.dart';
import 'package:hazirol_mobile/features/profile/profile_screen.dart';
import 'package:hazirol_mobile/features/profile/more_screens.dart';
import 'package:hazirol_mobile/features/rewards/rewards_screen.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/features/subjects/subjects_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class HazirolApp extends StatefulWidget {
  const HazirolApp({
    super.key,
    required this.dependencies,
    this.useGoogleFonts = true,
  });

  final AppDependencies dependencies;
  final bool useGoogleFonts;

  @override
  State<HazirolApp> createState() => _HazirolAppState();
}

class _HazirolAppState extends State<HazirolApp> with WidgetsBindingObserver {
  AppDependencies get dependencies => widget.dependencies;
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  Timer? _midnight;
  bool _applyingReferral = false;
  static const _pendingReferral = 'pending_referral_link';

  void _captureReferral(String? route) {
    if (route == null) return;
    final uri = Uri.tryParse(route);
    if (uri == null || (uri.hasAuthority && uri.host != 'hazirol.az')) return;
    final parts = uri.pathSegments;
    if (parts.length != 2 || parts.first != 'i' ||
        !RegExp(r'^[A-Za-z0-9]{1,32}$').hasMatch(parts.last)) return;
    dependencies.profileStore.write(_pendingReferral, parts.last).then((_) {
      _applyPendingReferral();
    });
  }

  Future<void> _applyPendingReferral() async {
    final auth = dependencies.authRepository;
    if (_applyingReferral || auth is! ApiAuthRepository || !auth.isAuthenticated) return;
    final code = dependencies.profileStore.read<String>(_pendingReferral);
    if (code == null) return;
    _applyingReferral = true;
    final userId = auth.currentUser?.id;
    String? message;
    try {
      await auth.waitUntilBootstrapped();
      if (auth.currentUser?.id != userId) return;
      final result = await auth.client.post('/billing/referral/apply', auth: true, body: {'code': code});
      if (auth.currentUser?.id != userId) return;
      await dependencies.profileStore.remove(_pendingReferral);
      message = result?['status'] == 'REJECTED'
          ? 'Eyni cihazdakı hesablar dəvət mükafatı ala bilmir.'
          : 'Dəvət qəbul edildi. Cüzdanınıza ${result?['rewardDiamonds'] ?? 50} almaz əlavə olundu.';
    } on ApiException catch (e) {
      if (e.status == 400) await dependencies.profileStore.remove(_pendingReferral);
      message = e.message;
    } catch (_) {
      message = 'Dəvət tətbiq olunmadı. İnternet bağlantısını yoxlayın.';
    } finally {
      _applyingReferral = false;
    }
    if (!mounted || auth.currentUser?.id != userId || message == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(message!)));
    });
  }
  String? _checkedInUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    dependencies.authRepository.changes.addListener(_onAuthChanged);
    _captureReferral(WidgetsBinding.instance.platformDispatcher.defaultRouteName);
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
        _messengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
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
    _checkIn();
  }

  void _checkIn() {
    _midnight?.cancel();
    if (!dependencies.authRepository.isAuthenticated) return;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), _checkIn);
    unawaited(_applyPendingReferral());
    dependencies.rewards.checkIn().catchError((Object error) {
      if (kDebugMode) {
        debugPrint('Daily check-in failed: $error');
      }
    });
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
          dependencies.themeController,
          dependencies.authRepository.changes,
          dependencies.rewards,
        ]),
        builder: (context, _) {
          final isAuthenticated = dependencies.authRepository.isAuthenticated;
          final rewardState = dependencies.rewards.state;

          return MaterialApp(
            title: 'Hazır Ol',
            initialRoute: '/',
            onGenerateRoute: (settings) {
              _captureReferral(settings.name);
              WidgetsBinding.instance.addPostFrameCallback((_) => _navigatorKey.currentState?.popUntil((route) => route.isFirst));
              return MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink());
            },
            navigatorKey: _navigatorKey,
            scaffoldMessengerKey: _messengerKey,
            debugShowCheckedModeBanner: false,
            themeMode: dependencies.themeController.mode,
            theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
            darkTheme: AppTheme.dark(useGoogleFonts: widget.useGoogleFonts),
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
                        showBadge:
                            !rewardState.dailyClaimed || rewardState.canRepair,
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
                          svgAsset: AppIconAssets.xpGem,
                          builder: (_) => const ShopScreen()),
                      AppDestination(
                        id: 'profile',
                        label: 'Profil',
                        icon: PhosphorIconsDuotone.userCircle,
                        activeIcon: PhosphorIconsFill.userCircle,
                        svgAsset: AppIconAssets.navProfile,
                        activeSvgAsset: AppIconAssets.navProfileActive,
                        builder: (_) => const ProfileScreen(),
                      ),
                      AppDestination(
                          id: 'notifications',
                          label: 'Bildirişlər',
                          icon: Icons.notifications_rounded,
                          activeIcon: Icons.notifications_rounded,
                          builder: (_) =>
                              const PreferencesScreen(notifications: true)),
                      AppDestination(
                          id: 'settings',
                          label: 'Ayarlar',
                          icon: Icons.settings_rounded,
                          activeIcon: Icons.settings_rounded,
                          builder: (_) => const PreferencesScreen()),
                    ],
                  )
                : const WelcomeScreen(),
          );
        },
      ),
    );
  }
}
