import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/mock_exam/mock_exam_controller.dart';
import 'package:hazirol_mobile/modules/saved/widgets/save_toggle_button.dart';
import 'package:hazirol_mobile/modules/subjects/widgets/subjects_login_prompt.dart';
import 'package:hazirol_mobile/services/track_service.dart';

class MockExamView extends GetView<MockExamController> {
  const MockExamView({super.key});

  static const _placeholderMocks = [
    CatalogQuiz(
      id: 'skel_1',
      format: QuizFormats.generalMock,
      title: 'Ümumi Magistratura Sınağı',
      variantOrdinal: 1,
      ordinal: 1,
      questionCount: 95,
      durationMinutes: 180,
      accessible: true,
    ),
    CatalogQuiz(
      id: 'skel_2',
      format: QuizFormats.subjectMock,
      title: 'Fənn sınağı nümunəsi',
      variantOrdinal: 1,
      ordinal: 2,
      questionCount: 20,
      durationMinutes: 30,
      accessible: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text('mock_exam_title'.tr)),
      body: Obx(() {
        if (controller.requiresLogin) {
          return SubjectsLoginPrompt(onLogin: controller.openLogin);
        }

        final loading = controller.isLoading.value;
        final general = controller.generalMocks.toList();
        final bySubject = controller.subjectMocks.toList();
        final showPlaceholders =
            loading && general.isEmpty && bySubject.isEmpty;
        final isEmpty = !loading && general.isEmpty && bySubject.isEmpty;
        controller.subscription.access.value;

        final trackName = Get.isRegistered<TrackService>()
            ? (Get.find<TrackService>().active?.name ?? '')
            : '';

        return AppRefreshIndicator(
          onRefresh: controller.refreshMocks,
          child: AppSkeletonizer(
            enabled: loading,
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                Text(
                  'mock_exam_subtitle'.tr,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary(isDark),
                      ),
                ),
                if (trackName.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs + 2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary
                            .withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            AppIcons.teacher,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            trackName,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                _CreditsRow(controller: controller, isDark: isDark),
                const SizedBox(height: AppSpacing.lg),
                if (showPlaceholders)
                  for (final quiz in _placeholderMocks) ...[
                    _mockCard(quiz, isDark: isDark),
                    const SizedBox(height: AppSpacing.md),
                  ],
                if (general.isNotEmpty) ...[
                  _SectionTitle(title: 'mock_general_section'.tr),
                  for (final quiz in general) ...[
                    _mockCard(quiz, isDark: isDark),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
                for (final group in bySubject) ...[
                  _SectionTitle(
                    title: group.subject.name.isNotEmpty
                        ? group.subject.name
                        : 'mock_subject_section'.tr,
                  ),
                  for (final quiz in group.mocks) ...[
                    _mockCard(quiz, subject: group.subject, isDark: isDark),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
                if (isEmpty) ...[
                  AppEmptyState(
                    icon: AppIcons.clipboard,
                    title: 'empty_mocks_title'.tr,
                    message: 'mock_empty'.tr,
                    scrollable: false,
                  ),
                ],
                if (!showPlaceholders) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _MockCard(
                    icon: AppIcons.target,
                    title: 'mock_weak_title'.tr,
                    subtitle: 'mock_weak_desc_api'.tr,
                    onTap: loading ? () {} : controller.startWeak,
                    isDark: isDark,
                  ),
                ],
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _mockCard(
    CatalogQuiz quiz, {
    CatalogSubject? subject,
    required bool isDark,
  }) {
    final best = controller.bestScoreFor(quiz.id);
    final minutes = quiz.durationMinutes;
    final meta = minutes == null
        ? 'mock_meta_count'.trParams({'count': '${quiz.questionCount}'})
        : 'mock_meta'.trParams({
            'count': '${quiz.questionCount}',
            'minutes': '$minutes',
          });
    final isGeneral = quiz.format == QuizFormats.generalMock;
    return _MockCard(
      icon: isGeneral ? AppIcons.clipboard : AppIcons.flash,
      title: quiz.title.isNotEmpty
          ? quiz.title
          : (isGeneral ? 'mock_full_title'.tr : 'mock_quick_title'.tr),
      subtitle: best > 0
          ? '$meta\n${'mock_best_score'.trParams({'score': '$best'})}'
          : meta,
      locked: !quiz.accessible,
      saveTargetId: quiz.id.startsWith('skel_') ? null : quiz.id,
      onTap: controller.isLoading.value
          ? () {}
          : () => controller.openMock(quiz, subject: subject),
      isDark: isDark,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}

class _CreditsRow extends StatelessWidget {
  final MockExamController controller;
  final bool isDark;

  const _CreditsRow({required this.controller, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final access = controller.subscription.access.value;
    final labels = <String>[
      if (access.subjectMockCredits > 0)
        'mock_credits_subject'
            .trParams({'count': '${access.subjectMockCredits}'}),
      if (access.ownsAllGeneralMocks)
        'mock_credits_all_general'.tr
      else if (access.generalMockCredits > 0)
        'mock_credits_general'
            .trParams({'count': '${access.generalMockCredits}'}),
    ];
    if (labels.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final label in labels)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MockCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final bool locked;

  /// Quiz id for the bookmark toggle (`SavedTypes.mock`).
  final String? saveTargetId;

  const _MockCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    this.locked = false,
    this.saveTargetId,
  });

  @override
  Widget build(BuildContext context) {
    final accent = locked ? AppColors.textSecondary(isDark) : AppColors.primary;
    return ScalePress(
      onTap: onTap,
      child: PremiumCard(
        glow: !locked,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(icon, color: accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Opacity(
                opacity: locked ? 0.6 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                    ),
                  ],
                ),
              ),
            ),
            if (saveTargetId != null)
              SaveToggleButton(
                type: SavedTypes.mock,
                targetId: saveTargetId!,
                size: 20,
                compact: true,
                color: AppColors.textSecondary(isDark),
              ),
            Icon(
              locked ? AppIcons.lock : AppIcons.forward,
              size: 16,
              color: AppColors.textSecondary(isDark),
            ),
          ],
        ),
      ),
    );
  }
}
