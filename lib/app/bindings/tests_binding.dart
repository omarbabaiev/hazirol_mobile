import 'package:get/get.dart';
import 'package:hazirol_mobile/modules/tests/result/result_controller.dart';
import 'package:hazirol_mobile/modules/tests/session/session_controller.dart';
import 'package:hazirol_mobile/modules/tests/start_fresh/start_fresh_controller.dart';

class StartFreshBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<StartFreshController>(() => StartFreshController());
  }
}

class SessionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SessionController>(() => SessionController());
  }
}

class ResultBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ResultController>(() => ResultController());
  }
}
