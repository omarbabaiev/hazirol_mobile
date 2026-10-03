import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/me_sync_service.dart';

class LoginController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final formKey = GlobalKey<FormState>();
  final loginController = TextEditingController();
  final passwordController = TextEditingController();

  final isLoading = false.obs;
  final isPasswordVisible = false.obs;

  void togglePasswordVisibility() =>
      isPasswordVisible.value = !isPasswordVisible.value;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['email'] is String) {
      loginController.text = args['email'] as String;
    }
  }

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      var login = loginController.text.trim();
      if (!login.contains('@')) {
        login = login.toLowerCase();
      }
      await _auth.login(
        login: login,
        password: passwordController.text,
      );

      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loginWithGoogle() async {
    isLoading.value = true;
    try {
      await _auth.loginWithGoogle();
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loginWithApple() async {
    isLoading.value = true;
    try {
      await _auth.loginWithApple();
      try {
        await Get.find<MeSyncService>().syncAll();
      } catch (_) {}
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> continueAsGuest() async {
    isLoading.value = true;
    try {
      await _auth.continueAsGuest();
      await Get.find<MeSyncService>().clearAll();
      Get.offAllNamed(AppRoutes.home);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  void goToRegister() => Get.toNamed(AppRoutes.register);

  void goToForgotPassword() => Get.toNamed(AppRoutes.forgotPassword);

  @override
  void onClose() {
    loginController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
