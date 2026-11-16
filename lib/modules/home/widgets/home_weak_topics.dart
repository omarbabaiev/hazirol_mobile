import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeWeakTopics extends GetView<HomeController> {
  const HomeWeakTopics({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      controller.progressRx.value;
      final topics = controller.weakTopics;
      if (topics.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'home_weak_topics_title'.tr,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...topics.map((topic) {
                return ScalePress(
                  onTap: () {
                    HapticHelper.selection();
                    controller.onWeakTopicTap(topic);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                topic.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                topic.categoryLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary(isDark),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${topic.percent}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: topic.critical
                                ? AppColors.error
                                : AppColors.secondary,
                          ),
                        ),
                        if (topic.critical) ...[
                          const SizedBox(width: 4),
                          const Text(
                            '!',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.error,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.sm),
              ScalePress(
                onTap: () {
                  HapticHelper.medium();
                  controller.onPracticeWeakTopics();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'home_weak_topics_cta'.tr,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
