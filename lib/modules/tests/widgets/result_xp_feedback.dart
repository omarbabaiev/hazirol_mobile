import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

class ResultXpFeedback extends StatelessWidget {
  final TestResultModel result;
  final String rankLabel;

  const ResultXpFeedback({
    super.key,
    required this.result,
    required this.rankLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final earned = result.earnedXp;
    final counted = result.countsTowardProgress;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accentFill(AppColors.primary, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              counted ? AppIcons.flash : AppIcons.eyeOff,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  counted
                      ? 'result_xp_earned'.trParams({'xp': '$earned'})
                      : 'result_xp_fresh_note'.tr,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: counted ? AppColors.primary : null,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  counted
                      ? 'result_level_label'.trParams({'rank': rankLabel})
                      : 'start_fresh_info_desc'.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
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
