import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/modules/auth/forgot_password/forgot_password_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class ForgotPasswordView extends GetView<ForgotPasswordController> {
  const ForgotPasswordView({super.key});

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
          title: controller.step.value == ForgotPasswordStep.email
              ? 'forgot_password_title'.tr
              : 'forgot_link_sent_title'.tr,
          subtitle: controller.step.value == ForgotPasswordStep.email
              ? 'forgot_link_desc'.tr
              : 'forgot_link_sent_desc'.tr,
          subtitleWidget: controller.step.value == ForgotPasswordStep.sent
              ? AuthEmailLine(
                  email: controller.email,
                  rest: 'forgot_link_sent_desc'.tr,
                )
              : null,
          footer: controller.step.value == ForgotPasswordStep.sent
              ? TextButton(
                  onPressed: controller.isResending.value
                      ? null
                      : controller.resendLink,
                  child: Text(
                    'forgot_link_resend'.tr,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
          child: controller.step.value == ForgotPasswordStep.email
              ? const _EmailStep()
              : const _SentStep(),
        ),
      ),
    );
  }
}

class _EmailStep extends GetView<ForgotPasswordController> {
  const _EmailStep();

  @override
  Widget build(BuildContext context) {
    return Form(
      key: controller.emailFormKey,
      child: Column(
        children: [
          AppTextField(
            controller: controller.emailController,
            label: 'email'.tr,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => controller.sendResetLink(),
            validator: Validators.email,
            asPlaceholder: true,
            style: AuthScreen.fieldStyle(context),
            prefixIcon: const Icon(AppIcons.mail, size: 20),
          ),
          const SizedBox(height: AppSpacing.lg),
          Obx(
            () => AppButton(
              label: 'forgot_link_send'.tr,
              isLoading: controller.isLoading.value,
              onPressed: controller.sendResetLink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SentStep extends GetView<ForgotPasswordController> {
  const _SentStep();

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'forgot_back_to_login'.tr,
      onPressed: controller.backToLogin,
    );
  }
}
