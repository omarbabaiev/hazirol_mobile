import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_otp_input.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/modules/auth/verify_otp/verify_otp_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class VerifyOtpView extends GetView<VerifyOtpController> {
  const VerifyOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value || controller.isResending.value,
        child: AuthScreen(
          leading: Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: controller.goBack),
          ),
          title: 'otp_title'.tr,
          subtitle: 'otp_subtitle'.tr,
          subtitleWidget: AuthEmailLine(
            email: controller.email,
            rest: 'otp_subtitle'.tr,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(
                () => AppOtpInput(
                  controller: controller.otp,
                  hasError: controller.otp.hasError.value,
                  onSubmit: controller.verify,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed:
                    controller.isResending.value ? null : controller.resend,
                child: Text(
                  'otp_resend'.tr,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
