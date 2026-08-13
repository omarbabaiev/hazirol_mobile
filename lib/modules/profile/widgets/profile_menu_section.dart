import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

class ProfileMenuSection extends GetView<ProfileController> {
  const ProfileMenuSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileSettingsGroup(
      children: [
        _SoftMenuTile(
          icon: AppIcons.map,
          iconBackground: AppColors.sage.withValues(alpha: 0.9),
          iconColor: AppColors.primaryDark,
          title: 'profile_menu_stats'.tr,
          onTap: controller.goToStats,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.cup,
          iconBackground: AppColors.sand.withValues(alpha: 0.95),
          iconColor: const Color(0xFFF0AD4E),
          title: 'achievements'.tr,
          onTap: controller.goToAchievements,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.bookmark,
          iconBackground: AppColors.sky.withValues(alpha: 0.9),
          iconColor: AppColors.primary,
          title: 'profile_menu_saved'.tr,
          onTap: controller.onSavedTap,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.target,
          iconBackground: AppColors.rose.withValues(alpha: 0.9),
          iconColor: AppColors.error,
          title: 'profile_menu_mistakes'.tr,
          onTap: controller.goToMistakes,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.crown,
          iconBackground: AppColors.peach.withValues(alpha: 0.9),
          iconColor: AppColors.secondaryDark,
          title: 'profile_menu_subscription'.tr,
          onTap: controller.onSubscriptionTap,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.bag,
          iconBackground: AppColors.sage.withValues(alpha: 0.9),
          iconColor: AppColors.primaryDark,
          title: 'profile_menu_store'.tr,
          onTap: controller.onPurchasesTap,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.gift,
          iconBackground: AppColors.lavender.withValues(alpha: 0.9),
          iconColor: const Color(0xFF6B5CE0),
          title: 'profile_menu_promo'.tr,
          onTap: controller.onPromoCodesTap,
        ),
        const ProfileSettingsDivider(),
        _SoftMenuTile(
          icon: AppIcons.settings,
          iconBackground: AppColors.sky.withValues(alpha: 0.9),
          iconColor: AppColors.primary,
          title: 'settings'.tr,
          onTap: controller.openSettings,
        ),
      ],
    );
  }
}

class _SoftMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  const _SoftMenuTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      scale: 0.985,
      onTap: () {
        HapticHelper.selection();
        onTap();
      },
      child: ProfileSettingTile(
        icon: icon,
        iconBackground: iconBackground,
        iconColor: iconColor,
        title: title,
        onTap: null,
        trailing: Icon(
          AppIcons.chevronRight,
          color: AppColors.lightTextSecondary.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}

class ProfileTitleActions extends GetView<ProfileController> {
  const ProfileTitleActions({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: Text(
            'profile'.tr,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
          ),
        ),
        _HeaderIconButton(
          icon: AppIcons.settings,
          isDark: isDark,
          onTap: () {
            HapticHelper.selection();
            controller.openSettings();
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        _HeaderIconButton(
          icon: AppIcons.notification,
          isDark: isDark,
          showBadge: true,
          onTap: () {
            HapticHelper.selection();
            controller.onNotificationsTap();
          },
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final bool showBadge;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              size: 21,
              color: isDark ? AppColors.darkText : AppColors.lightText,
            ),
            if (showBadge)
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
