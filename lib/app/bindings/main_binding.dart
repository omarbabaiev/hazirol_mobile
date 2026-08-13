import 'package:get/get.dart';
import 'package:hazirol_mobile/modules/home/home_controller.dart';
import 'package:hazirol_mobile/modules/leaderboard/leaderboard_controller.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/profile/profile_controller.dart';
import 'package:hazirol_mobile/modules/subjects/subjects_controller.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MainController>(() => MainController());
    Get.lazyPut<HomeController>(() => HomeController());
    Get.lazyPut<SubjectsController>(() => SubjectsController());
    Get.lazyPut<LeaderboardController>(() => LeaderboardController());
    Get.lazyPut<ProfileController>(() => ProfileController());
  }
}
