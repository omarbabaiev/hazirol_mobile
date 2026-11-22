import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';

/// Card showing academic metrics: questions answered, accuracy %, and completed tests.
class ProfileAcademicStatsCard extends GetView<ProfileController> {
  const ProfileAcademicStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final muted = AppColors.textSecondary(isDark);

    return Obx(() {
      controller.progressRx.value;
      final questions = controller.totalQuestionsAnswered;
      final tests = controller.testsCompleted;
      final accuracy = controller.accuracyPercent;

      return ScalePress(
        onTap: () {
          HapticHelper.selection();
          Get.toNamed(AppRoutes.stats);
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: profileTileDecoration(isDark),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    AppIcons.activity,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: Text(
                      'stats_title'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'home_view_all'.tr,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(AppIcons.chevronRight, size: 16, color: muted),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _AcademicItem(
                      value: '$questions',
                      label: 'stats_questions'.tr,
                      icon: AppIcons.document,
                      accent: AppColors.skyDark,
                      isDark: isDark,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                  Expanded(
                    child: _AcademicItem(
                      value: '$accuracy%',
                      label: 'stats_accuracy'.tr,
                      icon: AppIcons.check,
                      accent: AppColors.successColor(isDark),
                      isDark: isDark,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                  Expanded(
                    child: _AcademicItem(
                      value: '$tests',
                      label: 'tests'.tr,
                      icon: AppIcons.cup,
                      accent: AppColors.secondary,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AcademicItem extends StatelessWidget {
  const _AcademicItem({
    required this.value,
    required this.label,
    required this.icon,
    required this.accent,
    required this.isDark,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                height: 1.1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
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
    );
  }
}
