import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_otp_input.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/modules/auth/verify_otp/verify_otp_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class VerifyOtpView extends GetView<VerifyOtpController> {
  const VerifyOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'otp_verify'.tr,
                isLoading: controller.isLoading.value,
                onPressed: controller.verify,
              ),
              const SizedBox(height: AppSpacing.md),
              Obx(() {
                final seconds = controller.resendSeconds.value;
                final canResend =
                    seconds == 0 && !controller.isResending.value;
                final label = seconds > 0
                    ? '${'otp_resend'.tr} (${controller.resendTimerText})'
                    : 'otp_resend'.tr;

                return TextButton(
                  onPressed: canResend ? controller.resend : null,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: canResend
                          ? AppColors.primary
                          : AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }),
              Center(
                child: TextButton(
                  onPressed: controller.goBack,
                  child: Text(
                    'otp_change_email'.tr,
                    style: TextStyle(
                      color: AppColors.textSecondary(isDark),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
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
