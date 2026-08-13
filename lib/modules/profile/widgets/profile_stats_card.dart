import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class ProfileStatsCard extends GetView<ProfileController> {
  const ProfileStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      return PremiumCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: _MetricItem(
                icon: Iconsax.crown_1,
                iconColor: const Color(0xFFF0AD4E),
                iconBg: AppColors.sand,
                value: controller.energyPoints,
                label: 'profile_stat_xp'.tr,
              ),
            ),
            _SoftDivider(),
            Expanded(
              child: _MetricItem(
                icon: Iconsax.flash_1,
                iconColor: const Color(0xFFFF8A3D),
                iconBg: AppColors.peach,
                value: controller.streakDays,
                label: 'profile_stat_streak'.tr,
              ),
            ),
            _SoftDivider(),
            Expanded(
              child: _MetricItem(
                icon: Iconsax.cup,
                iconColor: const Color(0xFF3BADE0),
                iconBg: AppColors.sky,
                value: controller.unlockedAchievementCount,
                label: 'profile_stat_achievements'.tr,
              ),
            ),
            _SoftDivider(),
            Expanded(
              child: _MetricItem(
                icon: Iconsax.chart_2,
                iconColor: const Color(0xFF5BB8E8),
                iconBg: AppColors.sage,
                value: controller.stats.averageScore,
                label: 'profile_stat_avg'.tr,
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _SoftDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 1,
      height: 36,
      color: AppColors.border(isDark).withValues(alpha: 0.7),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final int value;
  final String label;

  const _MetricItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Color.lerp(
              isDark ? AppColors.darkSurface : AppColors.lightSurface,
              iconBg,
              isDark ? 0.45 : 0.42,
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: iconColor.withValues(alpha: isDark ? 0.35 : 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: iconColor.withValues(alpha: isDark ? 0.35 : 0.22),
                blurRadius: 14,
                offset: const Offset(0, 4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: Icon(icon, size: 24, color: iconColor),
        ),
        const SizedBox(height: AppSpacing.sm),
        CountUpText(
          value: value,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary(isDark),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
