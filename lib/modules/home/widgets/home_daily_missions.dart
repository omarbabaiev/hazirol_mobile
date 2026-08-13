import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeDailyMissions extends GetView<HomeController> {
  const HomeDailyMissions({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      controller.dailyQuestionGoal.value;
      final goals = controller.dailyGoals;
      final done = controller.dailyGoalsCompleted;
      final allDone = done == goals.length;

      return PremiumCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'home_missions_title'.tr,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: allDone ? AppColors.primaryGradient : null,
                    color: allDone
                        ? null
                        : (isDark ? AppColors.darkInput : AppColors.lightInput),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'home_missions_progress'.trParams({
                      'done': '$done',
                      'total': '${goals.length}',
                    }),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: allDone
                          ? Colors.white
                          : AppColors.textSecondary(isDark),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...goals.asMap().entries.map((entry) {
              final index = entry.key;
              final goal = entry.value;
              return Column(
                children: [
                  if (index > 0)
                    Divider(
                      height: 1,
                      color: AppColors.border(isDark).withValues(alpha: 0.7),
                    ),
                  _MissionTile(
                    goal: goal,
                    isDark: isDark,
                    onTap: () {
                      HapticHelper.selection();
                      controller.onMissionTap(goal);
                    },
                  ),
                ],
              );
            }),
          ],
        ),
      );
    });
  }
}

class _MissionTile extends StatelessWidget {
  final DailyGoalModel goal;
  final bool isDark;
  final VoidCallback onTap;

  const _MissionTile({
    required this.goal,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final title = goal.titleParams.isEmpty
        ? goal.titleKey.tr
        : goal.titleKey.trParams(goal.titleParams);

    return ScalePress(
      onTap: goal.completed ? () {} : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: goal.completed ? AppColors.primaryGradient : null,
                color: goal.completed ? null : Colors.transparent,
                border: Border.all(
                  color: goal.completed
                      ? AppColors.primary
                      : AppColors.border(isDark),
                  width: 1.5,
                ),
                boxShadow: goal.completed
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: goal.completed
                  ? const Icon(AppIcons.check, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: goal.completed
                              ? TextDecoration.lineThrough
                              : null,
                          color: goal.completed
                              ? AppColors.textSecondary(isDark)
                              : null,
                        ),
                  ),
                  if (!goal.completed && goal.progress > 0) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: goal.progress,
                        minHeight: 3,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: goal.completed
                    ? (isDark ? AppColors.darkInput : AppColors.lightInput)
                    : AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '+${goal.xpReward}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: goal.completed
                          ? AppColors.textSecondary(isDark)
                          : AppColors.primary,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
