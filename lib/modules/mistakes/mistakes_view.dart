import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/remote_image.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/mistakes/mistakes_controller.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';

class MistakesView extends GetView<MistakesController> {
  const MistakesView({super.key});

  static final _placeholders = List.generate(
    5,
    (i) => ExamMistake(
      questionId: 'placeholder_$i',
      text: 'Placeholder səhv sual mətni nümunəsi',
      options: const [],
      status: MistakesService.statusNotFixed,
      mistakeCount: 2,
      lastMistakeAt: DateTime(2026, 1, 12),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('mistakes_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        final selectedIndex = controller.selectedSubjectIndex.value;
        final keys = controller.subjectKeys;
        final summary = controller.summary;
        final hasAny =
            summary.notFixed + summary.fixed > 0 || controller.items.isNotEmpty;
        final loadingEmpty =
            controller.isLoading.value && !hasAny && controller.hasAccount;

        if (!controller.hasAccount) {
          return AppEmptyState(
            icon: AppIcons.lock,
            title: 'mistakes_title'.tr,
            message: 'subjects_login_desc'.tr,
            actionLabel: 'login'.tr,
            onAction: () => Get.toNamed(AppRoutes.login),
          );
        }

        if (!hasAny && !loadingEmpty) {
          return AppRefreshIndicator(
            onRefresh: controller.load,
            child: AppEmptyState(
              icon: AppIcons.check,
              title: 'mistakes_empty_title'.tr,
              message: 'mistakes_empty_desc'.tr,
              actionLabel: 'mistakes_start_test'.tr,
              onAction: () => Get.toNamed(AppRoutes.startFresh),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
              ),
              child: AppSegmentedTabs(
                labels: controller.tabLabels,
                selectedIndex: selectedIndex.clamp(0, keys.length - 1),
                onChanged: controller.setSubjectIndex,
                scrollable: true,
                trailing: [
                  for (var i = 0; i < keys.length; i++)
                    _CountBadge(
                      count: controller.countFor(keys[i]),
                      selected: i == selectedIndex,
                      isDark: isDark,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                0,
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  for (final value in const [
                    MistakesService.statusNotFixed,
                    MistakesService.statusFixed,
                  ]) ...[
                    if (value != MistakesService.statusNotFixed)
                      const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _StatusFilterChip(
                        label: value == MistakesService.statusFixed
                            ? 'mistakes_status_fixed'.tr
                            : 'mistakes_status_open'.tr,
                        selected: controller.status.value == value,
                        isDark: isDark,
                        fixed: value == MistakesService.statusFixed,
                        onTap: () {
                          HapticHelper.selection();
                          controller.setStatus(value);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                children: keys
                    .map(
                      (subject) => _MistakesSubjectPage(
                        subject: subject,
                        placeholders: _placeholders,
                      ),
                    )
                    .toList(),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppButton(
                      label: 'mistakes_retry_all'.tr,
                      onPressed: controller.reviewAll,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: controller.reviewWeakTopics,
                      child: Text('mistakes_weak_topics'.tr),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final bool fixed;
  final VoidCallback onTap;

  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.fixed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = fixed ? AppColors.primary : AppColors.error;
    final activeSoft = isDark
        ? active.withValues(alpha: 0.22)
        : active.withValues(alpha: 0.12);
    final idle = isDark ? AppColors.darkInput : AppColors.lightInput;

    return ScalePress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: selected ? activeSoft : idle,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: selected
                ? active.withValues(alpha: isDark ? 0.55 : 0.45)
                : AppColors.border(isDark).withValues(alpha: 0.7),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: selected
                    ? (isDark && fixed ? AppColors.primaryLight : active)
                    : AppColors.textSecondary(isDark),
              ),
        ),
      ),
    );
  }
}

class _MistakesSubjectPage extends GetView<MistakesController> {
  final String subject;
  final List<ExamMistake> placeholders;

  const _MistakesSubjectPage({
    required this.subject,
    required this.placeholders,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.itemsFor(subject);
      final loading = controller.isLoading.value && items.isEmpty;

      if (!loading && items.isEmpty) {
        return AppRefreshIndicator(
          onRefresh: controller.load,
          child: AppEmptyState(
            icon: AppIcons.check,
            title: 'mistakes_empty_filter_title'.tr,
            message: 'mistakes_empty_filter_desc'.tr,
            actionLabel: 'mistakes_start_test'.tr,
            onAction: () => Get.toNamed(AppRoutes.startFresh),
          ),
        );
      }

      final list = loading ? placeholders : items;

      return AppRefreshIndicator(
        onRefresh: controller.load,
        child: AppSkeletonizer(
          enabled: loading,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = list[index];
              return _MistakeCard(
                item: item,
                title: controller.titleFor(item),
                subject: controller.subjectNameFor(item),
                topic: controller.topicNameFor(item),
                timeLabel: controller.relativeTime(item),
                visual: controller.visualFor(item),
                onTap: loading ? () {} : () => _showDetails(item),
              );
            },
          ),
        ),
      );
    });
  }

  void _showDetails(ExamMistake item) {
    showAppSheet<void>(
      builder: (_) => _MistakeDetailSheet(
        item: item,
        reviewSchedule: controller.reviewScheduleLabel(item),
        onReview: item.isFixed
            ? null
            : () {
                Get.back();
                controller.reviewItem(item);
              },
      ),
    );
  }
}

class _MistakeDetailSheet extends StatelessWidget {
  final ExamMistake item;
  final String reviewSchedule;
  final VoidCallback? onReview;

  const _MistakeDetailSheet({
    required this.item,
    required this.reviewSchedule,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                item.text,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
              ),
              RemoteImage(url: item.imageUrl),
              const SizedBox(height: AppSpacing.md),
              for (final option in item.options)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.sm + 2),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkInput : AppColors.lightInput,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: AppColors.border(isDark)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${option.label}.',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(option.text),
                            RemoteImage(url: option.imageUrl, maxHeight: 120),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (reviewSchedule.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.18 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Row(
                    children: [
                      const Icon(AppIcons.clock,
                          size: 17, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          reviewSchedule,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                'mistakes_detail_result_hint'.tr,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary(isDark),
                  height: 1.35,
                ),
              ),
              if (onReview != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'mistakes_review_subject'.tr,
                  onPressed: onReview,
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: Get.back,
                child: Text('close'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  final ExamMistake item;
  final String title;
  final String? subject;
  final String? topic;
  final String timeLabel;
  final (IconData, Color) visual;
  final VoidCallback onTap;

  const _MistakeCard({
    required this.item,
    required this.title,
    required this.subject,
    required this.topic,
    required this.timeLabel,
    required this.visual,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final (icon, accent) = visual;
    final chipLabel = topic ?? subject;
    final showSubjectBesideTopic =
        topic != null && subject != null && topic != subject;
    final countLabel = 'mistakes_count_times'.trParams({
      'count': '${item.mistakeCount}',
    });

    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentFillStrong(accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, color: _iconColor(accent, isDark), size: 24),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (title != item.text) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      height: 1.35,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (chipLabel != null)
                      _MetaChip(label: chipLabel, isDark: isDark),
                    if (showSubjectBesideTopic)
                      _MetaChip(
                        label: subject!,
                        isDark: isDark,
                        muted: true,
                      ),
                    _MetaChip(
                      label: countLabel,
                      isDark: isDark,
                      muted: true,
                    ),
                    if (timeLabel.isNotEmpty)
                      Text(
                        timeLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary(isDark),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool muted;

  const _MetaChip({
    required this.label,
    required this.isDark,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    const tint = AppColors.primary;
    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: muted
            ? (isDark ? AppColors.darkInput : AppColors.lightInput)
            : (isDark
                ? tint.withValues(alpha: 0.18)
                : tint.withValues(alpha: 0.1)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: muted
                  ? AppColors.textSecondary(isDark)
                  : (isDark
                      ? AppColors.primaryLight
                      : AppColors.primaryDark),
            ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  final bool selected;
  final bool isDark;

  const _CountBadge({
    required this.count,
    required this.selected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.22)
            : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
        borderRadius: BorderRadius.circular(99),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: selected
              ? Colors.white
              : (isDark ? AppColors.darkTextSecondary : AppColors.primaryDark),
        ),
      ),
    );
  }
}

Color _iconColor(Color accent, bool isDark) {
  if (accent == AppColors.sage || accent == AppColors.sky) {
    return isDark ? AppColors.primaryLight : AppColors.primaryDark;
  }
  if (accent == AppColors.sand || accent == AppColors.peach) {
    return isDark ? AppColors.secondary : AppColors.secondaryDark;
  }
  if (accent == AppColors.lavender) {
    return isDark ? const Color(0xFFB8AEFF) : const Color(0xFF6B5CE0);
  }
  if (accent == AppColors.rose) return AppColors.error;
  return isDark ? AppColors.primaryLight : AppColors.primary;
}
