import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/modules/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/modules/onboarding/widgets/onboarding_intro.dart';
import 'package:hazirol_mobile/modules/onboarding/widgets/onboarding_option_tile.dart';

class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(OnboardingController());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final showIntro = controller.currentStep.value == 0;

      return Stack(
        children: [
          AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
                            SizedBox.shrink(),
                            _ExamTypeStep(),
                            _SubjectsStep(),
                            _LevelStep(),
                            _ScheduleStep(),
                          ],
                        ),
                      ),
                      _BottomActions(controller: controller),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (showIntro)
            Positioned.fill(
              child: OnboardingIntro(controller: controller),
            ),
        ],
      );
    });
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
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Obx(() {
                    if (controller.currentStep.value == 0) {
                      return const SizedBox(height: 40);
                    }
                    return AppBackButton(onPressed: controller.previousPage);
                  }),
                ),
              ),
              Expanded(
                child: _OnboardingProgressLabel(
                  controller: controller,
                  isDark: isDark,
                ),
              ),
              SizedBox(
                width: 72,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        controller.completeOnboarding(skipped: true),
                    child: Text(
                      'skip'.tr,
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.textSecondary(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _OnboardingProgressBar(controller: controller, isDark: isDark),
        ],
      ),
    );
  }
}

class _OnboardingProgressLabel extends StatelessWidget {
  const _OnboardingProgressLabel({
    required this.controller,
    required this.isDark,
  });

  final OnboardingController controller;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = OnboardingController.steps.length;

    return Obx(() {
      controller.currentStep.value;
      return AnimatedBuilder(
        animation: controller.pageController,
        builder: (context, _) {
          final page = _pageValue(controller);
          final current = page.round().clamp(0, total - 1) + 1;

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: Text(
              'onboarding_step_of'.trParams({
                'current': '$current',
                'total': '$total',
              }),
              key: ValueKey(current),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
          );
        },
      );
    });
  }
}

class _OnboardingProgressBar extends StatelessWidget {
  const _OnboardingProgressBar({
    required this.controller,
    required this.isDark,
  });

  final OnboardingController controller;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final total = OnboardingController.steps.length;

    return Obx(() {
      controller.currentStep.value;
      return AnimatedBuilder(
        animation: controller.pageController,
        builder: (context, _) {
          final page = _pageValue(controller);

          return Semantics(
            label: 'onboarding_step_of'.trParams({
              'current': '${page.round().clamp(0, total - 1) + 1}',
              'total': '$total',
            }),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: _OnboardingProgressSegment(
                        fill: (page - i + 1).clamp(0.0, 1.0),
                        isDark: isDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    });
  }
}

class _OnboardingProgressSegment extends StatelessWidget {
  const _OnboardingProgressSegment({
    required this.fill,
    required this.isDark,
  });

  final double fill;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
          ),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fill,
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: AppColors.primaryGradient),
            ),
          ),
        ],
      ),
    );
  }
}

double _pageValue(OnboardingController controller) {
  final pageController = controller.pageController;
  if (pageController.hasClients) {
    return pageController.page ?? controller.currentStep.value.toDouble();
  }
  return controller.currentStep.value.toDouble();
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

class _ExamTypeStep extends StatelessWidget {
  const _ExamTypeStep();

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
          title: 'onboarding_exam_lead'.tr,
          highlight: 'onboarding_exam_highlight'.tr,
          subtitle: 'onboarding_exam_subtitle'.tr,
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
          title: 'onboarding_subjects_lead'.tr,
          highlight: 'onboarding_subjects_highlight'.tr,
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
          title: 'onboarding_level_lead'.tr,
          highlight: 'onboarding_level_highlight'.tr,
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
          title: 'onboarding_schedule_lead'.tr,
          highlight: 'onboarding_schedule_highlight'.tr,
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
                    'questions': '${PrepCatalog.questionsForMinutes(minutes)}',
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
