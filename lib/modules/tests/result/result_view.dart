import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_screen_background.dart';
import 'package:hazirol_mobile/core/widgets/dot_pattern_painter.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/tests/result/result_answers_review.dart';
import 'package:hazirol_mobile/modules/tests/result/result_controller.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_celebration_overlay.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_score_card.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_stats_grid.dart';
import 'package:hazirol_mobile/modules/tests/widgets/result_subject_scores.dart';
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
    final hasUnanswered = controller.unansweredCount > 0;
    var stagger = 0;

    return AppScreenBackground(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                result.topicTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: result.fromHistory
                  ? AppBackButton(onPressed: controller.backToTests)
                  : null,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(AppIcons.share),
                  tooltip: 'test_result_share'.tr,
                  onPressed: () => controller.openShareSheet(context),
                ),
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
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.md,
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                    ),
                    children: [
                      _ResultStagger(
                        index: stagger++,
                        child: ResultScoreCard(
                          scorePercent: result.scorePercent,
                          correctCount: result.correctCount,
                          wrongCount: result.wrongCount,
                          unansweredCount: controller.unansweredCount,
                          totalQuestions: result.totalQuestions,
                        ),
                      ),
                      if (result.countsTowardProgress &&
                          result.earnedStars > 0) ...[
                        const SizedBox(height: AppSpacing.md),
                        _ResultStagger(
                          index: stagger++,
                          child: ResultStarsFeedback(result: result),
                        ),
                      ],
                      if (!result.fromHistory) ...[
                        const SizedBox(height: AppSpacing.md),
                        _ResultStagger(
                          index: stagger++,
                          child: ResultXpFeedback(
                            result: result,
                            rankLabel: controller.rankLabel,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _ResultStagger(
                        index: stagger++,
                        child: ResultStatsGrid(
                          durationLabel: controller.durationLabel,
                          totalQuestions: result.totalQuestions,
                        ),
                      ),
                      if (result.subjectScores.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        _ResultStagger(
                          index: stagger++,
                          child: ResultSubjectScores(
                            scores: result.subjectScores,
                            subjectLabel: controller.subjectLabel,
                          ),
                        ),
                      ],
                      if (controller.reviewItems.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _ResultStagger(
                          index: stagger++,
                          child: ResultAnswersReview(
                            items: controller.reviewItems,
                            onLockedExplanation:
                                controller.openExplanationPaywall,
                          ),
                        ),
                      ],
                      if (isFresh) ...[
                        const SizedBox(height: AppSpacing.md),
                        _ResultStagger(
                          index: stagger++,
                          child: const _FreshResultNote(),
                        ),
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
                    child: _ResultFooterActions(
                      fromHistory: result.fromHistory,
                      hasUnanswered: hasUnanswered,
                      wrongCount: controller.wrongCount,
                      onReviewUnanswered: controller.reviewUnanswered,
                      onRetryMistakes: controller.retryMistakes,
                      onRetry: controller.retry,
                      onBackToTests: controller.backToTests,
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
      ),
    );
  }
}

/// One primary + one secondary CTA — no home duplicate (AppBar owns home).
class _ResultFooterActions extends StatelessWidget {
  const _ResultFooterActions({
    required this.fromHistory,
    required this.hasUnanswered,
    required this.wrongCount,
    required this.onReviewUnanswered,
    required this.onRetryMistakes,
    required this.onRetry,
    required this.onBackToTests,
  });

  final bool fromHistory;
  final bool hasUnanswered;
  final int wrongCount;
  final VoidCallback onReviewUnanswered;
  final VoidCallback onRetryMistakes;
  final VoidCallback onRetry;
  final VoidCallback onBackToTests;

  @override
  Widget build(BuildContext context) {
    if (fromHistory) {
      return AppButton(
        label: 'test_result_back_to_tests'.tr,
        onPressed: onBackToTests,
      );
    }

    if (hasUnanswered) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'test_result_review_unanswered'.tr,
            onPressed: onReviewUnanswered,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'test_result_retry'.tr,
                  isOutlined: true,
                  onPressed: onRetry,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'test_result_back_to_tests'.tr,
                  isOutlined: true,
                  onPressed: onBackToTests,
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (wrongCount > 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'test_result_retry_mistakes'
                .trParams({'count': '$wrongCount'}),
            onPressed: onRetryMistakes,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'test_result_retry'.tr,
                  isOutlined: true,
                  onPressed: onRetry,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'test_result_back_to_tests'.tr,
                  isOutlined: true,
                  onPressed: onBackToTests,
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(
          label: 'test_result_retry'.tr,
          onPressed: onRetry,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'test_result_back_to_tests'.tr,
          isOutlined: true,
          onPressed: onBackToTests,
        ),
      ],
    );
  }
}

class _ResultStagger extends StatefulWidget {
  const _ResultStagger({
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<_ResultStagger> createState() => _ResultStaggerState();
}

class _ResultStaggerState extends State<_ResultStagger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curve);
    final delayMs = (40 + widget.index * 55).clamp(0, 500);
    Future<void>.delayed(Duration(milliseconds: delayMs), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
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

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'diagnostic_result_title'.tr,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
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
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: isDark ? 0.22 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill,
                                  ),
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
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMd,
                                ),
                              ),
                              child: const Icon(
                                AppIcons.target,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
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
                                  const SizedBox(height: AppSpacing.xs / 2),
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
                          const SizedBox(width: AppSpacing.sm + 2),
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm + 4,
      ),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 18),
          const SizedBox(height: AppSpacing.sm - 2),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: AppSpacing.xs / 2),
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
