import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/achievements/achievement_detail_view.dart';
import 'package:hazirol_mobile/modules/achievements/widgets/achievement_medal_face.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Single home card for the latest unlocked badge.
class HomeAchievementsGrid extends GetView<HomeController> {
  const HomeAchievementsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final achievement = controller.latestAchievement;
      if (achievement == null) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Text(
            'achievements'.tr,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          ScalePress(
            onTap: () {
              HapticHelper.selection();
              Get.toNamed(
                AppRoutes.achievementDetail,
                arguments: achievement,
              );
            },
            child: SoftCard(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              radius: AppSpacing.radiusXl,
              child: Row(
                children: [
                  Hero(
                    tag: achievementMedalHeroTag(achievement.id),
                    child: Material(
                      type: MaterialType.transparency,
                      child: AchievementMedalFace(
                        achievement: achievement,
                        size: 72,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          achievement.titleKey.tr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          achievement.subtitleKey.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary(isDark),
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    AppIcons.chevronRight,
                    color: AppColors.textSecondary(isDark),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
