import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/modules/auth/register/register_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value,
        child: AuthScreen(
          leading: Align(
            alignment: Alignment.centerLeft,
            child: AppBackButton(onPressed: controller.goToLogin),
          ),
          title: 'create_account'.tr,
          subtitle: 'register_subtitle'.tr,
          footer: AuthFooterLink(
            prompt: 'have_account'.tr,
            action: 'login'.tr,
            onTap: controller.goToLogin,
          ),
          child: Form(
            key: controller.formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: controller.nameController,
                  label: 'first_name'.tr,
                  textInputAction: TextInputAction.next,
                  validator: Validators.required,
                  asPlaceholder: true,
                  style: AuthScreen.fieldStyle(context),
                  prefixIcon: const Icon(AppIcons.user, size: 20),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: controller.surnameController,
                  label: 'surname'.tr,
                  textInputAction: TextInputAction.next,
                  validator: Validators.required,
                  asPlaceholder: true,
                  style: AuthScreen.fieldStyle(context),
                  prefixIcon: const Icon(AppIcons.user, size: 20),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: controller.usernameController,
                  label: 'username'.tr,
                  textInputAction: TextInputAction.next,
                  validator: Validators.username,
                  asPlaceholder: true,
                  style: AuthScreen.fieldStyle(context),
                  prefixIcon: const Icon(AppIcons.user, size: 20),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: controller.emailController,
                  label: 'email'.tr,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                  asPlaceholder: true,
                  style: AuthScreen.fieldStyle(context),
                  prefixIcon: const Icon(AppIcons.mail, size: 20),
                ),
                const SizedBox(height: 14),
                Obx(
                  () => AppTextField(
                    controller: controller.passwordController,
                    label: 'password'.tr,
                    obscureText: !controller.isPasswordVisible.value,
                    textInputAction: TextInputAction.next,
                    validator: Validators.password,
                    asPlaceholder: true,
                    style: AuthScreen.fieldStyle(context),
                    prefixIcon: const Icon(AppIcons.lock, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        controller.isPasswordVisible.value
                            ? AppIcons.eyeOff
                            : AppIcons.eye,
                        size: 20,
                      ),
                      onPressed: controller.togglePasswordVisibility,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Obx(
                  () => AppTextField(
                    controller: controller.confirmPasswordController,
                    label: 'confirm_password'.tr,
                    obscureText: !controller.isConfirmPasswordVisible.value,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => controller.register(),
                    validator: (value) => Validators.confirmPassword(
                      value,
                      controller.passwordController.text,
                    ),
                    asPlaceholder: true,
                    style: AuthScreen.fieldStyle(context),
                    prefixIcon: const Icon(AppIcons.lock, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        controller.isConfirmPasswordVisible.value
                            ? AppIcons.eyeOff
                            : AppIcons.eye,
                        size: 20,
                      ),
                      onPressed: controller.toggleConfirmPasswordVisibility,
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
        ),
      ),
    );
  }
}
