import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/modules/auth/login/login_controller.dart';

abstract class AuthNavigation {
  /// Opens login without stacking a second login route: a duplicate route
  /// shares [LoginController], and removing either one disposes the text
  /// controllers still used by the other.
  static void toLogin({bool clearStack = false, String? email}) {
    if (Get.isRegistered<LoginController>()) {
      if (email != null && email.isNotEmpty) {
        Get.find<LoginController>().loginController.text = email;
      }
      Get.until((route) => route.settings.name == AppRoutes.login);
      return;
    }
    final arguments = email == null ? null : {'email': email};
    if (clearStack) {
      Get.offAllNamed(AppRoutes.login, arguments: arguments);
    } else {
      Get.toNamed(AppRoutes.login, arguments: arguments);
    }
  }
}
