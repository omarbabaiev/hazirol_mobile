import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_back_button.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/data/models/gamification_models.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';
import 'package:hazirol_mobile/modules/xp_history/xp_history_controller.dart';

class XpHistoryView extends GetView<XpHistoryController> {
  const XpHistoryView({super.key});

  static final _placeholders = List.generate(
    8,
    (_) => XpEntry(
      reason: 'TOPIC_QUIZ_COMPLETED',
      amount: 10,
      occurredAt: DateTime(2026),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('xp_history_title'.tr),
        leading: AppBackButton(onPressed: Get.back),
      ),
      body: Obx(() {
        final entries = controller.entries.toList();
        final loading = controller.isLoading.value && entries.isEmpty;

        if (!loading && entries.isEmpty) {
          return AppRefreshIndicator(
            onRefresh: controller.refreshAll,
            child: controller.loadError.value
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
                  ),
          );
        }

        final items = loading ? _placeholders : entries;
        final showFooter = controller.isLoadingMore.value;

        return AppRefreshIndicator(
          onRefresh: controller.refreshAll,
          child: AppSkeletonizer(
            enabled: loading,
            child: ListView.separated(
              controller: controller.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xxl,
              ),
              itemCount: items.length + 1 + (showFooter ? 1 : 0),
              separatorBuilder: (_, i) => SizedBox(
                height: i == 0 ? AppSpacing.lg : AppSpacing.sm,
              ),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _TotalXpCard(
                    totalXp: controller.totalXp,
                    rankLabel: controller.rankLabel,
                  );
                }
                if (index > items.length) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(child: AppLoadingIndicator(size: 24)),
                  );
                }
                final entry = items[index - 1];
                return _XpEntryTile(
                  title: controller.reasonLabel(entry.reason),
                  date: entry.occurredAt == null
                      ? ''
                      : controller.formatDate(entry.occurredAt!),
                  amount: entry.amount,
                );
              },
            ),
          ),
        );
      }),
    );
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
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(AppIcons.flash, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.md),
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
                const SizedBox(height: 2),
                Text(
                  'xp_history_amount'.trParams({'xp': '$totalXp'}),
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    letterSpacing: -0.5,
                  ),
                ),
                if (rankLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    rankLabel,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _XpEntryTile extends StatelessWidget {
  final String title;
  final String date;
  final int amount;

  const _XpEntryTile({
    required this.title,
    required this.date,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final positive = amount >= 0;

    return PremiumCard(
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
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (date.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    date,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary(isDark),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            positive ? '+$amount XP' : '$amount XP',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: positive ? AppColors.primary : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
