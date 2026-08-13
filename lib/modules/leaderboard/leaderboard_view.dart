import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_list_item.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_period_tabs.dart';
import 'package:hazirol_mobile/modules/leaderboard/widgets/leaderboard_podium.dart';

class LeaderboardView extends GetView<LeaderboardController> {
  const LeaderboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Obx(
      () => AppSkeletonizer(
        enabled: controller.isLoading.value,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                MediaQuery.paddingOf(context).top + AppSpacing.sm,
                AppSpacing.screenHorizontal,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'leaderboard'.tr,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    controller.subtitleKey.tr,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LeaderboardPeriodTabs(
                    selected: controller.selectedPeriod.value,
                    onChanged: controller.setPeriod,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                physics: const BouncingScrollPhysics(
                  parent: PageScrollPhysics(),
                ),
                children: LeaderboardPeriod.values
                    .map(
                      (period) => _LeaderboardPeriodPage(period: period),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardPeriodPage extends GetView<LeaderboardController> {
  final LeaderboardPeriod period;

  const _LeaderboardPeriodPage({required this.period});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        0,
        AppSpacing.screenHorizontal,
        FloatingBottomNav.clearanceHeight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LeaderboardPodium(
            topThree: controller.topThreeFor(period),
            initialFor: controller.initialFor,
          ),
          const SizedBox(height: AppSpacing.lg),
          ...controller.restFor(period).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                  child: LeaderboardListItem(
                    entry: entry,
                    initial: controller.initialFor(entry.name),
                  ),
                ),
              ),
          LeaderboardListItem(
            entry: controller.currentUserEntryFor(period),
            initial: controller.initialFor(
              controller.currentUserEntryFor(period).name,
            ),
          ),
        ],
      ),
    );
  }
}
