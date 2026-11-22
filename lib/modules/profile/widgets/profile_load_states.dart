import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';

/// Dedicated first-load skeleton that mirrors the real profile layout.
class ProfileSkeletonBody extends StatelessWidget {
  const ProfileSkeletonBody({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppSkeletonizer(
      enabled: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface(isDark),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              height: 22,
                              width: 36,
                              decoration: BoxDecoration(
                                color: AppColors.surface(isDark),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 12,
                              width: 48,
                              decoration: BoxDecoration(
                                color: AppColors.surface(isDark),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            height: 78,
            decoration: profileTileDecoration(isDark),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            height: 96,
            decoration: profileTileDecoration(isDark),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: profileTileDecoration(isDark),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: profileTileDecoration(isDark),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Premium error panel with retry — keeps pull-to-refresh working.
class ProfileErrorBody extends GetView<ProfileController> {
  const ProfileErrorBody({super.key, this.bottomPadding = 0});

  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: AppIcons.danger,
      title: 'profile_load_error_title'.tr,
      message: 'profile_load_error_desc'.tr,
      actionLabel: 'retry'.tr,
      onAction: () {
        HapticHelper.selection();
        controller.refreshProfile();
      },
      bottomPadding: bottomPadding,
    );
  }
}

/// Guest / incomplete profile empty state.
class ProfileEmptyCard extends GetView<ProfileController> {
  const ProfileEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final muted = AppColors.textSecondary(isDark);

    return PremiumCard(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.16),
                  AppColors.sageDark.withValues(alpha: isDark ? 0.2 : 0.1),
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              AppIcons.user,
              size: 40,
              color: AppColors.primary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: AppSpacing.md + 2),
          Text(
            'profile_empty_title'.tr,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            'profile_empty_desc'.tr,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: muted, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.lg),
          ScalePress(
            onTap: () {
              HapticHelper.selection();
              controller.openProfileEdit();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Text(
                controller.hasAccount ? 'profile_edit'.tr : 'login'.tr,
                style: textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
