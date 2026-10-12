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
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';

class ProfileAchievementsSection extends GetView<ProfileController> {
  const ProfileAchievementsSection({
    super.key,
    this.showSectionTitle = true,
    this.previewBadges = false,
  });

  final bool showSectionTitle;

  /// Profile preview: two side-by-side "Nailiyyətlər" tiles with arrow.
  final bool previewBadges;

  static List<AchievementModel> _previewPair(List<AchievementModel> all) {
    final unlocked = all.where((a) => a.unlocked).toList();
    final locked = all.where((a) => !a.unlocked).toList();
    final selected = <AchievementModel>[];

    if (unlocked.length >= 2) {
      selected.addAll(unlocked.sublist(unlocked.length - 2));
    } else {
      selected.addAll(unlocked);
      for (final item in locked) {
        if (selected.length >= 2) break;
        selected.add(item);
      }
    }
    return selected;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      final achievements = controller.achievements;

      if (previewBadges) {
        final pair = _previewPair(achievements);
        if (pair.isEmpty) return const SizedBox.shrink();
        return Row(
          children: [
            for (var i = 0; i < pair.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: _AchievementsPreviewTile(achievement: pair[i]),
                ),
              ),
            ],
          ],
        );
      }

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
            child: ProfileRankProgress(
              rankLabel: controller.rankLabel,
              rankTier: resolvedRankTier(
                remoteTier: controller.rankTier,
                xp: controller.energyPoints,
              ),
              currentXp: controller.energyPoints,
              nextXp: controller.nextXpThreshold,
              progress: controller.rankProgress,
              xpToNext: controller.xpToNextRank,
              onTap: () {
                HapticHelper.selection();
                Get.toNamed(AppRoutes.rankMap);
              },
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
              childAspectRatio: 1,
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

class _AchievementsPreviewTile extends GetView<ProfileController> {
  const _AchievementsPreviewTile({required this.achievement});

  final AchievementModel achievement;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: profileTileDecoration(isDark),
      child: Column(
        children: [
          ScalePress(
            onTap: () {
              HapticHelper.selection();
              controller.goToAchievements();
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'achievements'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 18, color: muted),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size =
                      constraints.biggest.shortestSide.clamp(64.0, 120.0);
                  return ScalePress(
                    onTap: () {
                      HapticHelper.selection();
                      Get.toNamed(
                        AppRoutes.achievementDetail,
                        arguments: achievement,
                      );
                    },
                    child: Hero(
                      tag: achievementMedalHeroTag(achievement.id),
                      child: Material(
                        type: MaterialType.transparency,
                        child: AchievementMedalFace(
                          achievement: achievement,
                          size: size,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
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
                    color: unlocked ? null : AppColors.textSecondary(isDark),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
