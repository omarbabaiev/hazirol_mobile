import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/level_avatar.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_setting_tile.dart';

/// Same motion/style as Parametrlər sheet.
Future<void> showProfileDetailsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: false,
    enableDrag: true,
    isDismissible: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    elevation: 0,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 520),
      reverseDuration: Duration(milliseconds: 340),
      curve: Cubic(0.32, 0.72, 0, 1),
      reverseCurve: Cubic(0.4, 0, 0.68, 0.06),
    ),
    builder: (context) => const ProfileDetailsSheet(),
  );
}

class ProfileDetailsSheet extends GetView<ProfileController> {
  const ProfileDetailsSheet({super.key});

  static const _topRadius = 28.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final textTheme = Theme.of(context).textTheme;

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
                            child: Text(
                              'profile_details_title'.tr,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          _CloseButton(
                            isDark: isDark,
                            onTap: () => Get.back(),
                          ),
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
                          Center(child: _EditableAvatar(isDark: isDark)),
                          const SizedBox(height: AppSpacing.md),
                          Center(
                            child: Text(
                              controller.userName,
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Center(
                            child: TextButton.icon(
                              onPressed: () {
                                HapticHelper.selection();
                                controller.onEditName();
                              },
                              icon: const Icon(AppIcons.edit, size: 16),
                              label: Text('profile_edit_name'.tr),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ProfileSettingsGroup(
                            children: [
                              ProfileSettingTile(
                                icon: AppIcons.phone,
                                iconBackground:
                                    AppColors.sky.withValues(alpha: 0.85),
                                iconColor: AppColors.primaryDark,
                                title: 'profile_phone'.tr,
                                subtitle: controller.userPhone.isEmpty
                                    ? '—'
                                    : controller.userPhone,
                              ),
                              const ProfileSettingsDivider(),
                              ProfileSettingTile(
                                icon: AppIcons.mail,
                                iconBackground:
                                    AppColors.sage.withValues(alpha: 0.85),
                                iconColor: AppColors.primaryDark,
                                title: 'profile_email'.tr,
                                subtitle: controller.userEmail.isEmpty
                                    ? '—'
                                    : controller.userEmail,
                              ),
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

class _EditableAvatar extends GetView<ProfileController> {
  final bool isDark;

  const _EditableAvatar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      return ScalePress(
        onTap: () {
          HapticHelper.light();
          controller.onEditAvatar();
        },
        child: SizedBox(
          width: 104,
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: LevelAvatar(
                  initial: controller.userInitial,
                  xp: controller.energyPoints,
                  size: 96,
                  imageUrl: controller.avatarUrl,
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      width: 2.5,
                    ),
                  ),
                  child: const Icon(
                    AppIcons.camera,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
