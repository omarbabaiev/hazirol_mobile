import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/stats/stats_controller.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class StatsView extends GetView<StatsController> {
  const StatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text('stats_title'.tr)),
      body: AppRefreshIndicator(
        onRefresh: controller.refreshStats,
        child: Obx(() {
        final progress = Get.find<UserProgressService>();
        progress.progress.value;
        progress.profile.value;
        progress.overview.value;
        progress.weekStats.value;
        final next = controller.nextThreshold;
        final analytics = controller.analytics.value;
        final locked = controller.analyticsLocked.value;
        final predicted = controller.predictedScore;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          children: [
            if (controller.isGuest) ...[
              _GuestStatsBanner(isDark: isDark),
              const SizedBox(height: AppSpacing.md),
            ],
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.rankLabel.isNotEmpty
                        ? controller.rankLabel
                        : 'stats_xp_total'.trParams({'xp': '${controller.xp}'}),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    next == null
                        ? 'stats_xp_total'.trParams({'xp': '${controller.xp}'})
                        : 'stats_xp_progress'.trParams({
                            'current': '${controller.xp}',
                            'total': '$next',
                          }),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: controller.levelProgress,
                      minHeight: 8,
                      backgroundColor:
                          isDark ? AppColors.darkInput : AppColors.lightInput,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'stats_this_week'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'stats_questions'.tr,
                    value: '${controller.questionsThisWeek}',
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'stats_accuracy'.tr,
                    value: '${controller.weekAccuracy}%',
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'stats_time'.tr,
                    value: controller.studyTimeLabel,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'stats_active_days'.tr,
                    value: '${controller.activeDaysThisWeek}/7',
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            _ExamPrepCard(prep: controller.examPrep.value, isDark: isDark),
            const SizedBox(height: AppSpacing.lg),
            _RecentAttemptsSection(isDark: isDark),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'stats_subjects'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PremiumCard(
              child: Column(
                children: [
                  if (controller.subjectPercents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('—'),
                    ),
                  ...controller.subjectPercents.map((s) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${s.percent}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'stats_strongest'.trParams({
                      'subject': controller.strongestSubject,
                    }),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'stats_weakest'.trParams({
                      'subject': controller.weakestSubject,
                    }),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'stats_prediction'.tr,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    predicted == null
                        ? 'stats_prediction_insufficient'.tr
                        : '$predicted%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: predicted == null
                              ? AppColors.textSecondary(isDark)
                              : AppColors.primary,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (locked)
              _ActionRow(
                icon: AppIcons.lock,
                label: 'stats_analytics_locked'.tr,
                onTap: controller.openStore,
                isDark: isDark,
              )
            else if (analytics != null)
              PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'stats_analytics_title'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (analytics.percentile != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'stats_analytics_percentile'.trParams({
                          'pct': analytics.percentile!.round().toString(),
                        }),
                      ),
                    ],
                    if (analytics.averageScorePct != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'stats_analytics_average'.trParams({
                          'pct': analytics.averageScorePct!.round().toString(),
                        }),
                        style: TextStyle(
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                    ],
                    for (final s in analytics.subjects) ...[
                      const SizedBox(height: 6),
                      Text(
                        'stats_analytics_subject_speed'.trParams({
                          'subject': s.name,
                          'seconds': s.avgSecondsPerQuestion.round().toString(),
                        }),
                        style: TextStyle(
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            _ActionRow(
              icon: AppIcons.danger,
              label: 'stats_open_mistakes'.trParams({
                'count': '${controller.mistakesCount}',
              }),
              onTap: controller.openMistakes,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ActionRow(
              icon: AppIcons.clipboard,
              label: 'stats_open_mock'.tr,
              onTap: controller.openMockExam,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ActionRow(
              icon: AppIcons.cup,
              label: 'stats_open_leaderboard'.tr,
              onTap: controller.openLeaderboard,
              isDark: isDark,
            ),
          ],
        );
        }),
      ),
    );
  }
}

class _RecentAttemptsSection extends GetView<StatsController> {
  final bool isDark;

  const _RecentAttemptsSection({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final attempts = controller.recentAttempts;
      final openingId = controller.openingAttemptId.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'stats_recent_tests'.tr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              if (controller.hasMoreAttempts)
                TextButton(
                  onPressed: controller.toggleAllAttempts,
                  child: Text(
                    controller.showAllAttempts.value
                        ? 'stats_recent_show_less'.tr
                        : 'home_view_all'.tr,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: attempts.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'stats_recent_empty'.tr,
                      style: TextStyle(color: AppColors.textSecondary(isDark)),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < attempts.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            color: AppColors.textSecondary(isDark)
                                .withValues(alpha: 0.12),
                          ),
                        _AttemptRow(
                          title: controller.attemptTitle(attempts[i]),
                          subtitle: [
                            controller.attemptFormatLabel(attempts[i].format),
                            controller.attemptDateLabel(attempts[i]),
                          ].where((s) => s.isNotEmpty).join(' · '),
                          scorePercent:
                              attempts[i].scorePct.round().clamp(0, 100),
                          isLoading: openingId == attempts[i].attemptId,
                          isDark: isDark,
                          onTap: () => controller.openAttempt(attempts[i]),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      );
    });
  }
}

class _AttemptRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final int scorePercent;
  final bool isLoading;
  final bool isDark;
  final VoidCallback onTap;

  const _AttemptRow({
    required this.title,
    required this.subtitle,
    required this.scorePercent,
    required this.isLoading,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = scorePercent >= 80
        ? AppColors.sageDark
        : scorePercent >= 50
            ? AppColors.primary
            : AppColors.error;
    return InkWell(
      onTap: isLoading ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$scorePercent%',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(width: AppSpacing.xs),
            SizedBox(
              width: 20,
              height: 20,
              child: isLoading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : Icon(
                      AppIcons.chevronRight,
                      size: 20,
                      color: AppColors.textSecondary(isDark),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamPrepCard extends StatelessWidget {
  const _ExamPrepCard({required this.prep, required this.isDark});

  final ExamPrep? prep;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final data = prep;
    if (data == null || data.examDate == null) return const SizedBox.shrink();

    final date = data.examDate!;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    final todayItems = data.days.isEmpty ? const <PlanItem>[] : data.days.first.items;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: PremiumCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'exam_prep_title'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              data.active
                  ? 'exam_prep_days'.trParams({'days': '${data.daysLeft}'})
                  : 'exam_prep_starts'.trParams({'date': dateLabel}),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                  ),
            ),
            if (data.active && todayItems.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              for (final item in todayItems)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    item.done ? '✓ ${item.title}' : item.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: item.done ? AppColors.textSecondary(isDark) : null,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _StatTile({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDark;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ScalePress(
      onTap: onTap,
      child: PremiumCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              color: AppColors.textSecondary(isDark),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestStatsBanner extends StatelessWidget {
  final bool isDark;

  const _GuestStatsBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.12 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                ),
                child: const Icon(
                  AppIcons.lock,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'stats_guest_title'.tr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'stats_guest_desc'.tr,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            height: 1.3,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'login'.tr,
            onPressed: () => Get.toNamed(AppRoutes.login),
          ),
        ],
      ),
    );
  }
}
