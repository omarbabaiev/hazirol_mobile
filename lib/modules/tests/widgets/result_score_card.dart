import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/dot_pattern_painter.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';

class ResultScoreCard extends StatefulWidget {
  final int scorePercent;
  final int correctCount;
  final int totalQuestions;
  final String topicTitle;

  const ResultScoreCard({
    super.key,
    required this.scorePercent,
    required this.correctCount,
    required this.totalQuestions,
    required this.topicTitle,
  });

  @override
  State<ResultScoreCard> createState() => _ResultScoreCardState();
}

class _ResultScoreCardState extends State<ResultScoreCard> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = _ResultTier.fromScore(widget.scorePercent);
    final progress = widget.scorePercent / 100;

    return SoftCard(
      color: tier.accentColor.withValues(alpha: isDark ? 0.42 : 0.88),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: DotPatternPainter(
                dotColor: (isDark ? Colors.white : AppColors.primary)
                    .withValues(alpha: 0.06),
              ),
            ),
          ),
          Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tier.iconBackground.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(tier.icon, color: tier.iconColor, size: 26),
              ),
              const SizedBox(height: AppSpacing.md),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return SizedBox(
                    width: 128,
                    height: 128,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 128,
                          height: 128,
                          child: CircularProgressIndicator(
                            value: value,
                            strokeWidth: 10,
                            strokeCap: StrokeCap.round,
                            backgroundColor: isDark
                                ? AppColors.darkSurface
                                : Colors.white.withValues(alpha: 0.85),
                            color: tier.ringColor,
                          ),
                        ),
                        TweenAnimationBuilder<int>(
                          tween: IntTween(
                            begin: 0,
                            end: widget.scorePercent,
                          ),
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
                                        color: AppColors.primary,
                                      ),
                                ),
                                Text(
                                  'test_result_score'.tr,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.lightTextSecondary,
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
                widget.topicTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tier.messageKey.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.lightTextSecondary,
                      height: 1.4,
                    ),
              ),
              if (widget.totalQuestions > 0) ...[
                const SizedBox(height: AppSpacing.lg),
                _AnswerBreakdownBar(
                  correctCount: widget.correctCount,
                  totalQuestions: widget.totalQuestions,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AnswerBreakdownBar extends StatelessWidget {
  final int correctCount;
  final int totalQuestions;

  const _AnswerBreakdownBar({
    required this.correctCount,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    final wrongCount = totalQuestions - correctCount;
    final correctFlex = correctCount == 0 ? 0 : correctCount;
    final wrongFlex = wrongCount == 0 ? 0 : wrongCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _LegendDot(color: AppColors.primary),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'test_result_correct'.tr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.lightTextSecondary,
                  ),
            ),
            const Spacer(),
            _LegendDot(color: AppColors.error),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'test_result_wrong'.tr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.lightTextSecondary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                if (correctFlex > 0)
                  Expanded(
                    flex: correctFlex,
                    child: Container(color: AppColors.primary),
                  ),
                if (wrongFlex > 0)
                  Expanded(
                    flex: wrongFlex,
                    child: Container(color: AppColors.error),
                  ),
                if (correctFlex == 0 && wrongFlex == 0)
                  Expanded(child: Container(color: AppColors.lightInput)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;

  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ResultTier {
  final Color accentColor;
  final Color ringColor;
  final Color iconBackground;
  final Color iconColor;
  final IconData icon;
  final String messageKey;

  const _ResultTier({
    required this.accentColor,
    required this.ringColor,
    required this.iconBackground,
    required this.iconColor,
    required this.icon,
    required this.messageKey,
  });

  factory _ResultTier.fromScore(int score) {
    if (score >= 80) {
      return const _ResultTier(
        accentColor: AppColors.sage,
        ringColor: AppColors.primary,
        iconBackground: AppColors.sage,
        iconColor: AppColors.primary,
        icon: AppIcons.cup,
        messageKey: 'test_result_great',
      );
    }
    if (score >= 50) {
      return const _ResultTier(
        accentColor: AppColors.sky,
        ringColor: AppColors.skyDark,
        iconBackground: AppColors.sky,
        iconColor: AppColors.skyDark,
        icon: AppIcons.trendUp,
        messageKey: 'test_result_good',
      );
    }
    return const _ResultTier(
      accentColor: AppColors.rose,
      ringColor: AppColors.secondary,
      iconBackground: AppColors.rose,
      iconColor: AppColors.secondary,
      icon: AppIcons.activity,
      messageKey: 'test_result_keep_going',
    );
  }
}
