import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subject_list_card.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Fənlər tab — fənn kartları + növbəti mövzu CTA.
class SubjectsView extends GetView<SubjectsController> {
  final bool embedded;

  const SubjectsView({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: embedded
          ? null
          : AppBar(
              title: Text('subjects_title'.tr),
              leading: AppBackButton(
                onPressed: Get.back,
              ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (embedded)
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                MediaQuery.paddingOf(context).top + AppSpacing.sm,
                AppSpacing.screenHorizontal,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'subjects_title'.tr,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'subjects_list_subtitle'.tr,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          Expanded(
            child: Obx(() {
              controller.subjects;
              Get.find<SubscriptionService>().state.value;

              return ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  embedded ? 0 : AppSpacing.md,
                  AppSpacing.screenHorizontal,
                  embedded
                      ? FloatingBottomNav.clearanceHeight
                      : AppSpacing.lg,
                ),
                itemCount: controller.subjects.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final subject = controller.subjects[index];
                  return SubjectListCard(
                    subject: subject,
                    onTap: () {
                      HapticHelper.selection();
                      controller.openSubject(subject);
                    },
                    onNextTap: subject.nextTopic == null
                        ? null
                        : () => controller.openNextTopic(subject),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
