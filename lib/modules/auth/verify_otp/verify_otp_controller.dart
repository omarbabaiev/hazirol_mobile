import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/auth_navigation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/otp_digits_controller.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

class VerifyOtpController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();

  late final OtpDigitsController otp = OtpDigitsController(
    onCompleted: verify,
  );

  final isLoading = false.obs;
  final isResending = false.obs;
  final resendSeconds = 0.obs;
  Timer? _resendTimer;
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
    startResendTimer(60);
  }

  void startResendTimer(int seconds) {
    _resendTimer?.cancel();
    resendSeconds.value = seconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSeconds.value <= 1) {
        timer.cancel();
        resendSeconds.value = 0;
      } else {
        resendSeconds.value--;
      }
    });
  }

  String get resendTimerText {
    final s = resendSeconds.value;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }

  @override
  void onReady() {
    super.onReady();
    otp.requestInitialFocus();
  }

  Future<void> verify() async {
    if (isLoading.value) return;

    final code = otp.code.value;
    if (Validators.otp(code) != null) {
      SnackbarHelper.showError('otp_min_length'.tr);
      return;
    }
    if (email.isEmpty) {
      SnackbarHelper.showError('error_generic'.tr);
      return;
    }

    isLoading.value = true;
    otp.setEnabled(false);
    try {
      final status = await _auth.checkOtp(email: email, otp: code);

      switch (status) {
        case OtpStatus.verified:
          SnackbarHelper.showSuccess('otp_verified'.tr);
          AuthNavigation.toLogin(clearStack: true, email: email);
        case OtpStatus.invalid:
          otp.markError();
          SnackbarHelper.showError('otp_invalid'.tr);
          otp.clear(keepError: true);
        case OtpStatus.rejected:
          otp.markError();
          SnackbarHelper.showError('otp_rejected'.tr);
          otp.clear(keepError: true);
        case OtpStatus.unknown:
          otp.markError();
          SnackbarHelper.showError('error_generic'.tr);
      }
    } on ApiException catch (e) {
      otp.markError();
      SnackbarHelper.showError(e.message);
    } catch (_) {
      otp.markError();
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isLoading.value = false;
      otp.setEnabled(true);
    }
  }

  Future<void> resend() async {
    if (email.isEmpty || isResending.value || resendSeconds.value > 0) return;

    isResending.value = true;
    try {
      await _auth.resendOtp(email: email);
      otp.clear();
      startResendTimer(60);
      SnackbarHelper.showSuccess('otp_resent'.tr);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isResending.value = false;
    }
  }

  void goBack() {
    if (Navigator.of(Get.context!).canPop()) {
      Get.back();
      return;
    }
    AuthNavigation.toLogin(clearStack: true);
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    otp.dispose();
    super.onClose();
  }
}
