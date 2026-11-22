import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/plan_app_bar_button.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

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
          child: Obx(() {
            controller.userVersion.value;
            final name = controller.userName.trim();
            final handle = controller.username.trim();
            final trackName = controller.activeTrackName;
            final muted = AppColors.textSecondary(isDark);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isNotEmpty ? name : 'profile'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                ),
                if (handle.isNotEmpty || trackName.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    children: [
                      if (handle.isNotEmpty)
                        Text(
                          '@$handle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: muted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      if (trackName.isNotEmpty)
                        _ProfileTrackChip(
                          label: trackName,
                          isDark: isDark,
                          muted: muted,
                          onTap: () {
                            HapticHelper.selection();
                            controller.openTrackSheet();
                          },
                        ),
                    ],
                  ),
                ],
              ],
            );
          }),
        ),
        PlanAppBarButton(
          onTap: () {
            HapticHelper.selection();
            controller.onSubscriptionTap();
          },
        ),
        const SizedBox(width: AppSpacing.sm),
        ProfileSettingsAppBarButton(compact: true, isDark: isDark),
      ],
    );
  }
}

class _ProfileTrackChip extends StatelessWidget {
  const _ProfileTrackChip({
    required this.label,
    required this.isDark,
    required this.muted,
    required this.onTap,
  });

  final String label;
  final bool isDark;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: ScalePress(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 6, 3),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface.withValues(alpha: 0.85)
                : AppColors.lightSurface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.teacher, size: 12, color: AppColors.primary),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: isDark ? AppColors.darkText : AppColors.lightText,
                        height: 1.1,
                      ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                AppIcons.expandMore,
                size: 14,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileSettingsAppBarButton extends StatelessWidget {
  const ProfileSettingsAppBarButton({
    super.key,
    this.compact = false,
    this.isDark,
  });

  final bool compact;
  final bool? isDark;

  @override
  Widget build(BuildContext context) {
    final dark =
        isDark ?? Theme.of(context).brightness == Brightness.dark;
    final controller = Get.find<ProfileController>();

    if (compact) {
      return _HeaderIconButton(
        icon: AppIcons.settings,
        isDark: dark,
        onTap: () {
          HapticHelper.selection();
          controller.openSettings();
        },
      );
    }

    return IconButton(
      tooltip: 'settings'.tr,
      icon: const Icon(AppIcons.settings),
      onPressed: () {
        HapticHelper.selection();
        controller.openSettings();
      },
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
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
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
