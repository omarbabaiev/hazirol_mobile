import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

class VerifyOtpController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();
  final formKey = GlobalKey<FormState>();
  final otpController = TextEditingController();

  final isLoading = false.obs;
  final isResending = false.obs;
  late final String email;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['email'] is String) {
      email = (args['email'] as String).trim();
    } else {
      email = '';
    }
  }

  Future<void> verify() async {
    if (!formKey.currentState!.validate()) return;
    if (email.isEmpty) {
      SnackbarHelper.showError('error_generic'.tr);
      return;
    }

    isLoading.value = true;
    try {
      final status = await _auth.verifyOtp(
        email: email,
        otp: otpController.text.trim(),
      );

      switch (status) {
        case OtpStatus.verified:
          SnackbarHelper.showSuccess('otp_verified'.tr);
          Get.offAllNamed(AppRoutes.login);
        case OtpStatus.invalid:
          SnackbarHelper.showError('otp_invalid'.tr);
        case OtpStatus.rejected:
          SnackbarHelper.showError('otp_rejected'.tr);
        case OtpStatus.unknown:
          SnackbarHelper.showError('error_generic'.tr);
      }
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resend() async {
    if (email.isEmpty) return;

    isResending.value = true;
    try {
      await _auth.resendOtp(email: email);
      SnackbarHelper.showSuccess('otp_resent'.tr);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isResending.value = false;
    }
  }

  void goBack() => Get.back();

  @override
  void onClose() {
    otpController.dispose();
    super.onClose();
  }
}
