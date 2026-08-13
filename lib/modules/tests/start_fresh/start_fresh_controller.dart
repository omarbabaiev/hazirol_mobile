import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';

class StartFreshController extends GetxController {
  final isLoading = true.obs;
  final course = TestMockData.course;

  final selectedTopicId = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadTopics();
  }

  Future<void> loadTopics() async {
    isLoading.value = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      // TODO: API-dən mövzuları yüklə
    } finally {
      isLoading.value = false;
    }
  }

  TestTopicModel? get selectedTopic {
    final id = selectedTopicId.value;
    if (id == null) return null;
    return course.topics.firstWhereOrNull((t) => t.id == id);
  }

  void selectTopic(TestTopicModel topic) {
    if (selectedTopicId.value != topic.id) {
      HapticHelper.selection();
    }
    selectedTopicId.value = topic.id;
  }

  void startPractice() {
    final topic = selectedTopic;
    if (topic == null) {
      HapticHelper.warning();
      SnackbarHelper.showInfo(
        'start_fresh_select_topic'.tr,
        'start_fresh_select_topic_desc'.tr,
      );
      return;
    }

    HapticHelper.medium();
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: topic.id,
        topicTitle: topic.title,
        mode: SessionMode.startFresh,
      ),
    );
  }
}
