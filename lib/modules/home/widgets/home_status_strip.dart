import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeStatusStrip extends GetView<HomeController> {
  const HomeStatusStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final days = controller.weekStreak;

      return PremiumCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                controller.rankLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 12,
                ),
              ),
            ),
            const Spacer(),
            ...days.map((day) {
              return Padding(
                padding: const EdgeInsets.only(left: 7),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient:
                            day.completed ? AppColors.primaryGradient : null,
                        color: day.completed ? null : Colors.transparent,
                        border: Border.all(
                          color: day.completed
                              ? AppColors.primary
                              : day.isToday
                                  ? AppColors.primary
                                  : AppColors.border(isDark),
                          width: day.isToday ? 1.7 : 1.2,
                        ),
                        boxShadow: day.completed
                            ? [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                      child: day.completed
                          ? const Icon(
                              AppIcons.check,
                              size: 13,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      day.label,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight:
                            day.isToday ? FontWeight.w800 : FontWeight.w500,
                        color: day.isToday
                            ? AppColors.primary
                            : AppColors.textSecondary(isDark),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    });
  }
}
