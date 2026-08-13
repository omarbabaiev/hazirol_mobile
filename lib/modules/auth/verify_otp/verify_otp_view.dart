import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/auth/verify_otp/verify_otp_controller.dart';

class VerifyOtpView extends GetView<VerifyOtpController> {
  const VerifyOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value || controller.isResending.value,
        child: Scaffold(
          appBar: AppBar(
            leading: AppBackButton(onPressed: controller.goBack),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.lg,
              ),
              child: Form(
                key: controller.formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'otp_title'.tr,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'otp_subtitle'.trParams({'email': controller.email}),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.lightTextSecondary,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SoftCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        children: [
                          AppTextField(
                            controller: controller.otpController,
                            label: 'otp_code'.tr,
                            keyboardType: TextInputType.number,
                            validator: Validators.otp,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(8),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'otp_verify'.tr,
                            isLoading: controller.isLoading.value,
                            onPressed: controller.verify,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextButton(
                            onPressed: controller.isResending.value
                                ? null
                                : controller.resend,
                            child: Text('otp_resend'.tr),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
