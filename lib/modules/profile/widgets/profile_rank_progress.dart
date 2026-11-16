import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';

export 'package:hazirol_mobile/core/theme/rank_tier_palette.dart'
    show rankTierColors, rankTierPalette, RankTierPalette;

String resolvedRankTier({required String remoteTier, required int xp}) {
  if (remoteTier.isNotEmpty) return remoteTier;
  return XpLevel.tierForXp(xp);
}

/// Rank name, XP toward next band, and a thick progress bar.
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
    final band = XpLevel.bandFor(currentXp);
    final colors = rankTierColors(
      rankTier.isNotEmpty ? rankTier : band.tier,
    );
    final metal = XpLevel.metalLabelKey(band.tier).tr;
    final fallbackTitle =
        band.roman.isEmpty ? metal : '$metal ${band.roman}';
    final title = leaderboardRankTitle(rankLabel) ?? fallbackTitle;
    final next = nextXp ?? band.nextMinXp;
    final left = next == null
        ? 0
        : (next - currentXp).clamp(0, 999999);
    final barProgress = nextXp != null && nextXp! > 0
        ? progress
        : XpLevel.progress(currentXp);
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
                title,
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
          next == null
              ? 'profile_rank_max'.tr
              : 'profile_xp_to_next_left'.trParams({'xp': '$left'}),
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
                  widthFactor: barProgress.clamp(0.0, 1.0),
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
              next == null
                  ? 'home_rank_diamond'.tr
                  : 'home_rank_xp'.trParams({'xp': '$next'}),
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
