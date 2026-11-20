import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_empty_state.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_screen_background.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/dashboard_header.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_achievements_grid.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_action_grid.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_alerts_strip.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_banners_carousel.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_daily_missions.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_exam_plan_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_overall_progress.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_primary_cta.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_readiness_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_stats_panel.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_weak_topics.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomPad = FloatingBottomNav.clearanceHeight +
        AppSpacing.xxl +
        MediaQuery.paddingOf(context).bottom;

    return AppScreenBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HomeAppBar(),
          Expanded(
            child: Obx(
              () => AppSkeletonizer(
                enabled: controller.isLoading.value,
                child: AppRefreshIndicator(
                  onRefresh: controller.refreshDashboard,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      if (controller.loadFailed.value &&
                          !controller.isLoading.value &&
                          !controller.hasLocalDashboard)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            icon: AppIcons.danger,
                            title: 'home_load_error_title'.tr,
                            message: 'home_load_error_desc'.tr,
                            actionLabel: 'empty_refresh'.tr,
                            onAction: controller.refreshDashboard,
                            scrollable: false,
                            bottomPadding: bottomPad,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.md,
                            AppSpacing.screenHorizontal,
                            bottomPad,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate(
                              const [
                                // Glance: alert → stats → exam countdown → continue → readiness → progress
                                HomeAlertsStrip(),
                                HomeStatsPanel(),
                                SizedBox(height: AppSpacing.sm),
                                HomeExamPlanCard(),
                                SizedBox(height: AppSpacing.sm),
                                HomePrimaryCta(),
                                SizedBox(height: AppSpacing.sm),
                                HomeReadinessCard(),
                                SizedBox(height: AppSpacing.md),
                                HomeOverallProgress(),
                                SizedBox(height: AppSpacing.lg),
                                // Focus: missions + weak topics only
                                HomeDailyMissions(),
                                SizedBox(height: AppSpacing.md),
                                HomeWeakTopics(),
                                SizedBox(height: AppSpacing.lg),
                                // Navigate: shortcuts → promo → badge
                                HomeActionGrid(),
                                SizedBox(height: AppSpacing.md),
                                HomeBannersCarousel(),
                                HomeAchievementsGrid(),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
