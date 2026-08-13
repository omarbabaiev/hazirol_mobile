import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/data/models/home_models.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class HomeTopicsSection extends GetView<HomeController> {
  const HomeTopicsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.expandedSubjectId.value;
      final subjects = controller.subjectProgress;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'home_subjects_title'.tr,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
              ),
              const Spacer(),
              ScalePress(
                onTap: () {
                  HapticHelper.light();
                  controller.onViewAllTopics();
                },
                child: Text(
                  'home_view_all'.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...subjects.map(
            (subject) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _SubjectCard(subject: subject),
            ),
          ),
        ],
      );
    });
  }
}

class _SubjectCard extends GetView<HomeController> {
  final SubjectProgressModel subject;

  const _SubjectCard({required this.subject});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final expanded = controller.expandedSubjectId.value == subject.id;
    final subtitle = subject.comingSoon
        ? (subject.lockReason ?? 'coming_soon'.tr)
        : subject.subtitleKey != null
            ? subject.subtitleKey!.trParams({'percent': '${subject.percent}'})
            : '${subject.percent}%';

    return PremiumCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ScalePress(
            onTap: () {
              HapticHelper.selection();
              controller.onSubjectTap(subject);
            },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: subject.accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Icon(
                      subject.icon,
                      color: subject.accentColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject.title,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary(isDark),
                                  ),
                        ),
                        if (!subject.comingSoon) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: subject.percent / 100,
                              minHeight: 4,
                              backgroundColor: isDark
                                  ? AppColors.darkInput
                                  : AppColors.lightInput,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                subject.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (subject.comingSoon)
                    Icon(
                      AppIcons.lock,
                      color: AppColors.textSecondary(isDark),
                    )
                  else ...[
                    Text(
                      '${subject.percent}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: subject.accentColor,
                      ),
                    ),
                    Icon(
                      expanded
                          ? AppIcons.expandLess
                          : AppIcons.expandMore,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (expanded && subject.topics.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                children: [
                  Divider(color: AppColors.border(isDark)),
                  ...subject.topics.map((topic) {
                    return ScalePress(
                      onTap: () {
                        HapticHelper.selection();
                        controller.onSubjectTopicTap(topic);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                topic.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              '${topic.percent}%',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: topic.isWeak
                                    ? AppColors.error
                                    : AppColors.textSecondary(isDark),
                              ),
                            ),
                            if (topic.isWeak) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.circle,
                                size: 8,
                                color: AppColors.error,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
