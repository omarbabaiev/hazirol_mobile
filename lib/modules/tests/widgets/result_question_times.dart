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
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (var i = 0; i < questionStats.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: AppSpacing.md,
                    endIndent: AppSpacing.md,
                    color: AppColors.border(
                      Theme.of(context).brightness == Brightness.dark,
                    ),
                  ),
                _QuestionTimeTile(stat: questionStats[i]),
              ],
            ],
          ),
        ),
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
    final muted = AppColors.textSecondary(isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;

    final Color statusColor;
    final IconData? statusIcon;
    if (!stat.wasAnswered) {
      statusColor = muted;
      statusIcon = null;
    } else if (stat.isCorrect) {
      statusColor = AppColors.primary;
      statusIcon = AppIcons.check;
    } else {
      statusColor = AppColors.error;
      statusIcon = AppIcons.cancel;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accentFill(statusColor, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Text(
              '${stat.questionNumber}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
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
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
            ),
          ),
          if (stat.wasFlagged) ...[
            const Icon(
              AppIcons.flag,
              size: 16,
              color: AppColors.secondary,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          if (statusIcon != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Icon(statusIcon, size: 18, color: statusColor),
          ],
        ],
      ),
    );
  }
}
