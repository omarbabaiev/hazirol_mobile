import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/theme/rank_frame_asset.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_load_states.dart';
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
      final photoSize = size * rankFrameAvatarFrac;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticHelper.light();
          controller.openPhotoDetail();
        },
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              LeaderboardRankAvatar(
                fileId: controller.photoFileId,
                initial: controller.userInitial,
                xp: controller.energyPoints,
                rankLabel: controller.rankLabel,
                rankTier: controller.rankTier,
                rankDivision: controller.rankDivision,
                surfaceColor: page,
                size: size,
              ),
              if (uploading)
                Container(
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
    if (!controller.hasProfile) {
      return const ProfileEmptyCard();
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
              const _AvatarWithLevel(size: 116),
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
    final band = XpLevel.bandFor(xp);
    final next = controller.nextXpThreshold ?? band.nextMinXp;
    final progress = (controller.nextXpThreshold != null &&
            controller.nextXpThreshold! > 0)
        ? controller.rankProgress
        : XpLevel.progress(xp);
    final tier = resolvedRankTier(
      remoteTier: controller.rankTier,
      xp: xp,
    );
    final colors = rankTierColors(tier);
    final metal = XpLevel.metalLabelKey(band.tier).tr;
    final fallback =
        band.roman.isEmpty ? metal : '$metal ${band.roman}';
    final title =
        leaderboardRankTitle(controller.rankLabel) ?? fallback;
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
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.deep,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  next == null
                      ? 'home_rank_xp'.trParams({'xp': '$xp'})
                      : 'profile_xp_fraction'.trParams({
                          'current': '$xp',
                          'next': '$next',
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
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [colors.accent, colors.deep],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

