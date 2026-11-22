import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/widgets/floating_bottom_nav.dart';
import 'package:hazirol_mobile/modules/home/home_view.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_view.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/profile_view.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_view.dart';

class MainView extends StatefulWidget {
  const MainView({super.key});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  final MainController controller = Get.find<MainController>();
  final Set<int> _loadedTabs = {0};

  static const _pages = <Widget>[
    HomeView(),
    SubjectsView(embedded: true),
    LeaderboardView(),
    ProfileView(embedded: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Obx(() {
            final index = controller.tabIndex.value;
            _loadedTabs.add(index);

            return IndexedStack(
              index: index,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  _loadedTabs.contains(i)
                      ? _pages[i]
                      : const SizedBox.shrink(),
              ],
            );
          }),
          Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom > 20 ? 20 : 18,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: RepaintBoundary(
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
          ),
        ],
      ),
    );
  }
}
