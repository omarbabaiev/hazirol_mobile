import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_logo.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/apple_sign_in_button.dart';
import 'package:hazirol_mobile/core/widgets/google_sign_in_button.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/auth/login/login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);

    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value,
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.homeBackgroundGradientDark
                  : AppColors.homeBackgroundGradient,
            ),
            child: SafeArea(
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
                      const SizedBox(height: AppSpacing.xl),
                      const Center(child: AppLogo(size: 56)),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'welcome_back'.tr,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'login_subtitle'.tr,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: muted,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: [
                            AppTextField(
                              controller: controller.loginController,
                              label: 'login_or_username'.tr,
                              keyboardType: TextInputType.text,
                              validator: Validators.login,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Obx(
                              () => AppTextField(
                                controller: controller.passwordController,
                                label: 'password'.tr,
                                obscureText:
                                    !controller.isPasswordVisible.value,
                                validator: Validators.password,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    controller.isPasswordVisible.value
                                        ? AppIcons.eyeOff
                                        : AppIcons.eye,
                                  ),
                                  onPressed:
                                      controller.togglePasswordVisibility,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: controller.goToForgotPassword,
                                child: Text('forgot_password'.tr),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppButton(
                              label: 'login'.tr,
                              isLoading: controller.isLoading.value,
                              onPressed: controller.login,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            _OrDivider(isDark: isDark),
                            const SizedBox(height: AppSpacing.lg),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (supportsAppleSignIn) ...[
                                  AppleSignInButton(
                                    isLoading: controller.isLoading.value,
                                    onPressed: controller.loginWithApple,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                ],
                                GoogleSignInButton(
                                  isLoading: controller.isLoading.value,
                                  onPressed: controller.loginWithGoogle,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'no_account'.tr,
                            style: TextStyle(color: muted),
                          ),
                          TextButton(
                            onPressed: controller.goToRegister,
                            child: Text('register'.tr),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: TextButton(
                          onPressed: controller.isLoading.value
                              ? null
                              : controller.continueAsGuest,
                          child: Text('continue_as_guest'.tr),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final line = AppColors.border(isDark);
    final muted = AppColors.textSecondary(isDark);

    return Row(
      children: [
        Expanded(child: Divider(color: line, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'login_or'.tr,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Expanded(child: Divider(color: line, height: 1)),
      ],
    );
  }
}
