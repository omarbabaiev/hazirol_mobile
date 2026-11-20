import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_exam_plan_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Variant 1 Bento Hero: Merges the exam target countdown and the primary
/// continue CTA into a unified, high-priority 2×1 focus card.
class HomeBentoHero extends GetView<HomeController> {
  const HomeBentoHero({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final fill = Color.lerp(
      AppColors.surface(isDark),
      AppColors.primary,
      isDark ? 0.08 : 0.035,
    )!;

    return Obx(() {
      controller.progressRx.value;
      final goal = controller.examGoal;
      final prep = controller.examPrep;
      final hasGoal = goal.examDate != null;
      final date = goal.examDate;

      final progress = controller.primaryCtaProgress.clamp(0.0, 1.0);
      final nextLabel = controller.primaryCtaNextLabel;

      return SoftCard(
        color: fill,
        radius: AppSpacing.radiusXl,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── 1. Header: Exam target & countdown ──────────────────────────
            if (hasGoal)
              Row(
                children: [
                  ScalePress(
                    onTap: () {
                      HapticHelper.selection();
                      showExamGoalEditor(context, goal);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(
                          alpha: isDark ? 0.22 : 0.14,
                        ),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            AppIcons.clock,
                            size: 13,
                            color: AppColors.secondaryDark,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            prepExamGoalLabel(prep, goal),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.secondaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  ScalePress(
                    onTap: () {
                      HapticHelper.selection();
                      showExamGoalEditor(context, goal);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${formatExamGoalDate(date!)} · ${goal.targetScorePct ?? "—"}%',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          AppIcons.edit,
                          size: 13,
                          color: AppColors.textSecondary(isDark)
                              .withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.target,
                      color: AppColors.secondaryDark,
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: Text(
                      'exam_goal_empty_title'.tr,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      HapticHelper.selection();
                      showExamGoalEditor(context, goal);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 0,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('exam_goal_set'.tr),
                  ),
                ],
              ),

            // ─── Divider ─────────────────────────────────────────────────────
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 11),
              color: AppColors.border(isDark).withValues(alpha: 0.55),
            ),

            // ─── 2. Main CTA: Continue Topic ─────────────────────────────────
            ScalePress(
              onTap: () {
                HapticHelper.medium();
                controller.onPrimaryCta();
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.primaryCtaSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          controller.primaryCtaTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusMd),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.play,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // ─── 3. Progress Track & Counters ────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: AppColors.primary.withValues(
                  alpha: isDark ? 0.18 : 0.12,
                ),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),

            if (nextLabel != null) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    nextLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w700,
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
