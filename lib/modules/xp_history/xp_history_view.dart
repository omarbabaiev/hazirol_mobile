import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_segmented_tabs.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/xp_history/xp_history_controller.dart';

class XpHistoryView extends GetView<XpHistoryController> {
  const XpHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomPad = AppSpacing.xxl + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text('xp_history_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: AppRefreshIndicator(
        onRefresh: controller.refreshAll,
        child: Obx(() {
          if (!controller.hasAccount) {
            return AppEmptyState(
              icon: AppIcons.lock,
              title: 'xp_history_title'.tr,
              message: 'catalog_login_required'.tr,
              actionLabel: 'login'.tr,
              onAction: () => Get.toNamed(AppRoutes.login),
            );
          }
          final allEntries = controller.entries.toList();
          final loading = controller.isLoading.value && allEntries.isEmpty;

          if (!loading && allEntries.isEmpty) {
            return controller.loadError.value
                ? AppEmptyState(
                    icon: AppIcons.danger,
                    title: 'xp_history_error'.tr,
                    actionLabel: 'store_retry'.tr,
                    onAction: controller.refreshAll,
                  )
                : AppEmptyState(
                    icon: AppIcons.flash,
                    title: 'xp_history_empty_title'.tr,
                    message: 'xp_history_empty_desc'.tr,
                  );
          }

          // Never display fabricated XP while a real history is loading.
          final visible = controller.visibleEntries;
          final showFooter = !loading && controller.isLoadingMore.value;
          final filterEmpty = !loading && visible.isEmpty;

          return AppSkeletonizer(
            enabled: loading,
            child: ListView.separated(
              controller: controller.scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                bottomPad,
              ),
              itemCount:
                  filterEmpty ? 3 : 2 + visible.length + (showFooter ? 1 : 0),
              separatorBuilder: (_, index) {
                if (index == 0) return const SizedBox(height: AppSpacing.md);
                if (index == 1) return const SizedBox(height: AppSpacing.md);
                return const SizedBox(height: AppSpacing.sm);
              },
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _TotalXpCard(
                    totalXp: controller.totalXp,
                    rankLabel: controller.rankLabel,
                  );
                }
                if (index == 1) {
                  return const _CategoryFilters();
                }

                if (filterEmpty) {
                  return SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.45,
                    child: AppEmptyState(
                      scrollable: false,
                      icon: controller.categoryIcon(
                        controller.selectedCategory.value,
                      ),
                      title: 'xp_filter_empty_title'.tr,
                      message: 'xp_filter_empty_desc'.tr,
                    ),
                  );
                }

                final entryIndex = index - 2;
                if (entryIndex >= visible.length) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(child: AppLoadingIndicator(size: 24)),
                  );
                }

                return _XpEntryTile(entry: visible[entryIndex]);
              },
            ),
          );
        }),
      ),
    );
  }
}

class _CategoryFilters extends GetView<XpHistoryController> {
  const _CategoryFilters();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final categories = XpHistoryController.filterCategories;
      final selected = controller.selectedCategory.value;
      final index =
          categories.indexOf(selected).clamp(0, categories.length - 1);

      return AppSegmentedTabs(
        labels: [
          for (final category in categories) controller.categoryLabel(category),
        ],
        selectedIndex: index,
        scrollable: true,
        onChanged: (i) => controller.setCategory(categories[i]),
      );
    });
  }
}

class _TotalXpCard extends StatelessWidget {
  final int totalXp;
  final String rankLabel;

  const _TotalXpCard({required this.totalXp, required this.rankLabel});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      showShadow: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md + 2,
      ),
      child: Row(
        children: [
          Icon(
            AppIcons.flash,
            size: 22,
            color: AppColors.primary.withValues(alpha: 0.9),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'xp_history_total'.tr,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary(isDark),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (rankLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    rankLabel,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            'xp_history_amount'.trParams({'xp': '$totalXp'}),
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _XpEntryTile extends GetView<XpHistoryController> {
  final XpEntry entry;

  const _XpEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final category = XpReasonCategory.fromReason(entry.reason);
    final secondary = AppColors.textSecondary(isDark);
    final positive = entry.amount >= 0;
    final meta = [
      controller.categoryLabel(category),
      if (entry.occurredAt != null) controller.formatDate(entry.occurredAt!),
    ].join(' · ');

    return PremiumCard(
      showShadow: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.reasonLabel(entry.reason),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            positive ? '+${entry.amount} XP' : '${entry.amount} XP',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: positive ? AppColors.primary : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
