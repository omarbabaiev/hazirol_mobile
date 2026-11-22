import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';

/// Reyting, XP, and Streak — three equal cards, or Instagram-style next to avatar.
class ProfileStatsCard extends GetView<ProfileController> {
  const ProfileStatsCard({super.key, this.instagramStyle = false});

  final bool instagramStyle;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      final place = controller.leaderboardPosition.value;
      final streak = '${controller.streakDays}';
      final rating = place == null ? '—' : '#$place';
      final xp = '${controller.energyPoints}';

      if (instagramStyle) {
        return Row(
          children: [
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.cup,
                iconColor: const Color(0xFFF0C14B),
                value: rating,
                label: 'profile_card_rating'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.goToLeaderboard();
                },
              ),
            ),
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.flash,
                iconColor: const Color(0xFFF0C14B),
                value: xp,
                label: 'profile_stat_xp'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.openXpHistory();
                },
              ),
            ),
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.streak,
                iconColor: AppColors.secondary,
                value: streak,
                label: 'profile_indicator_streak'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.onStreakCardTap();
                },
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: AppIcons.cup,
              iconColor: const Color(0xFFF0C14B),
              value: rating,
              label: 'profile_card_rating'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.goToLeaderboard();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatCard(
              icon: AppIcons.flash,
              iconColor: const Color(0xFFF0C14B),
              value: xp,
              label: 'profile_stat_xp'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.openXpHistory();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatCard(
              icon: AppIcons.streak,
              iconColor: AppColors.secondary,
              value: streak,
              label: 'profile_indicator_streak'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.onStreakCardTap();
              },
            ),
          ),
        ],
      );
    });
  }
}

class _InstagramStat extends StatelessWidget {
  const _InstagramStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final content = Semantics(
      button: onTap != null,
      label: '$label: $value',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary(isDark),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return content;
    return ScalePress(
      scale: 0.96,
      onTap: onTap!,
      child: content,
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: profileTileDecoration(isDark),
      child: Column(
        children: [
          Icon(icon, size: 26, color: iconColor),
          const SizedBox(height: 10),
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
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary(isDark),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return ScalePress(
      scale: 0.97,
      onTap: onTap!,
      child: card,
    );
  }
}

BoxDecoration profileTileDecoration(bool isDark) {
  return BoxDecoration(
    color: AppColors.surface(isDark),
    borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
    border: Border.all(
      color: AppColors.border(isDark),
    ),
  );
}
