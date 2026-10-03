import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/profile/widgets/profile_rank_progress.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class _RankStop {
  const _RankStop({
    required this.tier,
    required this.labelKey,
    required this.icon,
  });

  final String tier;
  final String labelKey;
  final IconData icon;
}

const _stops = <_RankStop>[
  _RankStop(
    tier: 'BRONZE',
    labelKey: 'home_rank_bronze',
    icon: AppIcons.medal,
  ),
  _RankStop(
    tier: 'SILVER',
    labelKey: 'home_rank_silver',
    icon: AppIcons.award,
  ),
  _RankStop(
    tier: 'GOLD',
    labelKey: 'home_rank_gold',
    icon: AppIcons.crown,
  ),
  _RankStop(
    tier: 'PLATINUM',
    labelKey: 'home_rank_platinum',
    icon: AppIcons.ranking,
  ),
  _RankStop(
    tier: 'DIAMOND',
    labelKey: 'home_rank_diamond',
    icon: AppIcons.diamond,
  ),
];

/// Climb from bronze to diamond. Current rank comes from the backend profile.
class RankMapView extends StatelessWidget {
  const RankMapView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = Get.find<UserProgressService>();

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text('rank_map_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        progress.progress.value;
        final profile = progress.profile.value;
        final xp = profile?.totalXp ?? progress.energyPoints;
        final tier = resolvedRankTier(
          remoteTier: profile?.rankTier ?? '',
          xp: xp,
        );
        final current = _stops.indexWhere((s) => s.tier == tier.toUpperCase());
        final index = current < 0 ? 0 : current;
        final label = (profile?.rankLabel.isNotEmpty ?? false)
            ? profile!.rankLabel
            : _stops[index].labelKey.tr;
        final next = profile?.nextThreshold;
        final atMax = next == null;
        final gap = next == null ? 0 : next - xp;
        final left = gap < 0 ? 0 : gap;
        final fraction = next == null || next <= 0
            ? (xp > 0 ? 1.0 : 0.0)
            : (xp / next).clamp(0.0, 1.0);

        return ListView(
          physics: const BouncingScrollPhysics(),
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
              xp: xp,
              next: next,
              xpLeft: left,
              progress: fraction,
              atMax: atMax,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < _stops.length; i++) ...[
              _MapNode(
                stop: _stops[i],
                state: i < index
                    ? _NodeState.passed
                    : i == index
                        ? _NodeState.current
                        : _NodeState.locked,
                isNext: i == index + 1,
                alignEnd: i.isOdd,
              ),
              if (i < _stops.length - 1)
                _MapLink(filled: i < index, leanRight: i.isEven),
            ],
          ],
        );
      }),
    );
  }
}

class _CurrentRankCard extends StatelessWidget {
  const _CurrentRankCard({
    required this.label,
    required this.tier,
    required this.xp,
    required this.next,
    required this.xpLeft,
    required this.progress,
    required this.atMax,
  });

  final String label;
  final String tier;
  final int xp;
  final int? next;
  final int xpLeft;
  final double progress;
  final bool atMax;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final colors = rankTierColors(tier);
    final percent = (progress.clamp(0.0, 1.0) * 100).round();

    return PremiumCard(
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.accent, colors.deep],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.deep.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Icon(AppIcons.medal, color: Colors.white, size: 32),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'rank_map_here'.tr,
            style: textTheme.labelMedium?.copyWith(
              color: colors.deep,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: SizedBox(
              height: 12,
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
                    fontWeight: FontWeight.w700,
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

class _MapNode extends StatelessWidget {
  const _MapNode({
    required this.stop,
    required this.state,
    required this.isNext,
    required this.alignEnd,
  });

  final _RankStop stop;
  final _NodeState state;
  final bool isNext;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final colors = rankTierColors(stop.tier);
    final locked = state == _NodeState.locked;
    final current = state == _NodeState.current;
    final size = current ? 64.0 : 52.0;

    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: locked
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.accent, colors.deep],
              ),
        color: locked
            ? (isDark ? AppColors.darkInput : AppColors.lightInput)
            : null,
        shape: BoxShape.circle,
        border: current
            ? Border.all(color: colors.accent.withValues(alpha: 0.45), width: 4)
            : null,
        boxShadow: current
            ? [
                BoxShadow(
                  color: colors.deep.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        locked ? AppIcons.lock : stop.icon,
        color: locked ? AppColors.textSecondary(isDark) : Colors.white,
        size: current ? 26 : 22,
      ),
    );

    final copy = Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          stop.labelKey.tr,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: locked ? AppColors.textSecondary(isDark) : colors.deep,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          current
              ? 'rank_map_here'.tr
              : state == _NodeState.passed
                  ? 'rank_map_passed'.tr
                  : isNext
                      ? 'rank_map_next'.tr
                      : 'rank_map_locked'.tr,
          style: textTheme.labelMedium?.copyWith(
            color: current ? colors.deep : AppColors.textSecondary(isDark),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(
        left: alignEnd ? 48 : 0,
        right: alignEnd ? 0 : 48,
      ),
      child: Row(
        children: alignEnd
            ? [
                Expanded(child: copy),
                const SizedBox(width: AppSpacing.md),
                badge,
              ]
            : [
                badge,
                const SizedBox(width: AppSpacing.md),
                Expanded(child: copy),
              ],
      ),
    );
  }
}

class _MapLink extends StatelessWidget {
  const _MapLink({required this.filled, required this.leanRight});

  final bool filled;
  final bool leanRight;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 36,
      child: Align(
        alignment: leanRight ? const Alignment(-0.35, 0) : const Alignment(0.35, 0),
        child: Container(
          width: 3,
          height: 36,
          decoration: BoxDecoration(
            color: filled
                ? AppColors.primary.withValues(alpha: 0.7)
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}
