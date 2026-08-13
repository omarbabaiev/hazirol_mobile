import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeTodayGoal extends GetView<HomeController> {
  const HomeTodayGoal({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      controller.dailyQuestionGoal.value;
      final goal = controller.todayMainGoal;
      final title = goal.titleParams.isEmpty
          ? goal.titleKey.tr
          : goal.titleKey.trParams(goal.titleParams);

      return ScalePress(
        onTap: () {
          HapticHelper.selection();
          controller.onTodayGoalTap();
        },
        child: PremiumCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: goal.completed ? AppColors.primaryGradient : null,
                  color: goal.completed
                      ? null
                      : AppColors.primary.withValues(alpha: 0.12),
                ),
                child: Icon(
                  goal.completed
                      ? AppIcons.check
                      : AppIcons.flag,
                  size: 18,
                  color: goal.completed ? Colors.white : AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'home_today_goal_title'.tr,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (!goal.completed) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: goal.progress,
                          minHeight: 4,
                          backgroundColor:
                              isDark ? AppColors.darkInput : AppColors.lightInput,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                goal.completed ? '✓' : '+${goal.xpReward}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: goal.completed
                      ? AppColors.textSecondary(isDark)
                      : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
