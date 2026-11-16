import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';

/// Compact meta row — correct/wrong/blank live on the score card breakdown.
class ResultStatsGrid extends StatelessWidget {
  final String durationLabel;
  final int totalQuestions;

  const ResultStatsGrid({
    super.key,
    required this.durationLabel,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ResultStatChip(
            icon: AppIcons.timer,
            label: 'test_result_duration'.tr,
            value: durationLabel,
            accent: AppColors.skyDark,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _ResultStatChip(
            icon: AppIcons.quiz,
            label: 'test_result_total'.tr,
            value: '$totalQuestions',
            accent: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }
}

class _ResultStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _ResultStatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.textSecondary(isDark);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentFill(accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs / 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.2,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
