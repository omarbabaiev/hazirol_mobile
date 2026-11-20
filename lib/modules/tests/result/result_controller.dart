import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/modules/tests/result/result_share_sheet.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/data/models/subscription_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/modules/store/paywall_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class ResultController extends GetxController {
  late final TestResultModel result;

  bool get isOnboardingDiagnostic =>
      result.topicId == PrepCatalog.onboardingDiagnosticTopicId;

  @override
  void onInit() {
    super.onInit();
    result = Get.arguments as TestResultModel;
    if (result.isGreatScore && !result.fromHistory) {
      HapticHelper.success();
    }
    if (isOnboardingDiagnostic && Get.isRegistered<PrepProfileService>()) {
      Get.find<PrepProfileService>().markDiagnosticCompleted(
        score: result.scorePercent,
      );
    }
  }

  int? get targetScore {
    if (!Get.isRegistered<PrepProfileService>()) return null;
    return Get.find<PrepProfileService>().profile.value.targetScore;
  }

  String get diagnosticLevelKey {
    final score = result.scorePercent;
    if (score >= 80) return 'diagnostic_result_level_strong';
    if (score >= 60) return 'diagnostic_result_level_solid';
    if (score >= 40) return 'diagnostic_result_level_building';
    return 'diagnostic_result_level_start';
  }

  String get diagnosticMessageKey {
    final score = result.scorePercent;
    if (score >= 80) return 'diagnostic_result_msg_strong';
    if (score >= 60) return 'diagnostic_result_msg_solid';
    if (score >= 40) return 'diagnostic_result_msg_building';
    return 'diagnostic_result_msg_start';
  }

  void continueToApp() {
    HapticHelper.success();
    _leaveOnboardingDiagnostic();
  }

  String get rankLabel {
    final xp = Get.find<UserProgressService>().energyPoints;
    final band = XpLevel.bandFor(xp);
    final metal = XpLevel.metalLabelKey(band.tier).tr;
    return band.roman.isEmpty ? metal : '$metal ${band.roman}';
  }

  int get unansweredCount => result.emptyCount;

  int? get firstUnansweredIndex {
    for (final stat in result.questionStats) {
      if (!stat.wasAnswered) return stat.questionNumber - 1;
    }
    return null;
  }

  String get durationLabel {
    final minutes = result.durationSeconds ~/ 60;
    final seconds = result.durationSeconds % 60;
    if (minutes > 0) {
      return 'test_duration_min_sec'.trParams({
        'minutes': '$minutes',
        'seconds': '$seconds',
      });
    }
    return 'test_duration_sec'.trParams({'seconds': '$seconds'});
  }

  ReviewKind? get _reviewKind => result.review;

  List<ResultItem> get reviewItems => result.reviewItems;

  String subjectLabel(String subjectId) {
    if (Get.isRegistered<CatalogService>()) {
      final subject = Get.find<CatalogService>().subjectById(subjectId);
      if (subject != null && subject.name.trim().isNotEmpty) {
        return subject.name;
      }
    }
    return 'result_subject_fallback'.tr;
  }

  void openExplanationPaywall(ResultItem item) {
    HapticHelper.light();
    showPaywallSheet(
      reason: PaywallReason.explanationLocked,
      decision: item.paywall,
    );
  }

  TestSessionArgs _sessionArgs({int? initialQuestionIndex}) {
    final review = _reviewKind;
    return TestSessionArgs(
      topicId: result.topicId,
      topicTitle: result.topicTitle,
      mode: result.mode,
      quizId: review == null ? result.quizId : null,
      review: review,
      subjectId: result.subjectId,
      initialQuestionIndex: initialQuestionIndex,
    );
  }

  int get wrongCount => result.wrongCount;

  void retry() {
    HapticHelper.medium();
    Get.offNamed(AppRoutes.testSession, arguments: _sessionArgs());
  }

  void retryMistakes() {
    HapticHelper.medium();
    Get.offNamed(
      AppRoutes.testSession,
      arguments: TestSessionArgs(
        topicId: 'mistakes',
        topicTitle: 'mistakes_review_title'.tr,
        mode: SessionMode.mistakesReview,
        review: ReviewKind.mistakes,
        subjectId: result.subjectId,
      ),
    );
  }

  void openShareSheet(BuildContext context) {
    HapticHelper.light();
    showAppSheet<void>(
      context: context,
      builder: (_) => ResultShareSheet(
        result: result,
        rankLabel: rankLabel,
        durationLabel: durationLabel,
      ),
    );
  }

  void reviewUnanswered() {
    final index = firstUnansweredIndex;
    if (index == null) return;

    HapticHelper.medium();
    Get.offNamed(
      AppRoutes.testSession,
      arguments: _sessionArgs(initialQuestionIndex: index),
    );
  }

  void backToTests() {
    HapticHelper.light();
    if (isOnboardingDiagnostic) {
      _leaveOnboardingDiagnostic();
      return;
    }
    if (result.mode == SessionMode.startFresh) {
      Get.until((route) => route.settings.name == AppRoutes.startFresh);
      return;
    }
    Get.until((route) => route.settings.name == AppRoutes.home);
    if (Get.isRegistered<MainController>()) {
      Get.find<MainController>().goToSubjects();
    }
  }

  void goHome() {
    HapticHelper.light();
    if (isOnboardingDiagnostic) {
      _leaveOnboardingDiagnostic();
      return;
    }
    Get.until((route) => route.settings.name == AppRoutes.home);
  }

  void _leaveOnboardingDiagnostic() {
    final loggedIn =
        Get.isRegistered<AuthService>() && Get.find<AuthService>().isLoggedIn;
    Get.offAllNamed(loggedIn ? AppRoutes.home : AppRoutes.login);
  }
}
