import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/onboarding/widgets/onboarding_option_tile.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_models.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subject_list_card.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

/// Fənlər tab — fənn kartları + növbəti mövzu CTA.
class SubjectsView extends GetView<SubjectsController> {
  final bool embedded;

  const SubjectsView({super.key, this.embedded = false});

  static List<SubjectsSubjectItem> _placeholders() {
    const accents = [
      AppColors.primary,
      AppColors.skyDark,
      AppColors.secondary,
    ];
    const icons = [
      AppIcons.logic,
      AppIcons.code,
      AppIcons.translate,
    ];
    return List.generate(3, (i) {
      final accent = accents[i];
      final topics = List.generate(
        3,
        (t) => SubjectsTopicItem(
          id: 'skel_${i}_$t',
          title: 'Mövzu',
          index: t + 1,
          percent: 40,
          quizCount: 2,
          totalQuestions: 20,
          icon: AppIcons.book,
          accent: accent,
          bestStars: 1,
        ),
      );
      return SubjectsSubjectItem(
        id: 'skel_$i',
        title: 'Fənn başlığı nümunəsi',
        percent: 40 + i * 10,
        accentColor: accent,
        icon: icons[i],
        topics: topics,
        completedQuizCount: 2,
        totalQuizCount: 6,
        stars: 2,
        completedTopicCount: 1,
        totalTopicCount: 5,
        nextTopic: SubjectsNextTopic(id: 'next_$i', title: 'Növbəti mövzu'),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark
            ? AppColors.homeBackgroundGradientDark
            : AppColors.homeBackgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: embedded
            ? null
            : AppBar(
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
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
                  MediaQuery.paddingOf(context).top + AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: const _SubjectsHeader(),
              ),
            Expanded(
              child: AppRefreshIndicator(
                onRefresh: controller.refreshSubjects,
                child: Obx(() {
                  controller.subjects;
                  controller.catalogVersion.value;
                  Get.find<SubscriptionService>().access.value;

                  if (controller.requiresLogin) {
                    return SubjectsLoginPrompt(onLogin: controller.openLogin);
                  }

                  final loading = controller.isLoading.value;
                  final showPlaceholders =
                      loading && !controller.hasRemoteCatalog;
                  final items =
                      showPlaceholders ? _placeholders() : controller.subjects;

                  final bottomPad = embedded
                      ? (FloatingBottomNav.clearanceHeight +
                          MediaQuery.paddingOf(context).bottom +
                          AppSpacing.md)
                      : AppSpacing.lg;

                  if (!loading && items.isEmpty) {
                    return AppEmptyState(
                      icon: AppIcons.books,
                      title: 'empty_subjects_title'.tr,
                      message: 'empty_subjects_desc'.tr,
                      actionLabel: 'empty_refresh'.tr,
                      onAction: controller.refreshSubjects,
                      bottomPadding: embedded ? bottomPad : 0,
                    );
                  }

                  return AppSkeletonizer(
                    enabled: loading,
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        embedded ? 0 : AppSpacing.md,
                        AppSpacing.screenHorizontal,
                        bottomPad,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final subject = items[index];
                        return SubjectListCard(
                          subject: subject,
                          onTap: loading
                              ? () {}
                              : () {
                                  HapticHelper.selection();
                                  controller.openSubject(subject);
                                },
                        );
                      },
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectsHeader extends StatelessWidget {
  const _SubjectsHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OnboardingStepHeader(
          title: 'subjects_title'.tr,
          subtitle: 'subjects_list_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
