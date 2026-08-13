import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';
import 'package:hazirol_mobile/modules/achievements/achievement_detail_view.dart';
import 'package:hazirol_mobile/modules/achievements/widgets/achievement_medal_face.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';

class ProfileAchievementsSection extends GetView<ProfileController> {
  const ProfileAchievementsSection({
    super.key,
    this.showSectionTitle = true,
  });

  final bool showSectionTitle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final achievements = controller.achievements;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSectionTitle) ...[
            Text(
              'achievements'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    AppIcons.medal,
                    color: AppColors.secondary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'stats_level'.trParams({
                          'level': '${controller.xpLevel}',
                        }),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'stats_xp_progress'.trParams({
                          'current': '${controller.xpIntoLevel}',
                          'total': '${controller.xpPerLevel}',
                        }),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: controller.xpLevelProgress,
                          minHeight: 8,
                          backgroundColor: isDark
                              ? AppColors.darkInput
                              : AppColors.lightInput,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'profile_stat_streak'.tr,
                  value: 'home_streak_days'.trParams({
                    'days': '${controller.streakDays}',
                  }),
                  icon: AppIcons.streak,
                  accent: AppColors.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MiniStatCard(
                  label: 'profile_stat_xp'.tr,
                  value: '${controller.energyPoints}',
                  icon: AppIcons.flash,
                  accent: AppColors.sageDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: achievements.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              // Medal 104 + title + padding
              childAspectRatio: 0.98,
            ),
            itemBuilder: (context, index) {
              return _AchievementTile(achievement: achievements[index]);
            },
          ),
        ],
      );
    });
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement});

  final AchievementModel achievement;

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScalePress(
      onTap: () {
        HapticHelper.selection();
        Get.toNamed(
          AppRoutes.achievementDetail,
          arguments: achievement,
        );
      },
      child: PremiumCard(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Hero(
              tag: achievementMedalHeroTag(achievement.id),
              child: Material(
                type: MaterialType.transparency,
                child: AchievementMedalFace(
                  achievement: achievement,
                  size: 104,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              achievement.titleKey.tr,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: unlocked
                        ? null
                        : AppColors.textSecondary(isDark),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
