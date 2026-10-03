import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';

/// Streak, league, and rating — three separate cards.
class ProfileStatsCard extends GetView<ProfileController> {
  const ProfileStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      final place = controller.leaderboardPosition.value;
      return Row(
        children: [
          Expanded(
            child: _IndicatorCard(
              icon: AppIcons.streak,
              iconColor: const Color(0xFFFF8A3D),
              value: '${controller.streakDays}',
              label: 'profile_indicator_streak'.tr,
              onTap: controller.onStreakCardTap,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _IndicatorCard(
              icon: AppIcons.medal,
              iconColor: const Color(0xFF3BADE0),
              value: controller.rankLabel,
              label: 'profile_indicator_league'.tr,
              onTap: controller.openRankMap,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _IndicatorCard(
              icon: AppIcons.starFilled,
              iconColor: const Color(0xFFF0AD4E),
              value: place == null ? '—' : '#$place',
              label: 'profile_indicator_rating'.tr,
              onTap: controller.goToLeaderboard,
            ),
          ),
        ],
      );
    });
  }
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          Icon(icon, size: 26, color: iconColor),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary(isDark),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
