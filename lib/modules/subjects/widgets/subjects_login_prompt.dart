import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';

/// Guest state: catalog endpoints require a signed-in account.
class SubjectsLoginPrompt extends StatelessWidget {
  const SubjectsLoginPrompt({super.key, required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.xl,
      ),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Icon(AppIcons.lock, size: 40, color: AppColors.textSecondary(isDark)),
        const SizedBox(height: AppSpacing.md),
        Text(
          'catalog_login_required'.tr,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(label: 'login'.tr, onPressed: onLogin),
      ],
    );
  }
}
