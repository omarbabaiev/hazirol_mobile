import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';

class _AvatarWithLevel extends GetView<ProfileController> {
  const _AvatarWithLevel({this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final page = isDark ? const Color(0xFF0E1620) : const Color(0xFFE8F1F7);

    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      final uploading = controller.isUploadingAvatar.value;
      final photoSize = size * 0.86;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticHelper.light();
          controller.openPhotoDetail();
        },
        child: SizedBox(
          width: size,
          height: size + 12,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              LeaderboardRankAvatar(
                fileId: controller.photoFileId,
                initial: controller.userInitial,
                xp: controller.energyPoints,
                rankLabel: controller.rankLabel,
                surfaceColor: page,
                size: size,
              ),
              if (uploading)
                Positioned(
                  top: (size - photoSize) / 2,
                  child: Container(
                    width: photoSize,
                    height: photoSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.35),
                    ),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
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

/// Avatar left + Instagram-style stats right, then rank + XP card.
class ProfileHeader extends GetView<ProfileController> {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    if (!controller.hasProfile) {
      return SoftCard(
        child: Column(
          children: [
            Icon(
              AppIcons.user,
              size: 48,
              color: AppColors.textSecondary(isDark).withValues(alpha: 0.9),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'profile_empty_title'.tr,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'profile_empty_desc'.tr,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _AvatarWithLevel(size: 96),
              const SizedBox(width: AppSpacing.md),
              const Expanded(child: ProfileStatsCard(instagramStyle: true)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          const _RankXpCard(),
        ],
      );
    });
  }
}

/// Rank row + XP bar in one tappable card (opens rank map).
class _RankXpCard extends GetView<ProfileController> {
  const _RankXpCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final xp = controller.energyPoints;
    final next = controller.nextXpThreshold;
    final goal = (next != null && next > 0)
        ? next
        : XpLevel.levelFor(xp) * XpLevel.xpPerLevel;
    final progress = (next != null && next > 0)
        ? controller.rankProgress
        : XpLevel.progress(xp);
    final tier = resolvedRankTier(
      remoteTier: controller.rankTier,
      xp: xp,
    );
    final colors = rankTierColors(tier);
    final title =
        leaderboardRankTitle(controller.rankLabel) ?? controller.rankLabel;
    final muted = AppColors.textSecondary(isDark);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticHelper.selection();
        controller.openRankMap();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: profileTileDecoration(isDark),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        colors.accent.withValues(alpha: isDark ? 0.18 : 0.14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(AppIcons.diamond, size: 20, color: colors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'profile_xp_fraction'.trParams({
                    'current': '$xp',
                    'next': '$goal',
                  }),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(AppIcons.chevronRight, color: muted),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: SizedBox(
                height: 8,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE6EEF4),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: const ColoredBox(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticHelper.selection();
                controller.onStreakCardTap();
              },
              child: Row(
                children: [
                  Icon(
                    AppIcons.streak,
                    size: 18,
                    color: const Color(0xFFF08A24),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'home_streak_days'
                          .trParams({'days': '${controller.streakDays}'}),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (controller.longestStreak > 0)
                    Text(
                      'leaderboard_detail_streak_record'.trParams({
                        'days': '${controller.longestStreak}',
                      }),
                      style: textTheme.bodySmall?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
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
