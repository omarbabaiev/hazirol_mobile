import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/theme/rank_frame_asset.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/rank_metal_frame.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_rank_avatar.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class _RankStop {
  const _RankStop({required this.tier, required this.labelKey});

  final String tier;
  final String labelKey;
}

const _stops = <_RankStop>[
  _RankStop(tier: 'BRONZE', labelKey: 'home_rank_bronze'),
  _RankStop(tier: 'SILVER', labelKey: 'home_rank_silver'),
  _RankStop(tier: 'GOLD', labelKey: 'home_rank_gold'),
  _RankStop(tier: 'PLATINUM', labelKey: 'home_rank_platinum'),
  _RankStop(tier: 'DIAMOND', labelKey: 'home_rank_diamond'),
];

/// Climb from bronze to diamond. Current rank comes from the backend profile.
class RankMapView extends StatelessWidget {
  const RankMapView({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = Get.find<UserProgressService>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('rank_map_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        progress.progress.value;
        final profile = progress.profile.value;
        final xp = profile?.totalXp ?? progress.energyPoints;
        final band = XpLevel.bandFor(xp);
        final tier = resolvedRankTier(
          remoteTier: profile?.rankTier ?? '',
          xp: xp,
        ).toUpperCase();
        final current = _stops.indexWhere((s) => s.tier == tier);
        final index = current < 0 ? 0 : current;
        final division = _divisionOf(
          rankLabel: profile?.rankLabel ?? '',
          rankDivision: profile?.rankDivision ?? 0,
          ladderDivision: band.division,
          diamond: tier == 'DIAMOND',
        );
        final metal = XpLevel.metalLabelKey(band.tier).tr;
        final ladderLabel =
            band.roman.isEmpty ? metal : '$metal ${band.roman}';
        final label = (profile?.rankLabel.isNotEmpty ?? false)
            ? leaderboardRankTitle(profile!.rankLabel) ?? profile.rankLabel
            : ladderLabel;
        final next = profile?.nextThreshold ?? band.nextMinXp;
        final atMax = next == null;
        final left = atMax ? 0 : XpLevel.xpToNextRank(xp);
        final fraction = atMax ? 1.0 : XpLevel.progress(xp);
        final avatar = Get.find<AvatarService>();
        final photoId = avatar.myPhotoFileId;
        final name = Get.find<AuthService>().currentUser?.name.trim() ?? '';
        final initial = name.isEmpty ? '?' : name[0].toUpperCase();
        final rankLabel = profile?.rankLabel;

        return ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xxl,
          ),
          children: [
            _CurrentRankCard(
              label: label,
              tier: tier,
              rankLabel: rankLabel,
              rankDivision: division,
              photoId: photoId,
              initial: initial,
              xp: xp,
              next: next,
              xpLeft: left,
              progress: fraction,
              atMax: atMax,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < _stops.length; i++) ...[
              _TierCard(
                stop: _stops[i],
                tierIndex: i,
                currentTier: index,
                currentDivision: division,
                photoId: photoId,
                initial: initial,
                xp: xp,
                rankLabel: rankLabel,
              ),
              if (i < _stops.length - 1) const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      }),
    );
  }
}

int _divisionOf({
  required String rankLabel,
  required int rankDivision,
  required int ladderDivision,
  required bool diamond,
}) {
  if (diamond) return 0;
  final mark = RankMark.parse(rankLabel);
  switch (mark?.roman) {
    case 'II':
      return 2;
    case 'III':
      return 3;
    case 'I':
      return 1;
  }
  if (rankDivision >= 1 && rankDivision <= 3) return rankDivision;
  if (ladderDivision >= 1 && ladderDivision <= 3) return ladderDivision;
  return 1;
}

RankBand? _bandFor({required String tier, required int division}) {
  for (final band in XpLevel.bands) {
    if (band.tier != tier) continue;
    if (tier == 'DIAMOND' || band.division == division) return band;
  }
  return null;
}

String _xpRangeLabel(RankBand band) {
  final min = band.minXp;
  final max = band.maxXp;
  if (max == null) return '$min+';
  return '$min – $max';
}

String _roman(int division) => switch (division) {
      2 => 'II',
      3 => 'III',
      0 => '',
      _ => 'I',
    };

class _CurrentRankCard extends StatelessWidget {
  const _CurrentRankCard({
    required this.label,
    required this.tier,
    required this.rankLabel,
    required this.rankDivision,
    required this.photoId,
    required this.initial,
    required this.xp,
    required this.next,
    required this.xpLeft,
    required this.progress,
    required this.atMax,
  });

  final String label;
  final String tier;
  final String? rankLabel;
  final int rankDivision;
  final String? photoId;
  final String initial;
  final int xp;
  final int? next;
  final int xpLeft;
  final double progress;
  final bool atMax;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final colors = rankTierPalette(tier);
    final percent = (progress.clamp(0.0, 1.0) * 100).round();

    return PremiumCard(
      showShadow: false,
      color: AppColors.accentFill(colors.accent, isDark),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        children: [
          LeaderboardRankAvatar(
            fileId: photoId,
            initial: initial,
            xp: xp,
            rankLabel: rankLabel,
            rankTier: tier,
            rankDivision: rankDivision,
            size: 104,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: isDark ? AppColors.darkText : colors.deep,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: isDark ? AppColors.darkInput : AppColors.lightInput,
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.clamp(0.0, 1.0),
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
              Expanded(
                child: Text(
                  atMax
                      ? 'profile_rank_max'.tr
                      : 'profile_xp_to_next'.trParams({'xp': '$xpLeft'}),
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                atMax
                    ? 'stats_xp_total'.trParams({'xp': '$xp'})
                    : 'stats_xp_progress'.trParams({
                        'current': '$xp',
                        'total': '$next',
                      }),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.deep,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.deep,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _NodeState { passed, current, locked }

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.stop,
    required this.tierIndex,
    required this.currentTier,
    required this.currentDivision,
    required this.photoId,
    required this.initial,
    required this.xp,
    required this.rankLabel,
  });

  final _RankStop stop;
  final int tierIndex;
  final int currentTier;
  final int currentDivision;
  final String? photoId;
  final String initial;
  final int xp;
  final String? rankLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final colors = rankTierPalette(stop.tier);
    final diamond = stop.tier == 'DIAMOND';
    final divisions = diamond ? const [0] : const [1, 2, 3];
    final tierPassed = tierIndex < currentTier;
    final tierLocked = tierIndex > currentTier;
    final here = tierIndex == currentTier;

    return PremiumCard(
      showShadow: false,
      color: here
          ? AppColors.accentFill(colors.accent, isDark)
          : AppColors.surface(isDark),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            stop.labelKey.tr,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: tierLocked
                  ? AppColors.textSecondary(isDark)
                  : (isDark ? AppColors.darkText : colors.deep),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final division in divisions)
                _FrameStep(
                  tier: stop.tier,
                  division: division,
                  photoId: photoId,
                  initial: initial,
                  xp: xp,
                  rankLabel: rankLabel,
                  state: _state(
                    diamond: diamond,
                    division: division,
                    tierPassed: tierPassed,
                    tierLocked: tierLocked,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  _NodeState _state({
    required bool diamond,
    required int division,
    required bool tierPassed,
    required bool tierLocked,
  }) {
    if (tierPassed) return _NodeState.passed;
    if (tierLocked) return _NodeState.locked;
    if (diamond || division == currentDivision) return _NodeState.current;
    if (division < currentDivision) return _NodeState.passed;
    return _NodeState.locked;
  }
}

class _FrameStep extends StatelessWidget {
  const _FrameStep({
    required this.tier,
    required this.division,
    required this.state,
    required this.photoId,
    required this.initial,
    required this.xp,
    required this.rankLabel,
  });

  final String tier;
  final int division;
  final _NodeState state;
  final String? photoId;
  final String initial;
  final int xp;
  final String? rankLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = state == _NodeState.current;
    final locked = state == _NodeState.locked;
    final style = RankFrameStyle(
      tier: tier,
      division: division,
      roman: _roman(division),
      crystal: tier == 'DIAMOND',
    );
    final size = current ? 78.0 : 64.0;

    final frame = current
        ? LeaderboardRankAvatar(
            fileId: photoId,
            initial: initial,
            xp: xp,
            rankLabel: rankLabel,
            rankTier: tier,
            rankDivision: division,
            size: size,
          )
        : RankMetalFrame(style: style, size: size);

    final band = _bandFor(tier: tier, division: division);
    final range = band == null ? '' : _xpRangeLabel(band);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: locked ? 0.34 : 1,
                child: frame,
              ),
              if (locked)
                Icon(
                  AppIcons.lock,
                  size: size * 0.28,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.lightText.withValues(alpha: 0.72),
                ),
            ],
          ),
        ),
        if (range.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            range,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary(isDark),
                  fontSize: 10,
                ),
          ),
        ],
      ],
    );
  }
}
