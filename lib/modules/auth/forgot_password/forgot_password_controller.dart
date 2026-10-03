import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Email-only reset: the backend (Keycloak) emails a reset link.
enum ForgotPasswordStep { email, sent }

class ForgotPasswordController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final emailFormKey = GlobalKey<FormState>();

  final emailController = TextEditingController();

  final step = ForgotPasswordStep.email.obs;
  final isLoading = false.obs;
  final isResending = false.obs;

  String get email => emailController.text.trim();

  Future<void> sendResetLink() async {
    if (!emailFormKey.currentState!.validate()) return;

    isLoading.value = true;
    try {
      await _auth.forgotPassword(email: email);
      step.value = ForgotPasswordStep.sent;
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendLink() async {
    if (email.isEmpty || isResending.value) return;

    isResending.value = true;
    try {
      await _auth.forgotPassword(email: email);
      SnackbarHelper.showSuccess('forgot_link_resent'.tr);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isResending.value = false;
    }
  }

  void backToLogin() {
    AuthNavigation.toLogin(clearStack: true);
  }

  void goBack() {
    if (step.value == ForgotPasswordStep.sent) {
      step.value = ForgotPasswordStep.email;
      return;
    }
    Get.back();
  }

  @override
  void onClose() {
    emailController.dispose();
    super.onClose();
  }
}
