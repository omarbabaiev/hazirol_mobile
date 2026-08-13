import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_illustrations.dart';
import 'package:hazirol_mobile/modules/onboarding/widgets/onboarding_option_tile.dart';

class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(OnboardingController());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: isDark
                ? AppColors.homeBackgroundGradientDark
                : AppColors.homeBackgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                _TopBar(controller: controller, isDark: isDark),
                Expanded(
                  child: PageView(
                    controller: controller.pageController,
                    onPageChanged: controller.onPageChanged,
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      _WelcomeStep(),
                      _ExamTypeStep(),
                      _ExamDateStep(),
                      _SubjectsStep(),
                      _LevelStep(),
                      _ScheduleStep(),
                      _ScoresStep(),
                      _PriorCourseStep(),
                      _LastPracticeStep(),
                      _DiagnosticStep(),
                      _SummaryStep(),
                    ],
                  ),
                ),
                _BottomActions(controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.isDark,
  });

  final OnboardingController controller;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        0,
      ),
      child: Obx(() {
        final step = controller.currentStep.value;
        return Row(
          children: [
            SizedBox(
              width: 44,
              child: step == 0
                  ? const SizedBox.shrink()
                  : IconButton(
                      onPressed: controller.previousPage,
                      icon: const Icon(AppIcons.back),
                      color: AppColors.textSecondary(isDark),
                    ),
            ),
            Expanded(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: controller.progress,
                      minHeight: 6,
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.14),
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'onboarding_step_of'.trParams({
                      'current': '${step + 1}',
                      'total': '${OnboardingController.steps.length}',
                    }),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 64,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => controller.completeOnboarding(skipped: true),
                  child: Text(
                    'skip'.tr,
                    style: TextStyle(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      child: Obx(() {
        final isLast = controller.isLast;
        // Observe reactive fields used by canContinue.
        controller.examType.value;
        controller.selectedSubjects.length;
        controller.level.value;
        controller.attendedCourse.value;

        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: controller.nextPage,
            child: Text(
              isLast ? 'onboarding_start'.tr : 'continue'.tr,
            ),
          ),
        );
      }),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Column(
        children: [
          const Spacer(flex: 1),
          SoftCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            color: AppColors.accentFill(AppColors.sage, isDark),
            child: const AspectRatio(
              aspectRatio: 1.15,
              child: OnboardingIllustrationView(
                type: OnboardingIllustration.progress,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'onboarding_welcome_title'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'onboarding_welcome_desc'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  height: 1.5,
                ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

class _ExamTypeStep extends StatelessWidget {
  const _ExamTypeStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final baseStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
          height: 1.15,
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: '',
          subtitle: 'onboarding_exam_subtitle'.tr,
          titleWidget: Text.rich(
            TextSpan(
              style: baseStyle,
              children: [
                TextSpan(text: 'onboarding_exam_title_prefix'.tr),
                TextSpan(
                  text: 'onboarding_exam_title_brand'.tr,
                  style: baseStyle?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                TextSpan(text: 'onboarding_exam_title_suffix'.tr),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final selected = controller.examType.value;
          return Column(
            children: [
              for (final option in PrepCatalog.examTypes) ...[
                OnboardingOptionTile(
                  title: option.titleKey.tr,
                  subtitle: option.subtitleKey.tr,
                  icon: option.icon,
                  accent: option.accent,
                  enabled: option.enabled,
                  disabledBadge:
                      option.enabled ? null : 'onboarding_exam_coming_soon'.tr,
                  selected: selected == option.type,
                  onTap: () => controller.selectExamType(option.type),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _SubjectsStep extends StatelessWidget {
  const _SubjectsStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_subjects_title'.tr,
          subtitle: 'onboarding_subjects_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final selected = controller.selectedSubjects;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final subject in PrepCatalog.subjects)
                OnboardingChipOption(
                  label: subject.titleKey.tr,
                  icon: subject.icon,
                  accent: subject.accent,
                  selected: selected.contains(subject.id),
                  onTap: () => controller.toggleSubject(subject.id),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_level_title'.tr,
          subtitle: 'onboarding_level_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final selected = controller.level.value;
          return Column(
            children: [
              for (final option in PrepCatalog.levels) ...[
                OnboardingOptionTile(
                  title: option.titleKey.tr,
                  subtitle: option.subtitleKey.tr,
                  icon: option.icon,
                  accent: option.accent,
                  selected: selected == option.level,
                  onTap: () => controller.selectLevel(option.level),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _ExamDateStep extends StatelessWidget {
  const _ExamDateStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_date_title'.tr,
          subtitle: 'onboarding_date_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final date = controller.examDate.value;
          final days = controller.daysUntilExam;

          return SoftCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            color: AppColors.accentFill(AppColors.sky, isDark),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AppIcons.clock,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  date == null
                      ? 'onboarding_date_empty'.tr
                      : controller.formatExamDate(date),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                if (days != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'home_greeting_subtitle_countdown'
                        .trParams({'days': '$days'}),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary(isDark),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => controller.pickExamDate(context),
                    icon: const Icon(AppIcons.flag, size: 18),
                    label: Text(
                      date == null
                          ? 'onboarding_date_pick'.tr
                          : 'onboarding_date_change'.tr,
                    ),
                  ),
                ),
                if (date != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: controller.clearExamDate,
                    child: Text('onboarding_date_clear'.tr),
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.md),
        Text(
          'onboarding_date_optional_note'.tr,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
        ),
      ],
    );
  }
}

class _ScheduleStep extends StatelessWidget {
  const _ScheduleStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_schedule_title'.tr,
          subtitle: 'onboarding_schedule_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'onboarding_days_label'.tr,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Obx(() {
          final selected = controller.daysPerWeek.value;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final days in PrepCatalog.daysPerWeekOptions)
                _NumberChip(
                  label: '$days',
                  selected: selected == days,
                  onTap: () => controller.selectDaysPerWeek(days),
                ),
            ],
          );
        }),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'onboarding_minutes_label'.tr,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Obx(() {
          final selected = controller.minutesPerDay.value;
          return Column(
            children: [
              for (final minutes in PrepCatalog.minutesPerDayOptions) ...[
                OnboardingOptionTile(
                  title: 'onboarding_minutes_option'
                      .trParams({'minutes': '$minutes'}),
                  subtitle: 'onboarding_minutes_option_desc'.trParams({
                    'questions':
                        '${PrepCatalog.questionsForMinutes(minutes)}',
                  }),
                  icon: AppIcons.timer,
                  accent: AppColors.primary,
                  selected: selected == minutes,
                  onTap: () => controller.selectMinutesPerDay(minutes),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        Obx(() {
          return SoftCard(
            color: AppColors.accentFill(AppColors.peach, isDark),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'onboarding_schedule_summary'.trParams({
                'days': '${controller.daysPerWeek.value}',
                'minutes': '${controller.minutesPerDay.value}',
              }),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
            ),
          );
        }),
      ],
    );
  }
}

class _ScoresStep extends StatelessWidget {
  const _ScoresStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_scores_title'.tr,
          subtitle: 'onboarding_scores_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          return _ScoreSliderCard(
            title: 'onboarding_target_score_label'.tr,
            value: controller.targetScore.value,
            accent: AppColors.primary,
            icon: AppIcons.target,
            onChanged: controller.setTargetScore,
          );
        }),
        const SizedBox(height: AppSpacing.md),
        Obx(() {
          return _ScoreSliderCard(
            title: 'onboarding_estimated_score_label'.tr,
            value: controller.estimatedScore.value,
            accent: AppColors.secondary,
            icon: AppIcons.activity,
            onChanged: controller.setEstimatedScore,
          );
        }),
      ],
    );
  }
}

class _PriorCourseStep extends StatelessWidget {
  const _PriorCourseStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_course_title'.tr,
          subtitle: 'onboarding_course_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final selected = controller.attendedCourse.value;
          return Column(
            children: [
              OnboardingOptionTile(
                title: 'onboarding_course_yes'.tr,
                subtitle: 'onboarding_course_yes_desc'.tr,
                icon: AppIcons.teacher,
                accent: AppColors.primary,
                selected: selected == true,
                onTap: () => controller.selectAttendedCourse(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingOptionTile(
                title: 'onboarding_course_no'.tr,
                subtitle: 'onboarding_course_no_desc'.tr,
                icon: AppIcons.play,
                accent: AppColors.sageDark,
                selected: selected == false,
                onTap: () => controller.selectAttendedCourse(false),
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _LastPracticeStep extends StatelessWidget {
  const _LastPracticeStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_last_practice_title'.tr,
          subtitle: 'onboarding_last_practice_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final has = controller.hasLastPractice.value;
          return Column(
            children: [
              OnboardingOptionTile(
                title: 'onboarding_last_practice_yes'.tr,
                subtitle: 'onboarding_last_practice_yes_desc'.tr,
                icon: AppIcons.document,
                accent: AppColors.primary,
                selected: has,
                onTap: () => controller.setHasLastPractice(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingOptionTile(
                title: 'onboarding_last_practice_no'.tr,
                subtitle: 'onboarding_last_practice_no_desc'.tr,
                icon: AppIcons.close,
                accent: AppColors.sandDark,
                selected: !has,
                onTap: () => controller.setHasLastPractice(false),
              ),
              if (has) ...[
                const SizedBox(height: AppSpacing.lg),
                _ScoreSliderCard(
                  title: 'onboarding_last_practice_score_label'.tr,
                  value: controller.lastPracticeScore.value ?? 50,
                  accent: AppColors.skyDark,
                  icon: AppIcons.trendUp,
                  onChanged: controller.setLastPracticeScore,
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'onboarding_last_practice_optional_note'.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                      ),
                ),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _DiagnosticStep extends StatelessWidget {
  const _DiagnosticStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_diagnostic_title'.tr,
          subtitle: 'onboarding_diagnostic_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        SoftCard(
          color: AppColors.accentFill(AppColors.sky, isDark),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.flash,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'onboarding_diagnostic_card_title'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'onboarding_diagnostic_card_desc'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      height: 1.4,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final wants = controller.wantsDiagnostic.value;
          return Column(
            children: [
              OnboardingOptionTile(
                title: 'onboarding_diagnostic_yes'.tr,
                subtitle: 'onboarding_diagnostic_yes_desc'.tr,
                icon: AppIcons.play,
                accent: AppColors.primary,
                selected: wants,
                onTap: () => controller.setWantsDiagnostic(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingOptionTile(
                title: 'onboarding_diagnostic_skip'.tr,
                subtitle: 'onboarding_diagnostic_skip_desc'.tr,
                icon: AppIcons.forward,
                accent: AppColors.sageDark,
                selected: !wants,
                onTap: () => controller.setWantsDiagnostic(false),
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      children: [
        OnboardingStepHeader(
          title: 'onboarding_summary_title'.tr,
          subtitle: 'onboarding_summary_subtitle'.tr,
        ),
        const SizedBox(height: AppSpacing.lg),
        Obx(() {
          final exam = PrepCatalog.examTypes.firstWhereOrNull(
            (e) => e.type == controller.examType.value,
          );
          final level = PrepCatalog.levels.firstWhereOrNull(
            (e) => e.level == controller.level.value,
          );
          final subjects = PrepCatalog.subjects
              .where((s) => controller.selectedSubjects.contains(s.id))
              .map((s) => s.titleKey.tr)
              .join(', ');
          final date = controller.examDate.value;
          final course = controller.attendedCourse.value;
          final lastScore = controller.hasLastPractice.value
              ? controller.lastPracticeScore.value
              : null;

          return Column(
            children: [
              OnboardingSummaryRow(
                label: 'onboarding_summary_exam'.tr,
                value: exam?.titleKey.tr ?? '—',
                icon: AppIcons.school,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_date'.tr,
                value: date == null
                    ? 'onboarding_date_empty'.tr
                    : controller.formatExamDate(date),
                icon: AppIcons.clock,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_subjects'.tr,
                value: subjects.isEmpty ? '—' : subjects,
                icon: AppIcons.books,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_level'.tr,
                value: level?.titleKey.tr ?? '—',
                icon: AppIcons.activity,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_schedule'.tr,
                value: 'onboarding_summary_schedule_value'.trParams({
                  'days': '${controller.daysPerWeek.value}',
                  'minutes': '${controller.minutesPerDay.value}',
                }),
                icon: AppIcons.timer,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_scores'.tr,
                value: 'onboarding_summary_scores_value'.trParams({
                  'target': '${controller.targetScore.value}',
                  'current': '${controller.estimatedScore.value}',
                }),
                icon: AppIcons.target,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_course'.tr,
                value: course == null
                    ? '—'
                    : (course
                        ? 'onboarding_course_yes'.tr
                        : 'onboarding_course_no'.tr),
                icon: AppIcons.teacher,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_last_practice'.tr,
                value: lastScore == null
                    ? 'onboarding_last_practice_no'.tr
                    : 'onboarding_score_points'
                        .trParams({'score': '$lastScore'}),
                icon: AppIcons.document,
              ),
              const SizedBox(height: AppSpacing.sm),
              OnboardingSummaryRow(
                label: 'onboarding_summary_diagnostic'.tr,
                value: controller.wantsDiagnostic.value
                    ? 'onboarding_diagnostic_yes'.tr
                    : 'onboarding_diagnostic_skip'.tr,
                icon: AppIcons.flash,
              ),
              const SizedBox(height: AppSpacing.lg),
              SoftCard(
                color: AppColors.accentFill(AppColors.sage, isDark),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(AppIcons.flash, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        controller.wantsDiagnostic.value
                            ? 'onboarding_summary_ready_diagnostic'.tr
                            : 'onboarding_summary_ready_note'.tr,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _ScoreSliderCard extends StatelessWidget {
  const _ScoreSliderCard({
    required this.title,
    required this.value,
    required this.accent,
    required this.icon,
    required this.onChanged,
  });

  final String title;
  final int value;
  final Color accent;
  final IconData icon;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      color: AppColors.accentFill(accent, isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Text(
                'onboarding_score_points'.trParams({'score': '$value'}),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
              ),
            ],
          ),
          Slider(
            value: value.toDouble(),
            min: PrepCatalog.scoreMin.toDouble(),
            max: PrepCatalog.scoreMax.toDouble(),
            divisions: PrepCatalog.scoreMax - PrepCatalog.scoreMin,
            activeColor: accent,
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}

class _NumberChip extends StatelessWidget {
  const _NumberChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border(isDark),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: selected
                    ? Colors.white
                    : Theme.of(context).textTheme.titleSmall?.color,
              ),
        ),
      ),
    );
  }
}
