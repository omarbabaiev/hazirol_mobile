import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/auth/register/register_controller.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value,
        child: Scaffold(
          appBar: AppBar(
            leading: AppBackButton(
              onPressed: controller.goToLogin,
            ),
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
                      'create_account'.tr,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'register_subtitle'.tr,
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
                            controller: controller.nameController,
                            label: 'first_name'.tr,
                            validator: Validators.required,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: controller.surnameController,
                            label: 'surname'.tr,
                            validator: Validators.required,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: controller.usernameController,
                            label: 'username'.tr,
                            validator: Validators.username,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: controller.emailController,
                            label: 'email'.tr,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Obx(
                            () => AppTextField(
                              controller: controller.passwordController,
                              label: 'password'.tr,
                              obscureText: !controller.isPasswordVisible.value,
                              validator: Validators.password,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  controller.isPasswordVisible.value
                                      ? AppIcons.eyeOff
                                      : AppIcons.eye,
                                ),
                                onPressed: controller.togglePasswordVisibility,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Obx(
                            () => AppTextField(
                              controller: controller.confirmPasswordController,
                              label: 'confirm_password'.tr,
                              obscureText:
                                  !controller.isConfirmPasswordVisible.value,
                              validator: (value) => Validators.confirmPassword(
                                value,
                                controller.passwordController.text,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  controller.isConfirmPasswordVisible.value
                                      ? AppIcons.eyeOff
                                      : AppIcons.eye,
                                ),
                                onPressed:
                                    controller.toggleConfirmPasswordVisibility,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'register'.tr,
                            isLoading: controller.isLoading.value,
                            onPressed: controller.register,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'have_account'.tr,
                          style: TextStyle(color: AppColors.lightTextSecondary),
                        ),
                        TextButton(
                          onPressed: controller.goToLogin,
                          child: Text('login'.tr),
                        ),
                      ],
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
