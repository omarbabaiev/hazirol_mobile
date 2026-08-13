import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/data/mock/question_mock_data.dart';
import 'package:hazirol_mobile/data/mock/test_mock_data.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/subscription_service.dart';

class MockExamController extends GetxController {
  final SubscriptionService _subscription = Get.find<SubscriptionService>();

  /// Ümumi Magistratura Sınağı — 60 sual / 90 dəq (PDF §1.3).
  Future<void> startFull() async {
    if (!_subscription.canStartFullExam()) {
      await showPaywallSheet(reason: PaywallReason.fullExamLimit);
      return;
    }

    await _subscription.recordFullExamDemoUse();
    _start(
      titleKey: 'mock_full_title',
      limit: 60,
      durationMinutes: 90,
    );
  }

  /// Fənn sınağı — 20 sual / 30 dəq.
  Future<void> startQuick() async {
    if (!_subscription.canStartSubjectExam(subject: SubjectId.logic)) {
      await showPaywallSheet(
        reason: PaywallReason.subjectExamLimit,
        subject: SubjectId.logic,
      );
      return;
    }

    await _subscription.recordSubjectExamUse();
    _start(
      titleKey: 'mock_quick_title',
      limit: 20,
      durationMinutes: 30,
    );
  }

  void startWeak() {
    final weakIds = TestMockData.course.topics
        .where((t) {
          final p = t.isCompleted
              ? (t.bestScore ?? 100)
              : (t.progressPercent ?? t.bestScore ?? 0);
          return p < 70;
        })
        .map((t) => t.id)
        .toList();

    final questions = QuestionMockData.pooledWeak(
      topicIds: weakIds,
      limit: 25,
    );

    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mock_weak',
        topicTitle: 'mock_weak_title'.tr,
        mode: SessionMode.mockExam,
        presetQuestions: questions,
        questionLimit: 25,
      ),
    );
  }

  void _start({
    required String titleKey,
    required int limit,
    int? durationMinutes,
  }) {
    Get.toNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mock_$limit',
        topicTitle: titleKey.tr,
        mode: SessionMode.mockExam,
        questionLimit: limit,
      ),
    );
  }
}
