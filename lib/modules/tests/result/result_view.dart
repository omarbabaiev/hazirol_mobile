import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/dot_pattern_painter.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/tests/result/result_answers_review.dart';
import 'package:hazirol_mobile/modules/tests/result/result_controller.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_celebration_overlay.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_question_times.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_score_card.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_stats_grid.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_stars_feedback.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_xp_feedback.dart';

class ResultView extends GetView<ResultController> {
  const ResultView({super.key});

  @override
  Widget build(BuildContext context) {
    if (controller.isOnboardingDiagnostic) {
      return const _DiagnosticResultView();
    }

    final result = controller.result;
    final isFresh = result.mode == SessionMode.startFresh;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('test_result_title'.tr),
                Text(
                  result.topicTitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.lightTextSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
            automaticallyImplyLeading: result.fromHistory,
            actions: [
              IconButton(
                icon: const Icon(AppIcons.home),
                tooltip: 'home'.tr,
                onPressed: controller.goHome,
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                    vertical: AppSpacing.lg,
                  ),
                  children: [
                    ResultScoreCard(
                      scorePercent: result.scorePercent,
                      correctCount: result.correctCount,
                      totalQuestions: result.totalQuestions,
                      topicTitle: result.topicTitle,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ResultStarsFeedback(result: result),
                    if (result.countsTowardProgress && result.earnedStars > 0)
                      const SizedBox(height: AppSpacing.md),
                    if (!result.fromHistory)
                      ResultXpFeedback(
                        result: result,
                        rankLabel: controller.rankLabel,
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    ResultStatsGrid(
                      correctCount: result.correctCount,
                      wrongCount: result.wrongCount,
                      durationLabel: controller.durationLabel,
                      totalQuestions: result.totalQuestions,
                      unansweredCount: controller.unansweredCount,
                    ),
                    if (result.questionStats.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      ResultQuestionTimes(questionStats: result.questionStats),
                    ],
                    if (controller.reviewItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      ResultAnswersReview(
                        items: controller.reviewItems,
                        onLockedExplanation: controller.openExplanationPaywall,
                      ),
                    ],
                    if (isFresh) ...[
                      const SizedBox(height: AppSpacing.md),
                      const _FreshResultNote(),
                    ],
                  ],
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
                  child: Column(
                    children: [
                      if (controller.unansweredCount > 0) ...[
                        AppButton(
                          label: 'test_result_review_unanswered'.tr,
                          onPressed: controller.reviewUnanswered,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      AppButton(
                        label: 'test_result_retry'.tr,
                        onPressed: controller.retry,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'test_result_back_to_tests'.tr,
                              isOutlined: true,
                              onPressed: controller.backToTests,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: 'home'.tr,
                              isOutlined: true,
                              onPressed: controller.goHome,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ResultCelebrationOverlay(
          active: result.isGreatScore && !result.fromHistory,
        ),
      ],
    );
  }
}

class _DiagnosticResultView extends GetView<ResultController> {
  const _DiagnosticResultView();

  @override
  Widget build(BuildContext context) {
    final result = controller.result;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final score = result.scorePercent;
    final accent = _accentForScore(score);
    final target = controller.targetScore;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.homeBackgroundGradientDark
              : AppColors.homeBackgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'diagnostic_result_title'.tr,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                  ),
                  children: [
                    SoftCard(
                      color: accent.withValues(alpha: isDark ? 0.35 : 0.88),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: DotPatternPainter(
                                dotColor:
                                    (isDark ? Colors.white : AppColors.primary)
                                        .withValues(alpha: 0.06),
                              ),
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                'diagnostic_result_score_label'.tr,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary(isDark),
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TweenAnimationBuilder<int>(
                                tween: IntTween(begin: 0, end: score),
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.easeOutCubic,
                                builder: (context, animated, _) {
                                  return Text(
                                    '$animated',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displayMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.primary,
                                          height: 1,
                                        ),
                                  );
                                },
                              ),
                              Text(
                                'diagnostic_result_score_unit'.tr,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary
                                      .withValues(alpha: isDark ? 0.22 : 0.12),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  controller.diagnosticLevelKey.tr,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                controller.diagnosticMessageKey.tr,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppColors.textSecondary(isDark),
                                      height: 1.45,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _DiagnosticStatTile(
                            label: 'test_result_correct'.tr,
                            value: '${result.correctCount}',
                            icon: AppIcons.check,
                            accent: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _DiagnosticStatTile(
                            label: 'test_result_wrong'.tr,
                            value: '${result.wrongCount}',
                            icon: AppIcons.close,
                            accent: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _DiagnosticStatTile(
                            label: 'test_result_duration'.tr,
                            value: controller.durationLabel,
                            icon: AppIcons.timer,
                            accent: AppColors.skyDark,
                          ),
                        ),
                      ],
                    ),
                    if (target != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      SoftCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                AppIcons.target,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'diagnostic_result_vs_target'.tr,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color:
                                              AppColors.textSecondary(isDark),
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'diagnostic_result_vs_target_value'
                                        .trParams({
                                      'current': '$score',
                                      'target': '$target',
                                    }),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SoftCard(
                      color: AppColors.accentFill(AppColors.sage, isDark),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(AppIcons.flash, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'diagnostic_result_plan_note'.tr,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.4,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                ),
                child: AppButton(
                  label: 'diagnostic_result_enter_app'.tr,
                  onPressed: controller.continueToApp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _accentForScore(int score) {
    if (score >= 80) return AppColors.sage;
    if (score >= 60) return AppColors.sky;
    if (score >= 40) return AppColors.peach;
    return AppColors.rose;
  }
}

class _DiagnosticStatTile extends StatelessWidget {
  const _DiagnosticStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _FreshResultNote extends StatelessWidget {
  const _FreshResultNote();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'start_fresh_info_title'.tr,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'test_result_fresh_note'.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
