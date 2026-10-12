import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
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
        horizontal: expand ? 6 : 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.flash, size: expand ? 13 : 14, color: accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    fontSize: expand ? 10 : 12,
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

  const LeaderboardListItem({
    super.key,
    required this.entry,
    required this.initial,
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

    return PremiumCard(
      color: cardBg,
      showShadow: false,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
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
          const SizedBox(width: 8),
          LeaderboardRankAvatar(
            fileId: entry.photoFileId,
            initial: initial,
            xp: xp,
            rankLabel: entry.rankLabel,
            surfaceColor: cardBg,
            size: 48,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              publicName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: titleColor,
                letterSpacing: -0.3,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          LeaderboardXpChip(
            points: entry.points,
            accent: accent,
            background: chipBg,
            textColor: mutedColor,
          ),
        ],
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
  });

  final LeaderboardEntry entry;
  final List<LeaderboardEntry> entries;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final muted = AppColors.textSecondary(isDark);
    final standing = leaderboardStanding(entry, entries);
    final xp = 'leaderboard_xp_value'.trParams({
      'count': formatLeaderboardXp(entry.points),
    });

    return Material(
      color: AppColors.accentFillStrong(AppColors.primary, isDark),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openLeaderboardProfile(entry),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    entry.rank > 0 ? '#${entry.rank}' : '—',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      height: 1,
                    ),
                  ),
                ),
              ),
              LeaderboardRankAvatar(
                fileId: entry.photoFileId,
                initial: initial,
                xp: entry.displayXp,
                rankLabel: entry.rankLabel,
                size: 40,
              ),
              const SizedBox(width: 10),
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
                        fontSize: 14,
                      ),
                    ),
                    if (standing != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        standing,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                xp,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontSize: 13,
                ),
              ),
            ],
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
  return 'leaderboard_standing_gap'.trParams({
    'xp': formatLeaderboardXp(gap),
  });
}
