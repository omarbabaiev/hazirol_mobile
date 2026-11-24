import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

class SessionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int current;
  final int total;
  final SessionMode mode;
  final Set<int> answeredIndices;
  final Set<int> flaggedIndices;
  final bool isCurrentFlagged;
  final int? remainingSeconds;
  final VoidCallback onClose;
  final VoidCallback? onFlag;
  final ValueChanged<int>? onQuestionTap;

  /// Bookmark toggle for the current question.
  final Widget? saveAction;

  static const _bottomHeight = 56.0;

  const SessionAppBar({
    super.key,
    required this.title,
    required this.current,
    required this.total,
    required this.mode,
    required this.answeredIndices,
    this.flaggedIndices = const {},
    this.isCurrentFlagged = false,
    this.remainingSeconds,
    required this.onClose,
    this.onFlag,
    this.onQuestionTap,
    this.saveAction,
  });

  @override
  Size get preferredSize =>
      const Size.fromHeight(kToolbarHeight + _bottomHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: AppBackButton(onPressed: onClose),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
      ),
      actions: [
        if (remainingSeconds != null) _TimerChip(seconds: remainingSeconds!),
        if (mode == SessionMode.startFresh)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentChip(AppColors.secondary, isDark),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'start_fresh'.tr,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondaryDark,
                      ),
                ),
              ),
            ),
          ),
        if (saveAction != null) saveAction!,
        IconButton(
          tooltip: isCurrentFlagged
              ? 'test_unflag_question'.tr
              : 'test_flag_question'.tr,
          onPressed: onFlag,
          icon: Icon(
            isCurrentFlagged ? AppIcons.flagFilled : AppIcons.flag,
            color: isCurrentFlagged ? AppColors.secondary : null,
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(_bottomHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.md,
          ),
          child: _QuestionNumberStrip(
            current: current,
            total: total,
            answeredIndices: answeredIndices,
            flaggedIndices: flaggedIndices,
            onQuestionTap: onQuestionTap,
          ),
        ),
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    final urgent = seconds <= 300;
    final color = urgent ? AppColors.error : AppColors.secondaryDark;
    return RepaintBoundary(
      child: Semantics(
        label: 'test_time_remaining'.trParams({
          'minutes': '$minutes',
          'seconds': secs.toString().padLeft(2, '0'),
        }),
        child: Container(
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            '$minutes:${secs.toString().padLeft(2, '0')}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionNumberStrip extends StatelessWidget {
  final int current;
  final int total;
  final Set<int> answeredIndices;
  final Set<int> flaggedIndices;
  final ValueChanged<int>? onQuestionTap;

  const _QuestionNumberStrip({
    required this.current,
    required this.total,
    required this.answeredIndices,
    this.flaggedIndices = const {},
    this.onQuestionTap,
  });

  /// Builds a compact list of question numbers with null = ellipsis.
  List<int?> _visibleItems() {
    if (total <= 8) {
      return List.generate(total, (i) => i + 1);
    }

    final currentNum = current;
    final items = <int>{};

    // Always keep ends.
    for (var i = 1; i <= 2; i++) {
      items.add(i);
      items.add(total - i + 1);
    }

    // Window around current.
    for (var i = currentNum - 2; i <= currentNum + 2; i++) {
      if (i >= 1 && i <= total) items.add(i);
    }

    // Prefer a start cluster when near beginning (matches design: 1..5 ... n-1 n).
    if (currentNum <= 5) {
      for (var i = 1; i <= 5; i++) {
        items.add(i);
      }
    }
    if (currentNum >= total - 4) {
      for (var i = total - 4; i <= total; i++) {
        items.add(i);
      }
    }

    final sorted = items.toList()..sort();
    final result = <int?>[];
    for (var i = 0; i < sorted.length; i++) {
      if (i > 0 && sorted[i] - sorted[i - 1] > 1) {
        result.add(null);
      }
      result.add(sorted[i]);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _visibleItems();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            if (items[i] == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  '···',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              )
            else
              _QuestionChip(
                number: items[i]!,
                isActive: items[i] == current,
                isAnswered: answeredIndices.contains(items[i]! - 1),
                isFlagged: flaggedIndices.contains(items[i]! - 1),
                onTap: onQuestionTap == null
                    ? null
                    : () => onQuestionTap!(items[i]! - 1),
              ),
          ],
        ],
      ),
    );
  }
}

class _QuestionChip extends StatelessWidget {
  final int number;
  final bool isActive;
  final bool isAnswered;
  final bool isFlagged;
  final VoidCallback? onTap;

  const _QuestionChip({
    required this.number,
    required this.isActive,
    required this.isAnswered,
    required this.isFlagged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color textColor;
    Color fill;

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

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
