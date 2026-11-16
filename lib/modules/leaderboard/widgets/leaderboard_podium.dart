import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_hero.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';

class LeaderboardPodium extends StatelessWidget {
  final List<LeaderboardEntry> topThree;
  final String Function(String name) initialFor;
  final Key? currentUserKey;
  final bool highlightCurrentUser;

  const LeaderboardPodium({
    super.key,
    required this.topThree,
    required this.initialFor,
    this.currentUserKey,
    this.highlightCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    if (topThree.length == 1) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 156),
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
        if (second != null) const SizedBox(width: AppSpacing.sm),
        Expanded(child: _card(first, featured: true)),
        if (third != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: _card(third)),
        ],
      ],
    );
  }

  Widget _card(LeaderboardEntry entry, {bool featured = false}) {
    final accent = switch (entry.rank) {
      1 => AppColors.secondary,
      2 => AppColors.skyDark,
      _ => rankTierPalette('BRONZE').accent,
    };
    final card = _PodiumCard(
      entry: entry,
      initial: initialFor(entry.label),
      accent: accent,
      featured: featured,
      highlighted: entry.isCurrentUser && highlightCurrentUser,
    );
    if (entry.isCurrentUser && currentUserKey != null) {
      return KeyedSubtree(key: currentUserKey, child: card);
    }
    return card;
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.entry,
    required this.initial,
    required this.accent,
    this.featured = false,
    this.highlighted = false,
  });

  final LeaderboardEntry entry;
  final String initial;
  final Color accent;
  final bool featured;
  final bool highlighted;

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
    final border = highlighted ? AppColors.primary : AppColors.border(isDark);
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
                    spreadRadius: 0,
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
          padding: EdgeInsets.fromLTRB(
            AppSpacing.sm,
            featured ? AppSpacing.md : AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          onTap: () => openLeaderboardProfile(entry),
          child: Column(
            children: [
              Text(
                '${entry.rank}',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: accent,
                  height: 1,
                  letterSpacing: -0.5,
                  fontSize: featured ? 24 : 20,
                ),
              ),
              SizedBox(height: featured ? AppSpacing.md : AppSpacing.sm),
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
                    size: featured ? 92 : 82,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                publicName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LeaderboardXpChip(
                points: entry.points,
                accent: accent,
                background: chipBg,
                textColor: titleColor,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
