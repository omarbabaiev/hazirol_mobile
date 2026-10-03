import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_avatar.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';

class _AvatarWithEdit extends GetView<ProfileController> {
  const _AvatarWithEdit();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const ProfileAvatar(size: 112),
          Positioned(
            right: 2,
            bottom: 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticHelper.selection();
                controller.openProfileEdit();
              },
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : AppColors.lightBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.edit,
                  size: 15,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact profile summary — details open in a bottom sheet.
class ProfileHeader extends GetView<ProfileController> {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    if (!controller.hasProfile) {
      return SoftCard(
        child: Column(
          children: [
            Icon(
              AppIcons.user,
              size: 48,
              color: AppColors.textSecondary(isDark).withValues(alpha: 0.9),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'profile_empty_title'.tr,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'profile_empty_desc'.tr,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      return PremiumCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Stack(
          children: [
            Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticHelper.light();
                    controller.onEditAvatar();
                  },
                  child: const _AvatarWithEdit(),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  controller.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(
                  height: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : AppColors.lightBorder,
                ),
                const SizedBox(height: AppSpacing.md),
                ProfileRankProgress(
                  rankLabel: controller.rankLabel,
                  rankTier: resolvedRankTier(
                    remoteTier: controller.rankTier,
                    xp: controller.energyPoints,
                  ),
                  currentXp: controller.energyPoints,
                  nextXp: controller.nextXpThreshold,
                  progress: controller.rankProgress,
                  xpToNext: controller.xpToNextRank,
                  onTap: () {
                    HapticHelper.selection();
                    controller.openRankMap();
                  },
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}
