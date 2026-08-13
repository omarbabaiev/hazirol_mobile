import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

class ResultQuestionTimes extends StatelessWidget {
  final List<QuestionResultStat> questionStats;

  const ResultQuestionTimes({super.key, required this.questionStats});

  @override
  Widget build(BuildContext context) {
    if (questionStats.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'test_result_question_times_title'.tr,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...questionStats.map((stat) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _QuestionTimeTile(stat: stat),
          );
        }),
      ],
    );
  }
}

class _QuestionTimeTile extends StatelessWidget {
  final QuestionResultStat stat;

  const _QuestionTimeTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = !stat.wasAnswered
        ? AppColors.lightTextSecondary
        : stat.isCorrect
            ? AppColors.primary
            : AppColors.error;
    final statusIcon = !stat.wasAnswered
        ? Icons.radio_button_unchecked_rounded
        : stat.isCorrect
            ? AppIcons.check
            : AppIcons.cancel;

    return SoftCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      color: stat.wasFlagged
          ? AppColors.sand.withValues(alpha: isDark ? 0.42 : 0.88)
          : null,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${stat.questionNumber}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'test_result_question_time_item'.trParams({
                'number': '${stat.questionNumber}',
                'seconds': '${stat.durationSeconds}',
              }),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          if (stat.wasFlagged) ...[
            Icon(
              AppIcons.flag,
              size: 16,
              color: AppColors.secondary.withValues(alpha: 0.9),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Icon(statusIcon, size: 18, color: statusColor),
        ],
      ),
    );
  }
}
