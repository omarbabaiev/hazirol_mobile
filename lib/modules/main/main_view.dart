import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/home/home_view.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_view.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/profile_view.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_view.dart';

class MainView extends GetView<MainController> {
  const MainView({super.key});

  static const _pageSwitchDuration = Duration(milliseconds: 300);

  static const _pages = <Widget>[
    HomeView(),
    SubjectsView(embedded: true),
    LeaderboardView(),
    ProfileView(embedded: true),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      backgroundColor:
          isDark ? const Color(0xFF0E1620) : const Color(0xFFE8F1F7),
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Obx(() {
            final index = controller.tabIndex.value;
            final isForward = controller.tabDirection.value > 0;

            return AnimatedSwitcher(
              duration: _pageSwitchDuration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final slideAnimation = Tween<Offset>(
                  begin: Offset(isForward ? 0.06 : -0.06, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ));

                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: slideAnimation,
                    child: child,
                  ),
                );
              },
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.topCenter,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              child: KeyedSubtree(
                key: ValueKey<int>(index),
                child: _pages[index],
              ),
            );
          }),
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom > 20 ? 10 : 8,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Obx(
                () => FloatingBottomNav(
                  currentIndex: controller.tabIndex.value,
                  onTap: controller.onNavTap,
                  items: [
                    FloatingNavItem(
                      icon: AppIcons.home,
                      activeIcon: AppIcons.homeFilled,
                      label: 'home'.tr,
                    ),
                    FloatingNavItem(
                      icon: AppIcons.book,
                      activeIcon: AppIcons.bookFilled,
                      label: 'subjects_title'.tr,
                    ),
                    FloatingNavItem(
                      icon: AppIcons.cup,
                      activeIcon: AppIcons.cupFilled,
                      label: 'leaderboard'.tr,
                    ),
                    FloatingNavItem(
                      icon: AppIcons.user,
                      activeIcon: AppIcons.userFilled,
                      label: 'profile'.tr,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
