import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/validators.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_text_field.dart';
import 'package:hazirol_mobile/core/widgets/apple_sign_in_button.dart';
import 'package:hazirol_mobile/core/widgets/google_sign_in_button.dart';
import 'package:hazirol_mobile/core/widgets/loading_overlay.dart';
import 'package:hazirol_mobile/modules/auth/login/login_controller.dart';
import 'package:hazirol_mobile/modules/auth/widgets/auth_screen.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(
      () => LoadingOverlay(
        isLoading: controller.isLoading.value,
        child: AuthScreen(
          showLogo: true,
          revealBody: ModalRoute.of(context)?.settings.arguments ==
              AppRoutes.splashLoginHandoff,
          title: 'welcome_back'.tr,
          subtitle: 'login_subtitle'.tr,
          footer: AuthFooterLink(
            prompt: 'no_account'.tr,
            action: 'register'.tr,
            onTap: controller.goToRegister,
          ),
          child: Form(
            key: controller.formKey,
            child: AutofillGroup(
              child: Column(
                children: [
                  AppTextField(
                    controller: controller.loginController,
                    label: 'login_or_username'.tr,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.username,
                      AutofillHints.email,
                    ],
                    validator: Validators.login,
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
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => controller.login(),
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: controller.goToForgotPassword,
                      child: Text(
                        'forgot_password'.tr,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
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
                          onPressed: controller.isLoading.value
                              ? null
                              : controller.loginWithApple,
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      GoogleSignInButton(
                        onPressed: controller.isLoading.value
                            ? null
                            : controller.loginWithGoogle,
                      ),
                    ],
                  ),
                ],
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
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        Expanded(child: Divider(color: line, height: 1)),
      ],
    );
  }
}
