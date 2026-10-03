import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/app_refresh_indicator.dart';
import 'package:hazirol_mobile/core/widgets/app_skeletonizer.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/home/widgets/dashboard_header.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_achievements_grid.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_action_grid.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_banners_carousel.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_overall_progress.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_stats_panel.dart';
import 'package:hazirol_mobile/modules/home/widgets/home_primary_cta.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(
      () => AppSkeletonizer(
        enabled: controller.isLoading.value,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: isDark
                ? AppColors.homeBackgroundGradientDark
                : AppColors.homeBackgroundGradient,
          ),
          child: Stack(
            children: [
              Positioned(
                top: -80,
                right: -60,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary
                              .withValues(alpha: isDark ? 0.12 : 0.07),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AppRefreshIndicator(
                onRefresh: controller.refreshDashboard,
                edgeOffset: MediaQuery.paddingOf(context).top +
                    HomeSliverAppBar.toolbarHeight,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    const HomeSliverAppBar(),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        AppSpacing.md,
                        AppSpacing.screenHorizontal,
                        FloatingBottomNav.clearanceHeight +
                            AppSpacing.xxl +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(
                          const [
                            HomeStatsPanel(),
                            SizedBox(height: AppSpacing.md),
                            HomePrimaryCta(),
                            SizedBox(height: AppSpacing.md),
                            HomeBannersCarousel(),
                            HomeOverallProgress(),
                            SizedBox(height: AppSpacing.md),
                            HomeActionGrid(),
                            HomeAchievementsGrid(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
