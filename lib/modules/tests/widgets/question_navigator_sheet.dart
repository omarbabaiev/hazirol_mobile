import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';

/// Result from [QuestionNavigatorSheet]: jump to a question, or finish the test.
class QuestionNavigatorResult {
  const QuestionNavigatorResult.jump(this.index) : finish = false;
  const QuestionNavigatorResult.finish()
      : index = null,
        finish = true;

  final int? index;
  final bool finish;
}

class QuestionNavigatorSheet extends StatelessWidget {
  final int currentIndex;
  final int total;
  final Set<int> answeredIndices;
  final Set<int> flaggedIndices;

  const QuestionNavigatorSheet({
    super.key,
    required this.currentIndex,
    required this.total,
    required this.answeredIndices,
    this.flaggedIndices = const {},
  });

  static Future<QuestionNavigatorResult?> show({
    required int currentIndex,
    required int total,
    required Set<int> answeredIndices,
    Set<int> flaggedIndices = const {},
  }) {
    return showAppSheet<QuestionNavigatorResult>(
      builder: (_) => QuestionNavigatorSheet(
        currentIndex: currentIndex,
        total: total,
        answeredIndices: answeredIndices,
        flaggedIndices: flaggedIndices,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    final bottomPad = AppSpacing.lg + MediaQuery.paddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.md),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkInput : AppColors.lightInput,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'test_question_navigator_title'.tr,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: Get.back,
                  icon: const Icon(AppIcons.close),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: AppButton(
              label: 'test_finish'.tr,
              onPressed: () {
                HapticHelper.selection();
                Get.back(result: const QuestionNavigatorResult.finish());
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: _Legend(isDark: isDark),
          ),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                0,
                AppSpacing.screenHorizontal,
                bottomPad,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1,
              ),
              itemCount: total,
              itemBuilder: (context, index) {
                return _QuestionGridCell(
                  number: index + 1,
                  isActive: index == currentIndex,
                  isAnswered: answeredIndices.contains(index),
                  isFlagged: flaggedIndices.contains(index),
                  onTap: () {
                    HapticHelper.selection();
                    Get.back(result: QuestionNavigatorResult.jump(index));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final bool isDark;

  const _Legend({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        _LegendItem(
          color: isDark ? AppColors.darkInput : AppColors.lightInput,
          label: 'test_question_unanswered'.tr,
          isDark: isDark,
        ),
        _LegendItem(
          color: AppColors.accentFill(AppColors.primary, isDark),
          label: 'test_question_answered'.tr,
          isDark: isDark,
        ),
        _LegendItem(
          color: AppColors.accentFill(AppColors.secondary, isDark),
          label: 'test_question_flagged'.tr,
          isDark: isDark,
          showFlag: true,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDark;
  final bool showFlag;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.isDark,
    this.showFlag = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
          child: showFlag
              ? Icon(
                  AppIcons.flag,
                  size: 11,
                  color: AppColors.secondaryDark,
                )
              : null,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _QuestionGridCell extends StatelessWidget {
  final int number;
  final bool isActive;
  final bool isAnswered;
  final bool isFlagged;
  final VoidCallback onTap;

  const _QuestionGridCell({
    required this.number,
    required this.isActive,
    required this.isAnswered,
    required this.isFlagged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color fill;
    Color textColor;

    if (isActive) {
      fill = AppColors.primary;
      textColor = Colors.white;
    } else if (isFlagged) {
      fill = AppColors.accentFill(AppColors.secondary, isDark);
      textColor = AppColors.secondaryDark;
    } else if (isAnswered) {
      fill = AppColors.accentFill(AppColors.primary, isDark);
      textColor = isDark ? AppColors.darkText : AppColors.lightText;
    } else {
      fill = isDark ? AppColors.darkInput : AppColors.lightInput;
      textColor = AppColors.textSecondary(isDark);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
              if (isFlagged && !isActive)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    AppIcons.flag,
                    size: 12,
                    color: AppColors.secondaryDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
