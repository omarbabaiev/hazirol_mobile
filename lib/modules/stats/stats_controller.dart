import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/test_models.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class StatsController extends GetxController {
  final UserProgressService _progress = Get.find<UserProgressService>();
  final MistakesService _mistakes = Get.find<MistakesService>();

  final isLoading = false.obs;

  int get xp => _progress.energyPoints;
  int get level => XpLevel.levelFor(xp);
  int get xpIntoLevel => XpLevel.xpIntoLevel(xp);
  int get xpPerLevel => XpLevel.xpPerLevel;
  double get levelProgress => XpLevel.progress(xp);

  int get questionsThisWeek => _progress.progress.value.questionsThisWeek;
  int get weekAccuracy => _progress.progress.value.weekAccuracyPercent;
  int get studySecondsThisWeek =>
      _progress.progress.value.studySecondsThisWeek;
  int get activeDaysThisWeek =>
      _progress.progress.value.activeDaysInCurrentWeek();
  int get overallAccuracy => _progress.progress.value.accuracyPercent;
  int get averageScore => _progress.progress.value.averageScore;
  int get totalQuestions => _progress.progress.value.totalQuestionsAnswered;
  int get mistakesCount => _mistakes.mistakes.length;

  String get studyTimeLabel {
    final total = studySecondsThisWeek;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    if (hours > 0) {
      return 'stats_time_hm'.trParams({
        'hours': '$hours',
        'minutes': '$minutes',
      });
    }
    return 'stats_time_m'.trParams({'minutes': '$minutes'});
  }

  List<({String title, int percent})> get subjectPercents {
    return [
      (
        title: 'test_category_logic'.tr,
        percent: _categoryPercent(TestCategory.logic),
      ),
      (
        title: 'test_category_informatics'.tr,
        percent: _categoryPercent(TestCategory.informatics),
      ),
      (
        title: 'home_subject_english'.tr,
        percent: 0,
      ),
    ];
  }

  String get strongestSubject {
    final items = subjectPercents
        .where((s) => s.title != 'home_subject_english'.tr)
        .toList()
      ..sort((a, b) => b.percent.compareTo(a.percent));
    return items.isEmpty ? '—' : items.first.title;
  }

  String get weakestSubject {
    final items = subjectPercents
        .where((s) => s.title != 'home_subject_english'.tr)
        .toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
    return items.isEmpty ? '—' : items.first.title;
  }

  int _categoryPercent(TestCategory category) {
    final topics =
        TestMockData.course.topics.where((t) => t.category == category);
    if (topics.isEmpty) return 0;
    final total = topics.fold<int>(0, (sum, topic) {
      if (topic.isCompleted) return sum + (topic.bestScore ?? 100);
      if (topic.status == TestTopicStatus.inProgress) {
        return sum + (topic.progressPercent ?? topic.bestScore ?? 0);
      }
      return sum + (topic.bestScore ?? 0);
    });
    return total ~/ topics.length;
  }

  void openMistakes() => Get.toNamed(AppRoutes.mistakes);

  void openMockExam() => Get.toNamed(AppRoutes.mockExam);

  void openLeaderboard() {
    Get.back();
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().goToLeaderboard();
    }
  }

  void goHome() {
    Get.back();
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().goToHome();
    }
  }
}
