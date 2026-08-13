import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';

class TestTopicTile extends StatelessWidget {
  final TestTopicModel topic;
  final VoidCallback? onTap;
  final bool showProgress;
  final bool isSelected;

  const TestTopicTile({
    super.key,
    required this.topic,
    this.onTap,
    this.showProgress = true,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: SoftCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: isSelected
            ? AppColors.sage.withValues(alpha: isDark ? 0.45 : 0.88)
            : null,
        child: Row(
          children: [
            _StatusIcon(status: topic.status, isSelected: isSelected),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _categoryLabel(topic.category),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.lightTextSecondary,
                        ),
                  ),
                  if (showProgress &&
                      topic.status == TestTopicStatus.inProgress &&
                      topic.progressPercent != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: topic.progressPercent! / 100,
                        minHeight: 4,
                        backgroundColor: AppColors.lightInput,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _TrailingInfo(topic: topic, showProgress: showProgress),
          ],
        ),
      ),
    );
  }

  String _categoryLabel(TestCategory category) {
    switch (category) {
      case TestCategory.informatics:
        return 'test_category_informatics'.tr;
      case TestCategory.logic:
        return 'test_category_logic'.tr;
    }
  }
}

class _StatusIcon extends StatelessWidget {
  final TestTopicStatus status;
  final bool isSelected;

  const _StatusIcon({required this.status, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    if (isSelected) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: const Icon(AppIcons.check, color: Colors.white, size: 20),
      );
    }

    final IconData icon;
    final Color background;
    final Color foreground;

    switch (status) {
      case TestTopicStatus.completed:
        icon = AppIcons.check;
        background = AppColors.sage.withValues(alpha: 0.9);
        foreground = AppColors.primary;
      case TestTopicStatus.inProgress:
        icon = AppIcons.playCircle;
        background = AppColors.sky.withValues(alpha: 0.9);
        foreground = AppColors.skyDark;
      case TestTopicStatus.open:
        icon = AppIcons.unlock;
        background = AppColors.sand.withValues(alpha: 0.9);
        foreground = AppColors.lightTextSecondary;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Icon(icon, color: foreground, size: 20),
    );
  }
}

class _TrailingInfo extends StatelessWidget {
  final TestTopicModel topic;
  final bool showProgress;

  const _TrailingInfo({required this.topic, required this.showProgress});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'test_questions_count'.trParams({'count': '${topic.questionCount}'}),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.lightTextSecondary,
              ),
        ),
        if (showProgress && topic.bestScore != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${topic.bestScore} ${'score_unit'.tr}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
          ),
        ],
      ],
    );
  }
}
