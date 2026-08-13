import 'package:get/get.dart';

class MainController extends GetxController {
  static const tabHome = 0;
  static const tabSubjects = 1;
  static const tabLeaderboard = 2;
  static const tabProfile = 3;

  /// Backward-compatible alias used by older call sites.
  static const tabTests = tabSubjects;

  final tabIndex = 0.obs;
  final tabDirection = 1.obs;

  void _setTabIndex(int index) {
    if (index == tabIndex.value) return;
    tabDirection.value = index > tabIndex.value ? 1 : -1;
    tabIndex.value = index;
  }

  void onNavTap(int index) {
    _setTabIndex(index);
  }

  void goToTab(int index) {
    _setTabIndex(index);
  }

  void goToHome() => goToTab(tabHome);

  void goToSubjects() => goToTab(tabSubjects);

  void goToTests() => goToSubjects();

  void goToLeaderboard() => goToTab(tabLeaderboard);

  void goToProfile() => goToTab(tabProfile);
}
