import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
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

enum _ReviewFilter { all, wrong, blank, correct }

/// Per-question answer review from the finished attempt with quick filter chips.
class ResultAnswersReview extends StatefulWidget {
  final List<ResultItem> items;
  final ValueChanged<ResultItem> onLockedExplanation;

  const ResultAnswersReview({
    super.key,
    required this.items,
    required this.onLockedExplanation,
  });

  @override
  State<ResultAnswersReview> createState() => _ResultAnswersReviewState();
}

class _ResultAnswersReviewState extends State<ResultAnswersReview> {
  _ReviewFilter _selectedFilter = _ReviewFilter.all;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sorted = [...widget.items]
      ..sort((a, b) => a.position.compareTo(b.position));

    final wrongCount =
        sorted.where((it) => !it.isCorrect && !it.isBlank).length;
    final blankCount = sorted.where((it) => it.isBlank).length;
    final correctCount = sorted.where((it) => it.isCorrect).length;

    final filtered = sorted.where((item) {
      switch (_selectedFilter) {
        case _ReviewFilter.all:
          return true;
        case _ReviewFilter.wrong:
          return !item.isCorrect && !item.isBlank;
        case _ReviewFilter.blank:
          return item.isBlank;
        case _ReviewFilter.correct:
          return item.isCorrect;
      }
    }).toList();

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

        // Quick status filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _FilterChip(
                label: 'test_result_filter_all'
                    .trParams({'count': '${sorted.length}'}),
                selected: _selectedFilter == _ReviewFilter.all,
                onTap: () => setState(() => _selectedFilter = _ReviewFilter.all),
                isDark: isDark,
              ),
              const SizedBox(width: AppSpacing.xs),
              if (wrongCount > 0) ...[
                _FilterChip(
                  label: 'test_result_filter_wrong'
                      .trParams({'count': '$wrongCount'}),
                  selected: _selectedFilter == _ReviewFilter.wrong,
                  selectedColor: AppColors.error,
                  onTap: () =>
                      setState(() => _selectedFilter = _ReviewFilter.wrong),
                  isDark: isDark,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (blankCount > 0) ...[
                _FilterChip(
                  label: 'test_result_filter_blank'
                      .trParams({'count': '$blankCount'}),
                  selected: _selectedFilter == _ReviewFilter.blank,
                  selectedColor: AppColors.secondary,
                  onTap: () =>
                      setState(() => _selectedFilter = _ReviewFilter.blank),
                  isDark: isDark,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              _FilterChip(
                label: 'test_result_filter_correct'
                    .trParams({'count': '$correctCount'}),
                selected: _selectedFilter == _ReviewFilter.correct,
                selectedColor: AppColors.successColor(isDark),
                onTap: () =>
                    setState(() => _selectedFilter = _ReviewFilter.correct),
                isDark: isDark,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(
              child: Text(
                'Bu kateqoriyada sual yoxdur',
                style: TextStyle(color: AppColors.textSecondary(isDark)),
              ),
            ),
          )
        else
          for (var i = 0; i < filtered.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _AnswerTile(
              item: filtered[i],
              number: filtered[i].position,
              onTap: () => _openDetails(filtered[i], filtered[i].position),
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
          widget.onLockedExplanation(item);
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? selectedColor;
  final VoidCallback onTap;
  final bool isDark;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.selectedColor,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = selectedColor ?? AppColors.primary;
    return GestureDetector(
      onTap: () {
        HapticHelper.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: isDark ? 0.25 : 0.15)
              : (isDark ? AppColors.darkInput : AppColors.lightInput),
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(
            color: selected
                ? activeColor
                : AppColors.border(isDark).withValues(alpha: 0.5),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? activeColor : AppColors.textSecondary(isDark),
          ),
        ),
      ),
    );
  }
}

Color _outcomeColor(ResultItem item, bool isDark) {
  if (item.isCorrect) return AppColors.successColor(isDark);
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
              _OutcomeComparisonBanner(item: item, isDark: isDark),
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
        ? AppColors.successColor(isDark)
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
            Icon(
              AppIcons.check,
              size: 18,
              color: AppColors.successColor(isDark),
            )
          else if (isSelected)
            const Icon(AppIcons.close, size: 18, color: AppColors.error),
        ],
      ),
    );
  }
}

class _OutcomeComparisonBanner extends StatelessWidget {
  final ResultItem item;
  final bool isDark;

  const _OutcomeComparisonBanner({
    required this.item,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (item.isCorrect) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.accentFill(AppColors.successColor(isDark), isDark),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: AppColors.successColor(isDark).withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(
              AppIcons.check,
              size: 20,
              color: AppColors.successColor(isDark),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '${'result_your_answer'.trParams({'label': item.selectedLabel ?? ''})} · Düzgündür!',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.successColor(isDark),
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    if (item.isBlank) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: AppColors.secondary.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              AppIcons.info,
              size: 20,
              color: AppColors.secondaryDark,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '${'result_blank'.tr} · ${'result_correct_answer'.trParams({'label': item.correctLabel ?? '-'})}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isDark ? AppColors.darkText : AppColors.secondaryDark,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    // Wrong answer: Side-by-side comparison
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: isDark ? 0.2 : 0.08),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(AppIcons.close, size: 16, color: AppColors.error),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'result_your_answer'.trParams({'label': item.selectedLabel ?? ''}),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.accentFill(AppColors.successColor(isDark), isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: AppColors.successColor(isDark).withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  AppIcons.check,
                  size: 16,
                  color: AppColors.successColor(isDark),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'result_correct_answer'.trParams({'label': item.correctLabel ?? '-'}),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.successColor(isDark),
                          fontWeight: FontWeight.w700,
                        ),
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
