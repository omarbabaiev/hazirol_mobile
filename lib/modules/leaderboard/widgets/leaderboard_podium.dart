import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';

class LeaderboardPodium extends StatelessWidget {
  final List<LeaderboardEntry> topThree;
  final String Function(String name) initialFor;

  const LeaderboardPodium({
    super.key,
    required this.topThree,
    required this.initialFor,
  });

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    if (topThree.length == 1) {
      return Center(
        child: SizedBox(
          width: 156,
          child: _card(topThree.first, featured: true),
        ),
      );
    }

    final second = topThree.length > 1 ? topThree[1] : null;
    final first = topThree.first;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (second != null) Expanded(child: _card(second)),
        if (second != null) const SizedBox(width: 8),
        Expanded(child: _card(first, featured: true)),
        if (third != null) ...[
          const SizedBox(width: 8),
          Expanded(child: _card(third)),
        ],
      ],
    );
  }

  Widget _card(LeaderboardEntry entry, {bool featured = false}) {
    final accent = switch (entry.rank) {
      1 => AppColors.secondary,
      2 => AppColors.skyDark,
      _ => AppColors.peach,
    };
    return _PodiumCard(
      entry: entry,
      initial: initialFor(entry.label),
      accent: accent,
      featured: featured,
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.entry,
    required this.initial,
    required this.accent,
    this.featured = false,
  });

  final LeaderboardEntry entry;
  final String initial;
  final Color accent;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final xp = entry.displayXp;
    final publicName = entry.label;

    final cardBg = featured
        ? AppColors.accentFillStrong(accent, isDark)
        : AppColors.accentFill(accent, isDark);
    final chipBg = AppColors.accentChip(accent, isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = AppColors.textSecondary(isDark);

    return PremiumCard(
      color: cardBg,
      showShadow: false,
      borderRadius: BorderRadius.circular(20),
      padding: EdgeInsets.fromLTRB(10, featured ? 14 : 12, 10, 12),
      onTap: () => openLeaderboardProfile(entry),
      child: Column(
        children: [
          Text(
            '${entry.rank}',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: accent,
              height: 1,
              letterSpacing: -0.5,
              fontSize: featured ? 28 : 22,
            ),
          ),
          SizedBox(height: featured ? 10 : 8),
          LeaderboardRankAvatar(
            fileId: entry.photoFileId,
            initial: initial,
            xp: xp,
            rankLabel: entry.rankLabel,
            surfaceColor: cardBg,
            size: featured ? 58 : 50,
          ),
          const SizedBox(height: 8),
          Text(
            publicName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: titleColor,
              fontSize: 12,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          LeaderboardXpChip(
            points: entry.points,
            accent: accent,
            background: chipBg,
            textColor: mutedColor,
            expand: true,
          ),
        ],
      ),
    );
  }
}
