import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';

class ResultScoreCard extends StatelessWidget {
  final int scorePercent;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final int totalQuestions;

  const ResultScoreCard({
    super.key,
    required this.scorePercent,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = _ResultTier.fromScore(scorePercent);
    final progress = (scorePercent / 100).clamp(0.0, 1.0);
    final muted = AppColors.textSecondary(isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentFill(tier.ringColor, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(tier.icon, color: tier.ringColor, size: 24),
          ),
          const SizedBox(height: AppSpacing.lg),
          TweenAnimationBuilder<double>(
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
          const SizedBox(height: AppSpacing.md),
          Text(
            tier.messageKey.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: muted,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
          ),
          if (totalQuestions > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            _AnswerBreakdownBar(
              correctCount: correctCount,
              wrongCount: wrongCount,
              unansweredCount: unansweredCount,
            ),
          ],
        ],
      ),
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
