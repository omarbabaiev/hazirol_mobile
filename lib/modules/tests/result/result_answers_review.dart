import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/core/widgets/remote_image.dart';
import 'package:hazirol_mobile/modules/saved/widgets/save_toggle_button.dart';

/// Per-question answer review from the finished attempt.
class ResultAnswersReview extends StatelessWidget {
  final List<ResultItem> items;
  final ValueChanged<ResultItem> onLockedExplanation;

  const ResultAnswersReview({
    super.key,
    required this.items,
    required this.onLockedExplanation,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = [...items]..sort((a, b) => a.position.compareTo(b.position));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'result_answers_title'.tr,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < sorted.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _AnswerTile(
            item: sorted[i],
            number: i + 1,
            onTap: () => _openDetails(sorted[i], i + 1),
          ),
        ],
      ],
    );
  }

  void _openDetails(ResultItem item, int number) {
    showAppSheet<void>(
      builder: (_) => _AnswerDetailSheet(
        item: item,
        number: number,
        onLockedExplanation: () {
          Get.back();
          onLockedExplanation(item);
        },
      ),
    );
  }
}

Color _outcomeColor(ResultItem item, bool isDark) {
  if (item.isCorrect) return AppColors.primary;
  if (item.isBlank) return AppColors.textSecondary(isDark);
  return AppColors.error;
}

IconData _outcomeIcon(ResultItem item) {
  if (item.isCorrect) return AppIcons.check;
  if (item.isBlank) return AppIcons.help;
  return AppIcons.close;
}

String _answerSummary(ResultItem item) {
  final yours = item.selectedLabel == null
      ? 'result_blank'.tr
      : 'result_your_answer'.trParams({'label': item.selectedLabel!});
  if (item.isCorrect || item.correctLabel == null) return yours;
  return '$yours · ${'result_correct_answer'.trParams({
        'label': item.correctLabel!,
      })}';
}

class _AnswerTile extends StatelessWidget {
  final ResultItem item;
  final int number;
  final VoidCallback onTap;

  const _AnswerTile({
    required this.item,
    required this.number,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final color = _outcomeColor(item, isDark);

    return Semantics(
      button: true,
      label: '$number. ${item.text}',
      child: SoftCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_outcomeIcon(item), color: color, size: 22),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$number. ${item.text}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _answerSummary(item),
                        style: textTheme.bodySmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.explanationVisible && item.paywall != null)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.xs),
                    child: Icon(
                      AppIcons.lock,
                      size: 18,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                SaveToggleButton(
                  type: SavedTypes.question,
                  targetId: item.questionId,
                  size: 20,
                  compact: true,
                  color: AppColors.textSecondary(isDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerDetailSheet extends StatelessWidget {
  final ResultItem item;
  final int number;
  final VoidCallback onLockedExplanation;

  const _AnswerDetailSheet({
    required this.item,
    required this.number,
    required this.onLockedExplanation,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final explanation = item.explanation?.trim() ?? '';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      '$number. ${item.text}',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                  SaveToggleButton(
                    type: SavedTypes.question,
                    targetId: item.questionId,
                    compact: true,
                    color: AppColors.textSecondary(isDark),
                  ),
                ],
              ),
              RemoteImage(url: item.imageUrl),
              const SizedBox(height: AppSpacing.md),
              for (final option in item.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _OptionRow(
                    option: option,
                    isCorrect: option.label == item.correctLabel,
                    isSelected: option.label == item.selectedLabel,
                    isDark: isDark,
                  ),
                ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _answerSummary(item),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _outcomeColor(item, isDark),
                ),
              ),
              if (item.explanationVisible && explanation.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'result_explanation'.tr,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  explanation,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    height: 1.4,
                  ),
                ),
              ] else if (!item.explanationVisible) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: onLockedExplanation,
                  icon: const Icon(AppIcons.lock, size: 18),
                  label: Text('result_explanation_locked'.tr),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: Get.back,
                child: Text('close'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final ExamOption option;
  final bool isCorrect;
  final bool isSelected;
  final bool isDark;

  const _OptionRow({
    required this.option,
    required this.isCorrect,
    required this.isSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final Color? accent = isCorrect
        ? AppColors.primary
        : isSelected
            ? AppColors.error
            : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: accent == null
            ? AppColors.surface(isDark)
            : accent.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: accent ?? AppColors.border(isDark)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${option.label}.',
            style: TextStyle(fontWeight: FontWeight.w800, color: accent),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.text),
                RemoteImage(url: option.imageUrl, maxHeight: 120),
              ],
            ),
          ),
          if (isCorrect)
            const Icon(AppIcons.check, size: 18, color: AppColors.primary)
          else if (isSelected)
            const Icon(AppIcons.close, size: 18, color: AppColors.error),
        ],
      ),
    );
  }
}
