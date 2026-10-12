import 'dart:math';

import 'package:get/get.dart';
import 'package:hazirol_mobile/app/bindings/auth_binding.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/modules/auth/login/login_view.dart';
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

  var _loginOpened = false;

  @override
  void onInit() {
    super.onInit();
    quoteIndex = Random().nextInt(quoteCount) + 1;
    _navigate();
  }

  Future<void> _navigate() async {
    // Cümlənin rahat oxunması üçün bir az daha uzun saxla.
    await Future<void>.delayed(const Duration(milliseconds: 3200));

    final onboardingDone =
        _storage.read<bool>(StorageKeys.onboardingCompleted) ?? false;

    if (!onboardingDone) {
      Get.offAllNamed(AppRoutes.onboarding);
      return;
    }

    if (_auth.isLoggedIn) {
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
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
}
