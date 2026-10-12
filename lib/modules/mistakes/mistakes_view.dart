import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/core/widgets/remote_image.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/mistakes/mistakes_controller.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';

class MistakesView extends GetView<MistakesController> {
  const MistakesView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('mistakes_title'.tr),
        leading: AppBackButton(
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        final selectedIndex = controller.selectedSubjectIndex.value;
        final keys = controller.subjectKeys;
        final summary = controller.summary;
        final hasAny =
            summary.notFixed + summary.fixed > 0 || controller.items.isNotEmpty;

        if (!controller.hasAccount) {
          return _EmptyState(isDark: isDark);
        }
        if (!hasAny) {
          if (controller.isLoading.value) {
            return const Center(child: AppLoadingIndicator());
          }
          return AppRefreshIndicator(
            onRefresh: controller.load,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: constraints.maxHeight,
                  child: _EmptyState(isDark: isDark),
                ),
              ),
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
              child: Wrap(
                spacing: 8,
                children: [
                  for (final value in const [
                    MistakesService.statusNotFixed,
                    MistakesService.statusFixed,
                  ])
                    ChoiceChip(
                      label: Text(
                        value == MistakesService.statusFixed
                            ? 'mistakes_status_fixed'.tr
                            : 'mistakes_status_open'.tr,
                      ),
                      selected: controller.status.value == value,
                      onSelected: (_) {
                        HapticHelper.selection();
                        controller.setStatus(value);
                      },
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                children: keys
                    .map(
                      (subject) => _MistakesSubjectPage(subject: subject),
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

class _MistakesSubjectPage extends GetView<MistakesController> {
  final String subject;

  const _MistakesSubjectPage({required this.subject});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final items = controller.itemsFor(subject);

      if (items.isEmpty) {
        if (controller.isLoading.value) {
          return const Center(child: AppLoadingIndicator());
        }
        return AppRefreshIndicator(
          onRefresh: controller.load,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: constraints.maxHeight,
                child: _EmptyState(isDark: isDark, filtered: true),
              ),
            ),
          ),
        );
      }

      return AppRefreshIndicator(
        onRefresh: controller.load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
          ),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final item = items[index];
            return _MistakeCard(
              item: item,
              title: controller.titleFor(item),
              subtitle: controller.subtitleFor(item),
              visual: controller.visualFor(item),
              onTap: () => _showDetails(item),
            );
          },
        ),
      );
    });
  }

  void _showDetails(ExamMistake item) {
    showAppSheet<void>(
      builder: (_) => _MistakeDetailSheet(
        item: item,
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
  final VoidCallback? onReview;

  const _MistakeDetailSheet({required this.item, this.onReview});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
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
                    color: AppColors.surface(isDark),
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
  final String subtitle;
  final (IconData, Color) visual;
  final VoidCallback onTap;

  const _MistakeCard({
    required this.item,
    required this.title,
    required this.subtitle,
    required this.visual,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final (icon, accent) = visual;
    final statusColor = item.isFixed ? AppColors.primary : AppColors.error;

    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accentFillStrong(accent, isDark),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, color: _iconColor(accent), size: 24),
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
                  const SizedBox(height: 2),
                  Text(
                    item.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.isFixed
                    ? 'mistakes_status_fixed'.tr
                    : 'mistakes_status_open'.tr,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                AppIcons.chevronRight,
                color: AppColors.textSecondary(isDark).withValues(alpha: 0.7),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _iconColor(Color accent) {
    if (accent == AppColors.sage || accent == AppColors.sky) {
      return AppColors.primaryDark;
    }
    if (accent == AppColors.sand || accent == AppColors.peach) {
      return AppColors.secondaryDark;
    }
    if (accent == AppColors.lavender) return const Color(0xFF6B5CE0);
    if (accent == AppColors.rose) return AppColors.error;
    return AppColors.primary;
  }
}

class _EmptyState extends StatelessWidget {
  final bool isDark;
  final bool filtered;

  const _EmptyState({
    required this.isDark,
    this.filtered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.check,
              size: 56,
              color: AppColors.primary.withValues(alpha: 0.8),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              filtered
                  ? 'mistakes_empty_filter_title'.tr
                  : 'mistakes_empty_title'.tr,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              filtered
                  ? 'mistakes_empty_filter_desc'.tr
                  : 'mistakes_empty_desc'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary(isDark)),
            ),
          ],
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
            : (isDark ? AppColors.darkSurface : Colors.white),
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
