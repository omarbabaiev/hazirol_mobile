import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/mock_exam/mock_exam_controller.dart';

class MockExamView extends GetView<MockExamController> {
  const MockExamView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text('mock_exam_title'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Text(
            'mock_exam_subtitle'.tr,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary(isDark),
                ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _MockCard(
            icon: AppIcons.clipboard,
            title: 'mock_full_title'.tr,
            subtitle: 'mock_full_desc'.tr,
            onTap: controller.startFull,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _MockCard(
            icon: AppIcons.flash,
            title: 'mock_quick_title'.tr,
            subtitle: 'mock_quick_desc'.tr,
            onTap: controller.startQuick,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.md),
          _MockCard(
            icon: AppIcons.target,
            title: 'mock_weak_title'.tr,
            subtitle: 'mock_weak_desc'.tr,
            onTap: controller.startWeak,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _MockCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;

  const _MockCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: PremiumCard(
        glow: true,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              AppIcons.forward,
              size: 16,
              color: AppColors.textSecondary(isDark),
            ),
          ],
        ),
      ),
    );
  }
}
