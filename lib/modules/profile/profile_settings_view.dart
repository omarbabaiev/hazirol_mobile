import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/theme_controller.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

class ProfileSettingsView extends GetView<ProfileController> {
  const ProfileSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeController = Get.find<ThemeController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr),
        leading: AppBackButton(onPressed: Get.back),
        actions: [
          if (controller.hasAccount)
            IconButton(
              tooltip: 'logout'.tr,
              icon: Icon(
                AppIcons.logout,
                color: AppColors.error,
              ),
              onPressed: () {
                HapticHelper.selection();
                controller.confirmLogout();
              },
            ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
          AppSpacing.screenHorizontal,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (controller.hasAccount) ...[
            ProfileSettingsGroup(
              children: [
                ProfileSettingTile(
                  icon: AppIcons.edit,
                  iconBackground: AppColors.sky.withValues(alpha: 0.9),
                  iconColor: AppColors.primary,
                  title: 'profile_edit_title'.tr,
                  subtitle: controller.userEmail.isNotEmpty
                      ? controller.userEmail
                      : null,
                  onTap: controller.openProfileEdit,
                ),
                const ProfileSettingsDivider(),
                ProfileSettingTile(
                  icon: AppIcons.lock,
                  iconBackground: AppColors.rose.withValues(alpha: 0.85),
                  iconColor: AppColors.error,
                  title: 'change_password'.tr,
                  subtitle: 'change_password_desc'.tr,
                  onTap: controller.openChangePassword,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ProfileSettingsGroup(
            children: [
              ProfileSettingTile(
                icon: AppIcons.teacher,
                iconBackground: AppColors.sky.withValues(alpha: 0.9),
                iconColor: AppColors.primary,
                title: 'profile_menu_track'.tr,
                onTap: controller.openTrackSheet,
              ),
              const ProfileSettingsDivider(),
              ProfileSettingTile(
                icon: AppIcons.activity,
                iconBackground: AppColors.sand.withValues(alpha: 0.95),
                iconColor: AppColors.secondaryDark,
                title: 'profile_menu_xp_history'.tr,
                onTap: controller.openXpHistory,
              ),
              if (controller.hasAccount) ...[
                const ProfileSettingsDivider(),
                ProfileSettingTile(
                  icon: AppIcons.coin,
                  iconBackground: AppColors.sand.withValues(alpha: 0.95),
                  iconColor: AppColors.secondaryDark,
                  title: 'coin_wallet_title'.tr,
                  subtitle: 'coin_wallet_settings_subtitle'.tr,
                  onTap: controller.openCoinWallet,
                ),
                const ProfileSettingsDivider(),
                ProfileSettingTile(
                  icon: AppIcons.crown,
                  iconBackground: AppColors.peach.withValues(alpha: 0.9),
                  iconColor: AppColors.secondaryDark,
                  title: 'profile_menu_subscription'.tr,
                  onTap: controller.onSubscriptionTap,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => ProfileSettingsGroup(
              children: [
                ProfileSettingTile(
                  icon: themeController.isDark.value
                      ? AppIcons.darkMode
                      : AppIcons.lightMode,
                  iconBackground: AppColors.sand.withValues(alpha: 0.85),
                  iconColor: AppColors.secondaryDark,
                  title: themeController.isDark.value
                      ? 'dark_theme'.tr
                      : 'light_theme'.tr,
                  trailing: CupertinoSwitch(
                    value: themeController.isDark.value,
                    activeTrackColor: AppColors.primary,
                    onChanged: (_) => themeController.toggleTheme(),
                  ),
                ),
                const ProfileSettingsDivider(),
                ProfileSettingTile(
                  icon: AppIcons.notification,
                  iconBackground: AppColors.rose.withValues(alpha: 0.85),
                  iconColor: AppColors.error,
                  title: 'notifications'.tr,
                  subtitle: 'notif_prefs_subtitle'.tr,
                  onTap: controller.openNotificationPreferences,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ProfileSettingsGroup(
            children: [
              if (controller.hasAccount) ...[
                ProfileSettingTile(
                  icon: AppIcons.help,
                  iconBackground: AppColors.sage.withValues(alpha: 0.85),
                  iconColor: AppColors.primaryDark,
                  title: 'settings_help_center'.tr,
                  subtitle: 'settings_help_center_desc'.tr,
                  onTap: controller.openHelpCenter,
                ),
                const ProfileSettingsDivider(),
              ],
              ProfileSettingTile(
                icon: AppIcons.document,
                iconBackground: AppColors.lavender.withValues(alpha: 0.85),
                iconColor: const Color(0xFF6B5CE0),
                title: 'settings_terms'.tr,
                onTap: () => controller.openLegal('TERMS'),
              ),
              const ProfileSettingsDivider(),
              ProfileSettingTile(
                icon: AppIcons.lock,
                iconBackground: AppColors.rose.withValues(alpha: 0.85),
                iconColor: AppColors.error,
                title: 'settings_privacy_policy'.tr,
                onTap: () => controller.openLegal('PRIVACY'),
              ),
              const ProfileSettingsDivider(),
              ProfileSettingTile(
                icon: AppIcons.info,
                iconBackground:
                    isDark ? AppColors.darkInput : AppColors.lightInput,
                iconColor: AppColors.textSecondary(isDark),
                title: 'about'.tr,
                subtitle: 'about_desc_short'.tr,
                onTap: controller.onAboutTap,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ProfileSettingsGroup(
            children: [
              _ActionTile(
                label: 'logout'.tr,
                color: AppColors.error,
                onTap: controller.confirmLogout,
              ),
              if (controller.hasAccount) ...[
                const ProfileSettingsDivider(),
                _ActionTile(
                  label: 'delete_account'.tr,
                  color: AppColors.textSecondary(isDark),
                  onTap: controller.confirmDeleteAccount,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
    );
  }
}
