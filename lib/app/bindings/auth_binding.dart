import 'package:get/get.dart';
import 'package:hazirol_mobile/modules/auth/forgot_password/forgot_password_controller.dart';
import 'package:hazirol_mobile/modules/auth/login/login_controller.dart';
import 'package:hazirol_mobile/modules/auth/register/register_controller.dart';
import 'package:hazirol_mobile/modules/auth/verify_otp/verify_otp_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(() => LoginController());
    Get.lazyPut<RegisterController>(() => RegisterController());
    Get.lazyPut<ForgotPasswordController>(() => ForgotPasswordController());
    Get.lazyPut<VerifyOtpController>(() => VerifyOtpController());
  }
}
