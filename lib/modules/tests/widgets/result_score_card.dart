import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/core/widgets/milli_ornament.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';

/// Consolidated, ergonomic hero score card for test results.
/// Unifies the score ring, star rating, motivational tier, breakdown bar,
/// and 2x2 micro-metrics grid into a single cohesive performance hub.
class ResultScoreCard extends StatelessWidget {
  final int scorePercent;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final int totalQuestions;
  final String? durationLabel;
  final int earnedXp;
  final String? rankLabel;
  final int earnedStars;
  final bool isNewStarRecord;
  final bool countsTowardProgress;
  final bool fromHistory;

  const ResultScoreCard({
    super.key,
    required this.scorePercent,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.totalQuestions,
    this.durationLabel,
    this.earnedXp = 0,
    this.rankLabel,
    this.earnedStars = 0,
    this.isNewStarRecord = false,
    this.countsTowardProgress = true,
    this.fromHistory = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = _ResultTier.fromScore(scorePercent);
    final progress = (scorePercent / 100).clamp(0.0, 1.0);
    final muted = AppColors.textSecondary(isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final showStars = countsTowardProgress && earnedStars > 0;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -14,
            right: -10,
            child: ButaWatermark(
              color: tier.ringColor,
              opacity: isDark ? 0.09 : 0.06,
              size: 140,
              alignment: Alignment.topRight,
            ),
          ),
          Column(
            children: [
              // Header: Tier icon + optional record badge
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentFill(tier.ringColor, isDark),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(tier.icon, color: tier.ringColor, size: 24),
              ),
              if (isNewStarRecord) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        AppIcons.starFilled,
                        size: 14,
                        color: AppColors.secondaryDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'result_stars_record_badge'.tr,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.secondaryDark,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Hero Animated Circular Score Ring
          RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return SizedBox(
                  width: 140,
                  height: 140,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: 1,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          color: isDark
                              ? AppColors.darkInput
                              : AppColors.lightInput,
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.transparent,
                          color: tier.ringColor,
                        ),
                      ),
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: scorePercent),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedScore, _) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$animatedScore%',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                      letterSpacing: -0.5,
                                    ),
                              ),
                              Text(
                                'test_result_score'.tr,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Star Rating Row (if applicable)
          if (showStars) ...[
            const SizedBox(height: AppSpacing.sm),
            _AnimatedStarsRow(filled: earnedStars),
          ],

          const SizedBox(height: AppSpacing.sm),
          // Motivational tier text
          Text(
            tier.messageKey.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: muted,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
          ),

          // Breakdown bar (Düzgün, Səhv, Boş)
          if (totalQuestions > 0) ...[
            const SizedBox(height: AppSpacing.md),
            _AnswerBreakdownBar(
              correctCount: correctCount,
              wrongCount: wrongCount,
              unansweredCount: unansweredCount,
            ),
          ],

          // 2x2 Bento Micro-Metrics Grid
          const SizedBox(height: AppSpacing.lg),
          _ResultMetricsGrid(
            correctCount: correctCount,
            wrongCount: wrongCount,
            durationLabel: durationLabel,
            totalQuestions: totalQuestions,
            earnedXp: earnedXp,
            rankLabel: rankLabel,
            countsTowardProgress: countsTowardProgress,
            isDark: isDark,
          ),
        ],
      ),
    ],
  ),
);
  }
}

class _AnimatedStarsRow extends StatelessWidget {
  final int filled;

  const _AnimatedStarsRow({required this.filled});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final offColor = AppColors.textSecondary(isDark).withValues(alpha: 0.28);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(QuizStars.max, (index) {
        final isOn = index < filled;
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1.0),
          duration: Duration(milliseconds: 300 + index * 100),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: isOn ? scale : 1.0,
              child: child,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              isOn ? AppIcons.starFilled : AppIcons.star,
              size: 26,
              color: isOn ? AppColors.secondary : offColor,
            ),
          ),
        );
      }),
    );
  }
}

class _AnswerBreakdownBar extends StatelessWidget {
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;

  const _AnswerBreakdownBar({
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    final correctFlex = correctCount > 0 ? correctCount : 0;
    final wrongFlex = wrongCount > 0 ? wrongCount : 0;
    final blankFlex = unansweredCount > 0 ? unansweredCount : 0;
    final hasAny = correctFlex + wrongFlex + blankFlex > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            _LegendItem(
              color: AppColors.successColor(isDark),
              label: '${'test_result_correct'.tr} $correctCount',
              muted: muted,
            ),
            _LegendItem(
              color: AppColors.error,
              label: '${'test_result_wrong'.tr} $wrongCount',
              muted: muted,
            ),
            _LegendItem(
              color: AppColors.secondary,
              label: '${'test_result_unanswered'.tr} $unansweredCount',
              muted: muted,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                if (correctFlex > 0)
                  Expanded(
                    flex: correctFlex,
                    child: ColoredBox(color: AppColors.successColor(isDark)),
                  ),
                if (wrongFlex > 0)
                  Expanded(
                    flex: wrongFlex,
                    child: const ColoredBox(color: AppColors.error),
                  ),
                if (blankFlex > 0)
                  Expanded(
                    flex: blankFlex,
                    child: const ColoredBox(color: AppColors.secondary),
                  ),
                if (!hasAny)
                  Expanded(
                    child: ColoredBox(
                      color:
                          isDark ? AppColors.darkInput : AppColors.lightInput,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.muted,
  });

  final Color color;
  final String label;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: muted,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _ResultMetricsGrid extends StatelessWidget {
  final int correctCount;
  final int wrongCount;
  final String? durationLabel;
  final int totalQuestions;
  final int earnedXp;
  final String? rankLabel;
  final bool countsTowardProgress;
  final bool isDark;

  const _ResultMetricsGrid({
    required this.correctCount,
    required this.wrongCount,
    required this.durationLabel,
    required this.totalQuestions,
    required this.earnedXp,
    required this.rankLabel,
    required this.countsTowardProgress,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final showXp = countsTowardProgress && earnedXp > 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCell(
                icon: AppIcons.check,
                color: AppColors.successColor(isDark),
                title: '$correctCount',
                subtitle: 'test_result_correct'.tr,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCell(
                icon: AppIcons.close,
                color: AppColors.error,
                title: '$wrongCount',
                subtitle: 'test_result_wrong'.tr,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _MetricCell(
                icon: AppIcons.timer,
                color: AppColors.skyDark,
                title: durationLabel ?? '--',
                subtitle: 'test_result_duration'.tr,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: showXp
                  ? _MetricCell(
                      icon: AppIcons.flash,
                      color: AppColors.primary,
                      title: '+$earnedXp XP',
                      subtitle: rankLabel ?? 'result_xp_earned'.trParams({'xp': '$earnedXp'}),
                      isDark: isDark,
                    )
                  : _MetricCell(
                      icon: AppIcons.quiz,
                      color: AppColors.primaryDark,
                      title: '$totalQuestions',
                      subtitle: 'test_result_total'.tr,
                      isDark: isDark,
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool isDark;

  const _MetricCell({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final muted = AppColors.textSecondary(isDark);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: AppColors.border(isDark),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.accentFill(color, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        height: 1.1,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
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

class _ResultTier {
  final Color ringColor;
  final IconData icon;
  final String messageKey;

  const _ResultTier({
    required this.ringColor,
    required this.icon,
    required this.messageKey,
  });

  factory _ResultTier.fromScore(int score) {
    if (score >= 80) {
      return const _ResultTier(
        ringColor: AppColors.primary,
        icon: AppIcons.cup,
        messageKey: 'test_result_great',
      );
    }
    if (score >= 50) {
      return const _ResultTier(
        ringColor: AppColors.skyDark,
        icon: AppIcons.trendUp,
        messageKey: 'test_result_good',
      );
    }
    return const _ResultTier(
      ringColor: AppColors.secondary,
      icon: AppIcons.activity,
      messageKey: 'test_result_keep_going',
    );
  }
}
