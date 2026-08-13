import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/widgets/level_avatar.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';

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

    return PremiumCard(
      color: cardBg,
      showShadow: false,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${entry.rank}',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: accent,
                height: 1,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          LevelAvatar(
            initial: initial,
            xp: xp,
            size: 48,
            showProgressRing: false,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isYou ? 'you'.tr : entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: titleColor,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: chipBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.flash, size: 14, color: accent),
                const SizedBox(width: 4),
                Text(
                  '${entry.points}',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: mutedColor,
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
