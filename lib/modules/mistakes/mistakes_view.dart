import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_button.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/data/models/mistake_models.dart';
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
        Get.find<MistakesService>().mistakes.length;
        final selectedIndex = controller.selectedSubjectIndex.value;

        if (controller.items.isEmpty) {
          return _EmptyState(isDark: isDark);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
                AppSpacing.screenHorizontal,
                AppSpacing.md,
              ),
              child: AppSegmentedTabs(
                labels: controller.tabLabels,
                selectedIndex: selectedIndex,
                onChanged: controller.setSubjectIndex,
                trailing: [
                  for (var i = 0; i < MistakesController.subjects.length; i++)
                    _CountBadge(
                      count: controller.countFor(MistakesController.subjects[i]),
                      selected: i == selectedIndex,
                      isDark: isDark,
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                children: MistakesController.subjects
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
                child: AppButton(
                  label: 'mistakes_retry_all'.tr,
                  onPressed: controller.reviewAll,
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
      Get.find<MistakesService>().mistakes.length;
      final items = controller.itemsFor(subject);

      if (items.isEmpty) {
        return _EmptyState(isDark: isDark, filtered: true);
      }

      return ListView.separated(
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
            relativeTime: controller.relativeTime(item),
            visual: controller.visualFor(item),
            onTap: () => controller.reviewItem(item),
          );
        },
      );
    });
  }
}

class _MistakeCard extends StatelessWidget {
  final MistakeItem item;
  final String relativeTime;
  final (IconData, Color) visual;
  final VoidCallback onTap;

  const _MistakeCard({
    required this.item,
    required this.relativeTime,
    required this.visual,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final (icon, accent) = visual;
    final statusColor =
        item.isCorrected ? AppColors.primary : AppColors.error;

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
                  item.topicTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'mistakes_card_subtitle'.trParams({
                    'number': '${item.questionNumber}',
                    'time': relativeTime,
                  }),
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
                item.isCorrected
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
