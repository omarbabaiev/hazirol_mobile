import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';
import 'package:hazirol_mobile/modules/tests/start_fresh/start_fresh_controller.dart';
import 'package:hazirol_mobile/modules/tests/widgets/test_course_header.dart';
import 'package:hazirol_mobile/modules/tests/widgets/test_topic_tile.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';

class StartFreshView extends GetView<StartFreshController> {
  const StartFreshView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('start_fresh'.tr),
        leading: AppBackButton(
          onPressed: Get.back,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Obx(
              () => controller.requiresLogin
                  ? SubjectsLoginPrompt(onLogin: controller.openLogin)
                  : AppSkeletonizer(
                      enabled: controller.isLoading.value,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenHorizontal,
                          vertical: AppSpacing.lg,
                        ),
                        children: [
                          TestCourseHeader(course: controller.course),
                          const SizedBox(height: AppSpacing.lg),
                          SoftCard(
                            color: AppColors.peach
                                .withValues(alpha: isDark ? 0.4 : 0.88),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.rose.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusSm),
                                  ),
                                  child: const Icon(
                                    AppIcons.rocket,
                                    color: AppColors.secondary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'start_fresh_info_title'.tr,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'start_fresh_info_desc'.tr,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color:
                                                  AppColors.lightTextSecondary,
                                              height: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'start_fresh_select_topic'.tr,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'start_fresh_select_topic_desc'.tr,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.lightTextSecondary,
                                    ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ...controller.course.topics.map((topic) {
                            final isSelected =
                                controller.selectedTopicId.value == topic.id;
                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: TestTopicTile(
                                topic: topic,
                                showProgress: false,
                                isSelected: isSelected,
                                onTap: controller.isLoading.value
                                    ? null
                                    : () => controller.selectTopic(topic),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
              ),
              child: Obx(
                () => AppButton(
                  label: controller.selectedTopic != null
                      ? 'start_fresh_begin'.trParams({
                          'title': controller.selectedTopic!.title,
                        })
                      : 'start_fresh_begin_default'.tr,
                  onPressed:
                      controller.isLoading.value || controller.requiresLogin
                          ? null
                          : controller.startPractice,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
