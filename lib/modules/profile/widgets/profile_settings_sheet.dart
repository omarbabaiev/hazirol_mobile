import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/theme_controller.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

Future<void> showProfileSettingsSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => const ProfileSettingsSheet(),
  );
}

class ProfileSettingsSheet extends GetView<ProfileController> {
  const ProfileSettingsSheet({super.key});

  static const _topRadius = 28.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final themeController = Get.find<ThemeController>();

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(_topRadius),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                    .withValues(alpha: isDark ? 0.94 : 0.97),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(_topRadius),
                ),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
                    blurRadius: 32,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.22)
                            : const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'settings'.tr,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'settings_sheet_subtitle'.tr,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary(isDark),
                                        fontWeight: FontWeight.w500,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          _CloseButton(isDark: isDark, onTap: () => Get.back()),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          AppSpacing.sm,
                          AppSpacing.screenHorizontal,
                          bottom + AppSpacing.lg,
                        ),
                        children: [
                          Obx(
                            () => ProfileSettingsGroup(
                              children: [
                                ProfileSettingTile(
                                  icon: themeController.isDark.value
                                      ? AppIcons.darkMode
                                      : AppIcons.lightMode,
                                  iconBackground:
                                      AppColors.sand.withValues(alpha: 0.85),
                                  iconColor: AppColors.secondaryDark,
                                  title: themeController.isDark.value
                                      ? 'dark_theme'.tr
                                      : 'light_theme'.tr,
                                  trailing: CupertinoSwitch(
                                    value: themeController.isDark.value,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (_) =>
                                        themeController.toggleTheme(),
                                  ),
                                ),
                                const ProfileSettingsDivider(),
                                ProfileSettingTile(
                                  icon: AppIcons.notification,
                                  iconBackground:
                                      AppColors.rose.withValues(alpha: 0.85),
                                  iconColor: AppColors.error,
                                  title: 'notifications'.tr,
                                  subtitle: 'notifications_desc'.tr,
                                  trailing: CupertinoSwitch(
                                    value:
                                        controller.notificationsEnabled.value,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: controller.toggleNotifications,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ProfileSettingsGroup(
                            children: [
                              ProfileSettingTile(
                                icon: AppIcons.language,
                                iconBackground:
                                    AppColors.sky.withValues(alpha: 0.85),
                                iconColor: AppColors.primaryDark,
                                title: 'language'.tr,
                                subtitle: 'language_az'.tr,
                                onTap: controller.onLanguageTap,
                              ),
                              const ProfileSettingsDivider(),
                              ProfileSettingTile(
                                icon: AppIcons.help,
                                iconBackground:
                                    AppColors.sage.withValues(alpha: 0.85),
                                iconColor: AppColors.primaryDark,
                                title: 'settings_help_center'.tr,
                                subtitle: 'settings_help_center_desc'.tr,
                                onTap: () {
                                  Get.back();
                                  controller.openHelpCenter();
                                },
                              ),
                              const ProfileSettingsDivider(),
                              ProfileSettingTile(
                                icon: AppIcons.document,
                                iconBackground:
                                    AppColors.lavender.withValues(alpha: 0.85),
                                iconColor: const Color(0xFF6B5CE0),
                                title: 'settings_terms'.tr,
                                onTap: () {
                                  Get.back();
                                  controller.openLegal('TERMS');
                                },
                              ),
                              const ProfileSettingsDivider(),
                              ProfileSettingTile(
                                icon: AppIcons.lock,
                                iconBackground:
                                    AppColors.rose.withValues(alpha: 0.85),
                                iconColor: AppColors.error,
                                title: 'settings_privacy_policy'.tr,
                                onTap: () {
                                  Get.back();
                                  controller.openLegal('PRIVACY');
                                },
                              ),
                              const ProfileSettingsDivider(),
                              ProfileSettingTile(
                                icon: AppIcons.info,
                                iconBackground: isDark
                                    ? AppColors.darkInput
                                    : AppColors.lightInput,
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
                                onTap: () {
                                  Get.back();
                                  controller.confirmLogout();
                                },
                              ),
                              if (controller.hasAccount) ...[
                                const ProfileSettingsDivider(),
                                _ActionTile(
                                  label: 'delete_account'.tr,
                                  color: AppColors.textSecondary(isDark),
                                  onTap: () {
                                    Get.back();
                                    controller.confirmDeleteAccount();
                                  },
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _CloseButton({
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? AppColors.darkInput : AppColors.lightInput,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            AppIcons.close,
            size: 18,
            color: AppColors.textSecondary(isDark),
          ),
        ),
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
