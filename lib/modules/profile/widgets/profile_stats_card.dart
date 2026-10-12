import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';

/// Reyting, XP, and rütbə — three equal cards, or Instagram-style next to avatar.
class ProfileStatsCard extends GetView<ProfileController> {
  const ProfileStatsCard({super.key, this.instagramStyle = false});

  final bool instagramStyle;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.progressRx.value;
      controller.userVersion.value;
      final place = controller.leaderboardPosition.value;
      final tier = resolvedRankTier(
        remoteTier: controller.rankTier,
        xp: controller.energyPoints,
      );
      final rating = place == null ? '—' : '#$place';
      final xp = '${controller.energyPoints}';
      final rank = _tierName(controller.rankLabel, tier);

      final colors = rankTierColors(tier);

      if (instagramStyle) {
        return Row(
          children: [
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.cup,
                iconColor: const Color(0xFFF0C14B),
                value: rating,
                label: 'profile_card_rating'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.goToLeaderboard();
                },
              ),
            ),
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.flash,
                iconColor: const Color(0xFFF0C14B),
                value: xp,
                label: 'profile_stat_xp'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.openXpHistory();
                },
              ),
            ),
            Expanded(
              child: _InstagramStat(
                icon: AppIcons.diamond,
                iconColor: colors.accent,
                value: rank,
                label: 'leaderboard_detail_rank_label'.tr,
                onTap: () {
                  HapticHelper.selection();
                  controller.openRankMap();
                },
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: AppIcons.cup,
              iconColor: const Color(0xFFF0C14B),
              value: rating,
              label: 'profile_card_rating'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.goToLeaderboard();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatCard(
              icon: AppIcons.flash,
              iconColor: const Color(0xFFF0C14B),
              value: xp,
              label: 'profile_stat_xp'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.openXpHistory();
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatCard(
              icon: AppIcons.diamond,
              iconColor: colors.accent,
              value: rank,
              label: 'leaderboard_detail_rank_label'.tr,
              onTap: () {
                HapticHelper.selection();
                controller.openRankMap();
              },
            ),
          ),
        ],
      );
    });
  }
}

class _InstagramStat extends StatelessWidget {
  const _InstagramStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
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

    if (onTap == null) return content;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }
}

String _tierName(String label, String tier) {
  final mark = RankMark.parse(label);
  return switch ((mark?.tier ?? tier).toUpperCase()) {
    'SILVER' => 'home_rank_silver'.tr,
    'GOLD' => 'home_rank_gold'.tr,
    'PLATINUM' => 'home_rank_platinum'.tr,
    'DIAMOND' => 'home_rank_diamond'.tr,
    _ => 'home_rank_bronze'.tr,
  };
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: profileTileDecoration(isDark),
      child: Column(
        children: [
          Icon(icon, size: 26, color: iconColor),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary(isDark),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }
}

BoxDecoration profileTileDecoration(bool isDark) {
  return BoxDecoration(
    color: isDark ? const Color(0xFF172033) : Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color:
          isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
    ),
  );
}
