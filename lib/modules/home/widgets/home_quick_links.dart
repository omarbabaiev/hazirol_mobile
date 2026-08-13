import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeQuickLinks extends StatelessWidget {
  const HomeQuickLinks({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _LinkTile(
                icon: AppIcons.chart,
                label: 'stats_title'.tr,
                onTap: () => Get.toNamed(AppRoutes.stats),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _LinkTile(
                icon: AppIcons.danger,
                label: 'home_action_mistakes'.tr,
                onTap: () => Get.toNamed(AppRoutes.mistakes),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _LinkTile(
          icon: AppIcons.clipboard,
          label: 'home_action_mock_exams'.tr,
          onTap: () => Get.toNamed(AppRoutes.mockExam),
          wide: true,
        ),
      ],
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool wide;

  const _LinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScalePress(
      onTap: onTap,
      child: PremiumCard(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? AppSpacing.md : 12,
          vertical: wide ? 14 : 16,
        ),
        child: wide
            ? Row(
                children: [
                  _IconBox(icon: icon, isDark: isDark),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  Icon(
                    AppIcons.forward,
                    size: 14,
                    color: AppColors.textSecondary(isDark),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconBox(icon: icon, isDark: isDark),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final bool isDark;

  const _IconBox({
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: AppColors.primary),
    );
  }
}
