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
import 'package:hazirol_mobile/modules/home/widgets/home_bento_hero.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_bento_metrics.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_daily_missions.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_overall_progress.dart';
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
                                // ─── 1. Glance: Alerts strip (if any) ───────────────────
                                RepaintBoundary(child: HomeAlertsStrip()),

                                // ─── 2. Bento Hero Card (2×1: Countdown + Continue) ─────
                                RepaintBoundary(child: HomeBentoHero()),
                                SizedBox(height: AppSpacing.sm),

                                // ─── 3. Bento Twin Metrics (1×1: Streak & Readiness) ─────
                                RepaintBoundary(child: HomeBentoMetrics()),
                                SizedBox(height: AppSpacing.sm + 2),

                                // ─── 4. Quick Action Grid (2×2: Fənlər, Sınaq, Səhv, Saxla)
                                RepaintBoundary(child: HomeActionGrid()),
                                SizedBox(height: AppSpacing.lg),

                                // ─── 5. Focus: Missions + Weak topics ────────────────────
                                RepaintBoundary(child: HomeDailyMissions()),
                                SizedBox(height: AppSpacing.md),
                                RepaintBoundary(child: HomeWeakTopics()),
                                SizedBox(height: AppSpacing.lg),

                                // ─── 6. Progress & Horizons ──────────────────────────────
                                RepaintBoundary(child: HomeOverallProgress()),
                                SizedBox(height: AppSpacing.md),
                                RepaintBoundary(child: HomeBannersCarousel()),
                                RepaintBoundary(child: HomeAchievementsGrid()),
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
