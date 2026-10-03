import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';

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
    if (topThree.length < 3) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _PodiumCard(
            entry: topThree[1],
            initial: initialFor(topThree[1].name),
            accent: AppColors.skyDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PodiumCard(
            entry: topThree[0],
            initial: initialFor(topThree[0].name),
            accent: AppColors.secondary,
            featured: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PodiumCard(
            entry: topThree[2],
            initial: initialFor(topThree[2].name),
            accent: AppColors.peach,
          ),
        ),
      ],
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
          RemoteAvatar(
            fileId: entry.photoFileId,
            initial: initial,
            xp: xp,
            size: featured ? 58 : 50,
            showProgressRing: false,
          ),
          const SizedBox(height: 8),
          Text(
            entry.isCurrentUser ? 'you'.tr : entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: chipBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(AppIcons.flash, size: 13, color: accent),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    '${entry.points}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: mutedColor,
                    ),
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
