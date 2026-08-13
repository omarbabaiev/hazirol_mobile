import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

class RegisterController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final surnameController = TextEditingController();
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final isLoading = false.obs;
  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;

  void togglePasswordVisibility() =>
      isPasswordVisible.value = !isPasswordVisible.value;

  void toggleConfirmPasswordVisibility() =>
      isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      final email = emailController.text.trim();
      await _auth.register(
        name: nameController.text.trim(),
        surname: surnameController.text.trim(),
        username: usernameController.text.trim(),
        email: email,
        password: passwordController.text,
        rePassword: confirmPasswordController.text,
      );
      SnackbarHelper.showSuccess('otp_sent'.tr);
      Get.offNamed(
        AppRoutes.verifyOtp,
        arguments: {'email': email},
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  void goToLogin() => Get.back();

  @override
  void onClose() {
    nameController.dispose();
    surnameController.dispose();
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
