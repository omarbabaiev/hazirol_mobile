import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/data/models/leaderboard_models.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_period.dart';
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            MediaQuery.paddingOf(context).top + AppSpacing.lg,
            AppSpacing.screenHorizontal,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'leaderboard'.tr,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Obx(
                          () => Text(
                            controller.subtitleKey.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: secondaryText,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Obx(() {
                    final period = controller.selectedPeriod.value;
                    final rank = controller.dataFor(period).currentUser.rank;
                    return Text(
                      rank > 0 ? '#$rank' : '—',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            height: 1.1,
                          ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Obx(
                () => LeaderboardPeriodTabs(
                  selected: controller.selectedPeriod.value,
                  onChanged: controller.setPeriod,
                ),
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
            children: LeaderboardRange.values
                .map(
                  (period) => _LeaderboardPeriodPage(period: period),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _LeaderboardPeriodPage extends GetView<LeaderboardController> {
  final LeaderboardRange period;

  const _LeaderboardPeriodPage({required this.period});

  static const _placeholders = <LeaderboardEntry>[
    LeaderboardEntry(rank: 1, name: 'Aynur', points: 1280, rankLabel: 'Qızıl'),
    LeaderboardEntry(rank: 2, name: 'Kamran', points: 980, rankLabel: 'Gümüş'),
    LeaderboardEntry(rank: 3, name: 'Lalə', points: 860, rankLabel: 'Bürünc'),
    LeaderboardEntry(rank: 4, name: 'Tural', points: 640),
    LeaderboardEntry(rank: 5, name: 'Nigar', points: 510),
    LeaderboardEntry(rank: 6, name: 'Elvin', points: 420),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppRefreshIndicator(
        onRefresh: () => controller.refreshPeriod(period),
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (controller.showSkeletonFor(period)) {
      return _skeleton();
    }
    if (controller.showErrorFor(period)) {
      return AppEmptyState(
        icon: AppIcons.ranking,
        title: 'error_generic'.tr,
        actionLabel: 'retry'.tr,
        onAction: () => controller.refreshPeriod(period),
        bottomPadding: FloatingBottomNav.clearanceHeight,
      );
    }

    final data = controller.dataFor(period);
    if (data.entries.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.ranking,
        title: 'empty_leaderboard_title'.tr,
        message: 'empty_leaderboard_desc'.tr,
        bottomPadding: FloatingBottomNav.clearanceHeight,
      );
    }
    return _buildList();
  }

  Widget _skeleton() {
    return AppSkeletonizer(
      enabled: true,
      child: SingleChildScrollView(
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
              topThree: _placeholders.take(3).toList(),
              initialFor: controller.initialFor,
            ),
            const SizedBox(height: AppSpacing.lg),
            _Board(
              entries: _placeholders.skip(3).toList(),
              initialFor: controller.initialFor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    final data = controller.dataFor(period);
    final podium = controller.topThreeFor(period);
    final rest = controller.restFor(period);
    final me = data.currentUser;
    final showMine = me.rank > 0;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              showMine ? AppSpacing.md : FloatingBottomNav.clearanceHeight,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (podium.isNotEmpty) ...[
                  LeaderboardPodium(
                    topThree: podium,
                    initialFor: controller.initialFor,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _Board(
                  entries: rest,
                  initialFor: controller.initialFor,
                ),
              ],
            ),
          ),
        ),
        if (showMine)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              FloatingBottomNav.clearanceHeight,
            ),
            child: LeaderboardMineBar(
              entry: me,
              entries: data.entries,
              initial: controller.initialFor(me.label),
            ),
          ),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.entries,
    required this.initialFor,
  });

  final List<LeaderboardEntry> entries;
  final String Function(String name) initialFor;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          LeaderboardListItem(
            entry: entries[i],
            initial: initialFor(entries[i].label),
          ),
        ],
      ],
    );
  }
}
