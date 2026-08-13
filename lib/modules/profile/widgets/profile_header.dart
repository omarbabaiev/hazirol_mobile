import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/level_avatar.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';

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
      return PremiumCard(
        onTap: () {
          HapticHelper.selection();
          controller.openProfileDetails();
        },
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            LevelAvatar(
              initial: controller.userInitial,
              xp: controller.energyPoints,
              size: 68,
              imageUrl: controller.avatarUrl,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'profile_view_details'.tr,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              color: AppColors.textSecondary(isDark).withValues(alpha: 0.65),
            ),
          ],
        ),
      );
    });
  }
}
