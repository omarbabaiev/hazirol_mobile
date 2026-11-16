import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Per-subject breakdown returned for general mock results.
class ResultSubjectScores extends StatelessWidget {
  const ResultSubjectScores({
    super.key,
    required this.scores,
    required this.subjectLabel,
  });

  final List<SubjectScore> scores;
  final String Function(String subjectId) subjectLabel;

  @override
  Widget build(BuildContext context) {
    if (scores.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'result_subject_scores_title'.tr,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final score in scores) ...[
            _ScoreRow(
              score: score,
              label: subjectLabel(score.subjectId),
              isDark: isDark,
            ),
            if (score != scores.last)
              Divider(color: AppColors.border(isDark).withValues(alpha: 0.7)),
          ],
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.score,
    required this.label,
    required this.isDark,
  });

  final SubjectScore score;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final pct = score.scorePct.round().clamp(0, 100);
    final color = pct >= 70
        ? AppColors.primary
        : pct >= 50
            ? AppColors.secondaryDark
            : AppColors.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 5,
                    color: color,
                    backgroundColor:
                        isDark ? AppColors.darkInput : AppColors.lightInput,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$pct%',
                style: TextStyle(fontWeight: FontWeight.w900, color: color),
              ),
              Text(
                '${score.correct}/${score.total}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
