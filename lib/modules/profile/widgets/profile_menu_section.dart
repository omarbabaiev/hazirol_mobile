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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MenuGroup(
          title: 'profile_menu_group_learning'.tr,
          tiles: [
            ProfileMenuTile(
              icon: AppIcons.activity,
              iconBackground: AppColors.sand.withValues(alpha: 0.95),
              iconColor: AppColors.secondaryDark,
              title: 'profile_menu_xp_history'.tr,
              onTap: controller.openXpHistory,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _MenuGroup(
          title: 'profile_menu_group_settings'.tr,
          tiles: [
            ProfileMenuTile(
              icon: AppIcons.settings,
              iconBackground: AppColors.sky.withValues(alpha: 0.9),
              iconColor: AppColors.primary,
              title: 'settings'.tr,
              onTap: controller.openSettings,
            ),
          ],
        ),
      ],
    );
  }
}

class ProfileMenuGroup extends StatelessWidget {
  final List<Widget> tiles;

  const ProfileMenuGroup({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < tiles.length; i++) {
      if (i > 0) children.add(const ProfileSettingsDivider());
      children.add(tiles[i]);
    }
    return ProfileSettingsGroup(children: children);
  }
}

class _MenuGroup extends StatelessWidget {
  final String title;
  final List<Widget> tiles;

  const _MenuGroup({
    required this.title,
    required this.tiles,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final children = <Widget>[];
    for (var i = 0; i < tiles.length; i++) {
      if (i > 0) children.add(const ProfileSettingsDivider());
      children.add(tiles[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.15,
                  color: AppColors.textSecondary(isDark),
                ),
          ),
        ),
        ProfileSettingsGroup(children: children),
      ],
    );
  }
}

class ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  const ProfileMenuTile({
    super.key,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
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
            color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white,
          ),
        ),
        child: Icon(
          icon,
          size: 21,
          color: isDark ? AppColors.darkText : AppColors.lightText,
        ),
      ),
    );
  }
}
