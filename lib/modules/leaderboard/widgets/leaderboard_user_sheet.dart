import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_screen_background.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_hero.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_public_mock.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_stats_card.dart';

void openLeaderboardProfile(LeaderboardEntry entry) {
  HapticHelper.selection();
  if (entry.isCurrentUser && Get.isRegistered<MainController>()) {
    Get.find<MainController>().goToProfile();
    return;
  }
  Get.toNamed(AppRoutes.leaderboardProfile, arguments: entry);
}

class LeaderboardProfileView extends StatelessWidget {
  const LeaderboardProfileView({super.key});

  LeaderboardEntry get entry => Get.arguments is LeaderboardEntry
      ? Get.arguments as LeaderboardEntry
      : const LeaderboardEntry(rank: 0, name: '', points: 0);

  @override
  Widget build(BuildContext context) {
    final mock = LeaderboardPublicMock.fromEntry(entry);

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '@${mock.username}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          leading: AppBackButton(onPressed: Get.back),
        ),
        body: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          children: [
            _PublicProfileHeader(entry: entry, mock: mock),
          ],
        ),
      ),
    );
  }
}

class _PublicProfileHeader extends StatelessWidget {
  const _PublicProfileHeader({required this.entry, required this.mock});

  final LeaderboardEntry entry;
  final LeaderboardPublicMock mock;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageWash = isDark ? const Color(0xFF0E1620) : const Color(0xFFE8F1F7);
    final muted = AppColors.textSecondary(isDark);
    final colors = rankTierColors(mock.tier);
    final trimmed = entry.label.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Hero(
              tag: leaderboardAvatarHeroTag(entry),
              child: Material(
                type: MaterialType.transparency,
                child: LeaderboardRankAvatar(
                  fileId: entry.photoFileId,
                  initial: initial,
                  xp: entry.displayXp,
                  rankLabel: entry.rankLabel,
                  rankTier: mock.tier,
                  rankDivision: mock.division,
                  surfaceColor: pageWash,
                  size: 116,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _PublicInstagramStats(
                rating: entry.rank > 0 ? '#${entry.rank}' : '—',
                xp: '${entry.displayXp}',
                rank: _shortTier(mock.tier),
                rankAccent: colors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        _PublicRankXpCard(
          title: mock.rankTitle,
          xp: entry.displayXp,
          nextXp: mock.nextXp,
          progress: mock.rankProgress,
          accent: colors.accent,
          deep: colors.deep,
        ),
        if (entry.rank > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _periodLine(entry.rank),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ],
    );
  }

  String _periodLine(int rank) {
    final period = Get.isRegistered<LeaderboardController>()
        ? Get.find<LeaderboardController>().selectedPeriod.value
        : null;
    final label = switch (period) {
      LeaderboardRange.week => 'leaderboard_week'.tr,
      LeaderboardRange.month => 'leaderboard_month'.tr,
      LeaderboardRange.allTime || null => 'leaderboard_overall'.tr,
    };
    return '#$rank · $label';
  }

  String _shortTier(String tier) => switch (tier.toUpperCase()) {
        'SILVER' => 'home_rank_silver'.tr,
        'GOLD' => 'home_rank_gold'.tr,
        'PLATINUM' => 'home_rank_platinum'.tr,
        'DIAMOND' => 'home_rank_diamond'.tr,
        _ => 'home_rank_bronze'.tr,
      };
}

class _PublicInstagramStats extends StatelessWidget {
  const _PublicInstagramStats({
    required this.rating,
    required this.xp,
    required this.rank,
    required this.rankAccent,
  });

  final String rating;
  final String xp;
  final String rank;
  final Color rankAccent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InstaStat(
            icon: AppIcons.cup,
            iconColor: const Color(0xFFF0C14B),
            value: rating,
            label: 'profile_card_rating'.tr,
          ),
        ),
        Expanded(
          child: _InstaStat(
            icon: AppIcons.flash,
            iconColor: const Color(0xFFF0C14B),
            value: xp,
            label: 'profile_stat_xp'.tr,
          ),
        ),
        Expanded(
          child: _InstaStat(
            icon: AppIcons.diamond,
            iconColor: rankAccent,
            value: rank,
            label: 'leaderboard_detail_rank_label'.tr,
          ),
        ),
      ],
    );
  }
}

class _InstaStat extends StatelessWidget {
  const _InstaStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    return Column(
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
  }
}

/// Read-only rank / XP strip — no manage chevron or navigation.
class _PublicRankXpCard extends StatelessWidget {
  const _PublicRankXpCard({
    required this.title,
    required this.xp,
    required this.nextXp,
    required this.progress,
    required this.accent,
    required this.deep,
  });

  final String title;
  final int xp;
  final int? nextXp;
  final double progress;
  final Color accent;
  final Color deep;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: profileTileDecoration(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.14),
                ),
                alignment: Alignment.center,
                child: Icon(AppIcons.medal, size: 20, color: deep),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: deep,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                nextXp == null
                    ? 'home_rank_xp'.trParams({'xp': '$xp'})
                    : 'profile_xp_fraction'.trParams({
                        'current': '$xp',
                        'next': '$nextXp',
                      }),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE6EEF4),
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [accent, deep]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
