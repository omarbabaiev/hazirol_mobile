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
    this.showRankHeader = true,
    this.previewBadges = false,
  });

  final bool showSectionTitle;

  /// XP / level / streak strip above the badge grid.
  final bool showRankHeader;

  /// Profile preview: two side-by-side "Nailiyyətlər" tiles with arrow.
  final bool previewBadges;

  static AchievementModel? _previewOne(List<AchievementModel> all) {
    final unlocked = all.where((a) => a.unlocked).toList();
    if (unlocked.isNotEmpty) return unlocked.last;
    if (all.isNotEmpty) return all.first;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      final achievements = controller.achievements;

      if (previewBadges) {
        final preview = _previewOne(achievements);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: preview == null
                        ? const _AchievementsEmptyPreview()
                        : _AchievementsPreviewTile(achievement: preview),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _XpHistoryPreviewTile(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Row(
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _ReferralPreviewTile(),
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _ShareProfilePreviewTile(),
                  ),
                ),
              ],
            ),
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
          if (showRankHeader) ...[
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
          ],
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

class _AchievementsEmptyPreview extends GetView<ProfileController> {
  const _AchievementsEmptyPreview();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    final textTheme = Theme.of(context).textTheme;

    return ScalePress(
      onTap: () {
        HapticHelper.selection();
        controller.goToAchievements();
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        decoration: profileTileDecoration(isDark),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'achievements'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 18, color: muted),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    AppIcons.medal,
                    size: 36,
                    color: AppColors.primary.withValues(alpha: 0.75),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'profile_achievements_empty'.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: muted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
                Obx(() {
                  final unlocked = controller.achievements.where((a) => a.unlocked).length;
                  final total = controller.achievements.length;
                  if (total == 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      '$unlocked/$total',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  );
                }),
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

class _XpHistoryPreviewTile extends GetView<ProfileController> {
  const _XpHistoryPreviewTile();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    final accent = AppColors.sageDark;
    final last = controller.lastXpGain;
    final textTheme = Theme.of(context).textTheme;

    return ScalePress(
      onTap: () {
        HapticHelper.selection();
        controller.openXpHistory();
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        decoration: profileTileDecoration(isDark),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'profile_menu_xp_history'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 18, color: muted),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(AppIcons.flash, size: 26, color: accent),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    last == null
                        ? 'profile_last_xp_empty'.tr
                        : 'profile_last_xp_gain'.trParams({'xp': '$last'}),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: last == null ? muted : accent,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkInput
                          : AppColors.lightInput,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'profile_xp_history_all'.tr,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferralPreviewTile extends GetView<ProfileController> {
  const _ReferralPreviewTile();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    const accent = Color(0xFFF08A24);
    final textTheme = Theme.of(context).textTheme;

    return ScalePress(
      onTap: () {
        HapticHelper.selection();
        controller.openReferral();
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        decoration: profileTileDecoration(isDark),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'profile_menu_referral'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 18, color: muted),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(AppIcons.userAdd, size: 26, color: accent),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'profile_referral_tile_desc'.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkInput
                          : AppColors.lightInput,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'profile_referral_cta'.tr,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareProfilePreviewTile extends GetView<ProfileController> {
  const _ShareProfilePreviewTile();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    const accent = Color(0xFF5B8DEF);
    final textTheme = Theme.of(context).textTheme;

    return Obx(() {
      controller.userVersion.value;
      final handle = controller.username.trim();
      final hasHandle = handle.isNotEmpty;

      return ScalePress(
        onTap: () {
          HapticHelper.selection();
          controller.shareProfile();
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
          decoration: profileTileDecoration(isDark),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'profile_menu_share'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(AppIcons.chevronRight, size: 18, color: muted),
                ],
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(AppIcons.link, size: 26, color: accent),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      hasHandle
                          ? 'profile_share_tile_desc'
                              .trParams({'username': '@$handle'})
                          : 'profile_share_tile_empty'.tr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: hasHandle ? accent : muted,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkInput
                            : AppColors.lightInput,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          hasHandle
                              ? 'profile_share_cta'.tr
                              : 'profile_edit'.tr,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
                    color: unlocked ? null : AppColors.textSecondary(isDark),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
