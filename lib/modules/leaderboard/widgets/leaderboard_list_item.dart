import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_hero.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';

class LeaderboardXpChip extends StatelessWidget {
  const LeaderboardXpChip({
    super.key,
    required this.points,
    required this.accent,
    required this.background,
    required this.textColor,
    this.expand = false,
  });

  final int points;
  final Color accent;
  final Color background;
  final Color textColor;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final label = 'leaderboard_xp_value'.trParams({
      'count': formatLeaderboardXp(points),
    });

    return Container(
      width: expand ? double.infinity : null,
      padding: EdgeInsets.symmetric(
        horizontal: expand ? AppSpacing.sm : AppSpacing.md - AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.flash, size: 14, color: accent),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class LeaderboardListItem extends StatelessWidget {
  final LeaderboardEntry entry;
  final String initial;
  final bool highlighted;

  const LeaderboardListItem({
    super.key,
    required this.entry,
    required this.initial,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final isYou = entry.isCurrentUser;
    final xp = entry.displayXp;

    final accent = isYou ? AppColors.primary : AppColors.textSecondary(isDark);
    final cardBg = isYou
        ? AppColors.accentFill(AppColors.primary, isDark)
        : AppColors.surface(isDark);
    final chipBg = isYou
        ? AppColors.accentChip(AppColors.primary, isDark)
        : (isDark ? AppColors.darkInput : AppColors.lightInput);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = AppColors.textSecondary(isDark);
    final publicName = entry.label;
    final border =
        highlighted ? AppColors.primary : AppColors.border(isDark);

    final radius = BorderRadius.circular(AppSpacing.radiusXl);

    return Semantics(
      button: true,
      label: publicName,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: highlighted
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl + 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                  ),
                ],
              )
            : null,
        child: PremiumCard(
          color: cardBg,
          showShadow: false,
          borderColor: border,
          borderWidth: highlighted ? 2.5 : 1,
          borderRadius: radius,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          onTap: () => openLeaderboardProfile(entry),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    entry.rank > 0 ? '${entry.rank}' : '—',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: accent,
                      height: 1,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Hero(
                tag: leaderboardAvatarHeroTag(entry),
                child: Material(
                  type: MaterialType.transparency,
                  child: LeaderboardRankAvatar(
                    fileId: entry.photoFileId,
                    initial: initial,
                    xp: xp,
                    rankLabel: entry.rankLabel,
                    surfaceColor: cardBg,
                    size: 68,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  publicName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              LeaderboardXpChip(
                points: entry.points,
                accent: accent,
                background: chipBg,
                textColor: mutedColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fixed row for the signed-in player, with the gap to the place above.
class LeaderboardMineBar extends StatelessWidget {
  const LeaderboardMineBar({
    super.key,
    required this.entry,
    required this.entries,
    required this.initial,
    this.onTap,
  });

  final LeaderboardEntry entry;
  final List<LeaderboardEntry> entries;
  final String initial;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final standing = leaderboardStanding(entry, entries);
    final xp = 'leaderboard_xp_value'.trParams({
      'count': formatLeaderboardXp(entry.points),
    });
    final radius = BorderRadius.circular(AppSpacing.radiusXl);

    return Semantics(
      button: true,
      label: entry.label,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: radius,
          border: Border.all(
            color: AppColors.primary.withValues(alpha: isDark ? 0.7 : 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap ?? () => openLeaderboardProfile(entry),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentFill(AppColors.primary, isDark),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Text(
                      entry.rank > 0 ? '#${entry.rank}' : '—',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  LeaderboardRankAvatar(
                    fileId: entry.photoFileId,
                    initial: initial,
                    xp: entry.displayXp,
                    rankLabel: entry.rankLabel,
                    size: 44,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkText
                                : AppColors.lightText,
                          ),
                        ),
                        if (standing != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            standing,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        xp,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      if (onTap != null)
                        const Icon(
                          Icons.arrow_upward_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How the signed-in player compares with the place above them.
String? leaderboardStanding(
  LeaderboardEntry me,
  List<LeaderboardEntry> entries,
) {
  if (me.rank <= 0) return null;
  if (me.rank == 1) return 'leaderboard_standing_first'.tr;
  final gap = leaderboardGapXp(
    rank: me.rank,
    points: me.points,
    entries: entries,
  );
  if (gap == null) return leaderboardRankTitle(me.rankLabel);
  if (gap == 0) return 'leaderboard_standing_tied'.tr;

  final testsNeeded = (gap / 50).ceil().clamp(1, 99);
  return 'leaderboard_standing_gap_nudge'.trParams({
    'xp': formatLeaderboardXp(gap),
    'tests': '$testsNeeded',
    'rank': '${me.rank - 1}',
  });
}
