import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

class ResultStatsGrid extends StatelessWidget {
  final int correctCount;
  final int wrongCount;
  final String durationLabel;
  final int totalQuestions;
  final int unansweredCount;

  const ResultStatsGrid({
    super.key,
    required this.correctCount,
    required this.wrongCount,
    required this.durationLabel,
    required this.totalQuestions,
    this.unansweredCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'test_result_stats_title'.tr,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _ResultStatChip(
                icon: AppIcons.check,
                label: 'test_result_correct'.tr,
                value: '$correctCount',
                color: AppColors.sage,
                iconColor: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ResultStatChip(
                icon: AppIcons.cancel,
                label: 'test_result_wrong'.tr,
                value: '$wrongCount',
                color: AppColors.rose,
                iconColor: AppColors.error,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ResultStatChip(
                icon: AppIcons.help,
                label: 'test_result_unanswered'.tr,
                value: '$unansweredCount',
                color: AppColors.peach,
                iconColor: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _ResultStatChip(
                icon: AppIcons.timer,
                label: 'test_result_duration'.tr,
                value: durationLabel,
                color: AppColors.sky,
                iconColor: AppColors.skyDark,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ResultStatChip(
                icon: AppIcons.quiz,
                label: 'test_result_total'.tr,
                value: '$totalQuestions',
                color: AppColors.sand,
                iconColor: AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ResultStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color iconColor;

  const _ResultStatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.4 : 0.88),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: (isDark ? AppColors.darkSurface : Colors.white)
                  .withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.lightTextSecondary,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
