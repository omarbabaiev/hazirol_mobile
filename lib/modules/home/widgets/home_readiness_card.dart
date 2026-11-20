import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Compact readiness snapshot — secondary to the primary continue CTA.
class HomeReadinessCard extends GetView<HomeController> {
  const HomeReadinessCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final prediction = controller.prediction;
      final summary = controller.readinessSummary;
      final accent = summary.accentColor;
      final scores = summary.recentMockScores;
      final focus = summary.focusTopic;
      final hasPrediction = prediction?.hasEnoughData ?? false;

      return PremiumCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (hasPrediction)
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          '${summary.percent}%',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                    letterSpacing: -0.4,
                                  ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          summary.levelKey.tr,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        if (summary.riskTopicCount > 0) ...[
                          Text(
                            '  ·  ',
                            style: TextStyle(
                              color: AppColors.textSecondary(isDark),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              'home_readiness_risk_topics'.trParams({
                                'count': '${summary.riskTopicCount}',
                              }),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary(isDark),
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      'home_readiness_insufficient'.tr,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                const SizedBox(width: AppSpacing.sm),
                ScalePress(
                  onTap: () {
                    HapticHelper.medium();
                    controller.onCheckReadiness();
                  },
                  child: Text(
                    'home_readiness_cta'.tr,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (hasPrediction &&
                (scores.isNotEmpty ||
                    focus != null ||
                    prediction?.gapPct != null)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (scores.isNotEmpty) ...[
                    Icon(
                      AppIcons.chart,
                      size: 15,
                      color: AppColors.textSecondary(isDark),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      scores.reversed.map((s) => '$s%').join(' → '),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                  if (scores.isNotEmpty && focus != null)
                    Text(
                      '  ·  ',
                      style: TextStyle(color: AppColors.textSecondary(isDark)),
                    ),
                  if (focus != null)
                    Expanded(
                      child: ScalePress(
                        onTap: () {
                          HapticHelper.selection();
                          controller.onWeakTopicTap(focus);
                        },
                        child: Text(
                          'home_readiness_focus_short'.trParams({
                            'topic': focus.title,
                          }),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.textSecondary(isDark),
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                    ),
                  if (focus == null && prediction?.gapPct != null)
                    Expanded(
                      child: Text(
                        'home_readiness_gap'.trParams({
                          'count': '${prediction!.gapPct!.abs().round()}',
                        }),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary(isDark),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}
