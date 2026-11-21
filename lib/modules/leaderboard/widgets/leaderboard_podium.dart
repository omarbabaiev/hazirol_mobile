import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_hero.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_user_sheet.dart';

/// Olympic-style stepped pedestal podium for the top 3 players.
/// 1st place stands in the center (highest pedestal, crown badge),
/// flanked by 2nd place (silver, medium pedestal) and 3rd place (bronze, lower pedestal).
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
      2 => rankTierPalette('SILVER').accent,
      _ => rankTierPalette('BRONZE').accent,
    };
    final pedestalHeight = switch (entry.rank) {
      1 => 52.0,
      2 => 34.0,
      _ => 20.0,
    };
    final avatarSize = switch (entry.rank) {
      1 => 88.0,
      2 => 74.0,
      _ => 68.0,
    };

    final card = _PodiumCard(
      entry: entry,
      initial: initialFor(entry.label),
      accent: accent,
      featured: featured,
      pedestalHeight: pedestalHeight,
      avatarSize: avatarSize,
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
    this.pedestalHeight = 32.0,
    this.avatarSize = 74.0,
  });

  final LeaderboardEntry entry;
  final String initial;
  final Color accent;
  final bool featured;
  final bool highlighted;
  final double pedestalHeight;
  final double avatarSize;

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

    final isFirst = entry.rank == 1;

    return Semantics(
      button: true,
      label: publicName,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Player Card
          AnimatedContainer(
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
                  // Rank badge / Crown for #1
                  if (isFirst)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFDF00), Color(0xFFF0AD4E)],
                        ),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFDF00).withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.cup, size: 12, color: Color(0xFF4A3600)),
                          SizedBox(width: 3),
                          Text(
                            '1-ci',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF4A3600),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.accentChip(accent, isDark),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Text(
                        _rankSuffix(entry.rank),
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: accent,
                          fontSize: 10,
                        ),
                      ),
                    ),

                  const SizedBox(height: 2),

                  // Avatar with rank frame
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
                        size: avatarSize,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Player Name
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
                  const SizedBox(height: AppSpacing.xs + 2),

                  // XP Chip
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LeaderboardXpChip(
                      points: entry.points,
                      accent: accent,
                      background: chipBg,
                      textColor: titleColor,
                      expand: false,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xs),

          // Stepped Olympic Pedestal Base
          Container(
            height: pedestalHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: isDark ? 0.35 : 0.22),
                  accent.withValues(alpha: isDark ? 0.15 : 0.08),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusMd),
                bottom: Radius.circular(AppSpacing.radiusSm),
              ),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.4 : 0.3),
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                '${entry.rank}',
                style: TextStyle(
                  fontSize: isFirst ? 20 : 16,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _rankSuffix(int rank) {
  switch (rank) {
    case 1:
    case 2:
    case 5:
    case 7:
    case 8:
      return '$rank-ci';
    case 3:
    case 4:
      return '$rank-cü';
    case 6:
      return '$rank-cı';
    default:
      return '$rank-ci';
  }
}
