import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';

/// Bronze → diamond colors for the rank progress block.
({Color accent, Color deep}) rankTierColors(String tier) {
  switch (tier.toUpperCase()) {
    case 'SILVER':
      return (
        accent: const Color(0xFF9AABBC),
        deep: const Color(0xFF5E7082),
      );
    case 'GOLD':
      return (
        accent: const Color(0xFFF0AD4E),
        deep: const Color(0xFFE09428),
      );
    case 'PLATINUM':
      return (
        accent: const Color(0xFF8EBEFF),
        deep: const Color(0xFF3B82F6),
      );
    case 'DIAMOND':
      return (
        accent: const Color(0xFF3BADE0),
        deep: AppColors.primary,
      );
    case 'BRONZE':
    default:
      return (
        accent: const Color(0xFFE8A15A),
        deep: const Color(0xFFC47A32),
      );
  }
}

String resolvedRankTier({required String remoteTier, required int xp}) {
  if (remoteTier.isNotEmpty) return remoteTier;
  return switch (XpLevel.tierFor(xp)) {
    XpRankTier.starter => 'BRONZE',
    XpRankTier.bronze => 'BRONZE',
    XpRankTier.silver || XpRankTier.silver2 => 'SILVER',
    XpRankTier.gold => 'GOLD',
  };
}

/// Level name, percent, and a thick bar toward the next rank.
class ProfileRankProgress extends StatelessWidget {
  const ProfileRankProgress({
    super.key,
    required this.rankLabel,
    required this.rankTier,
    required this.currentXp,
    required this.nextXp,
    required this.progress,
    this.xpToNext = 0,
    this.onTap,
  });

  final String rankLabel;
  final String rankTier;
  final int currentXp;
  final int? nextXp;
  final double progress;
  final int xpToNext;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final colors = rankTierColors(rankTier);
    final level = XpLevel.levelFor(currentXp);
    final levelEnd = level * XpLevel.xpPerLevel;
    final levelProgress = XpLevel.progress(currentXp);
    final xpLeft = XpLevel.xpToNextLevel(currentXp);
    final track = isDark ? AppColors.darkInput : AppColors.lightInput;
    final xpStyle = textTheme.labelSmall?.copyWith(
      color: AppColors.textSecondary(isDark),
      fontWeight: FontWeight.w700,
    );

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(AppIcons.flash, size: 22, color: colors.deep),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'home_rank_xp'.trParams({'xp': '$currentXp'}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  height: 1.1,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: isDark ? 0.22 : 0.16),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                'profile_level_chip'.trParams({'level': '$level'}),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.deep,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'profile_xp_to_next_left'.trParams({'xp': '$xpLeft'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary(isDark),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: SizedBox(
            height: 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: track),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: levelProgress.clamp(0.0, 1.0),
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
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              'home_rank_xp'.trParams({'xp': '$currentXp'}),
              style: xpStyle,
            ),
            const Spacer(),
            Text(
              'home_rank_xp'.trParams({'xp': '$levelEnd'}),
              style: xpStyle?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    );

    if (onTap == null) return column;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: column,
    );
  }
}
