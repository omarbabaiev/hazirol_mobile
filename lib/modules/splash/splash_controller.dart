import 'dart:math';

import 'package:get/get.dart';
import 'package:hazirol_mobile/app/bindings/auth_binding.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/modules/auth/login/login_view.dart';
import 'package:hazirol_mobile/modules/tracks/track_select_view.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class SplashController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();
  final AuthService _auth = Get.find<AuthService>();

  static const quoteCount = 30;

  late final int quoteIndex;

  String get quoteKey => 'splash_quote_$quoteIndex';
  String get authorKey => 'splash_quote_${quoteIndex}_author';

  /// Set by the splash view. Runs the logo flight, then calls [openLogin].
  void Function()? onFlyToLogin;

  /// Set by the splash view. Runs the logo flight, then calls [openTrackSelect].
  void Function()? onFlyToTrackSelect;

  var _loginOpened = false;
  var _trackOpened = false;
  var _skipped = false;

  @override
  void onInit() {
    super.onInit();
    quoteIndex = Random().nextInt(quoteCount) + 1;
    _navigate();
  }

  void skip() {
    if (_skipped || _loginOpened || _trackOpened) return;
    _skipped = true;
    _doNavigation();
  }

  Future<void> _navigate() async {
    // Start background sync immediately while the splash animation & quote play.
    final syncFuture = _auth.isLoggedIn
        ? Get.find<MeSyncService>().syncAll().catchError((_) {})
        : null;

    // Matches the progress animation (~1400ms) while data syncs in parallel.
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      if (syncFuture != null) syncFuture,
    ]);

    if (_skipped) return;
    _doNavigation();
  }

  void _doNavigation() {
    final onboardingDone =
        _storage.read<bool>(StorageKeys.onboardingCompleted) ?? false;

    if (!onboardingDone) {
      Get.offAllNamed(AppRoutes.onboarding);
      return;
    }

    if (!_auth.isLoggedIn) {
      final fly = onFlyToLogin;
      if (fly != null) {
        fly();
        return;
      }
      openLogin();
      return;
    }

    if (_auth.hasAccount) {
      final fly = onFlyToTrackSelect;
      if (fly != null) {
        fly();
        return;
      }
    }

    TrackService.openNext();
  }

  void openLogin() {
    if (_loginOpened || Get.currentRoute == AppRoutes.login) return;
    _loginOpened = true;
    Get.offAll(
      () => const LoginView(),
      routeName: AppRoutes.login,
      binding: AuthBinding(),
      arguments: AppRoutes.splashLoginHandoff,
      transition: Transition.noTransition,
      duration: Duration.zero,
      opaque: true,
      popGesture: false,
    );
  }

  void openTrackSelect() {
    if (_trackOpened || Get.currentRoute == AppRoutes.trackSelect) return;
    _trackOpened = true;
    Get.offAll(
      () => const TrackSelectView(),
      routeName: AppRoutes.trackSelect,
      binding: BindingsBuilder(() {
        Get.lazyPut<TrackSelectController>(() => TrackSelectController());
      }),
      arguments: AppRoutes.splashTrackHandoff,
      transition: Transition.noTransition,
      duration: Duration.zero,
      opaque: true,
      popGesture: false,
    );
  }
}
