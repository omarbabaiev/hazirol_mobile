import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/services/prep_profile_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

enum OnboardingStep {
  welcome,
  examType,
  examDate,
  subjects,
  level,
  schedule,
  scores,
  priorCourse,
  lastPractice,
  diagnostic,
  summary,
}

class OnboardingController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();
  final PrepProfileService _prep = Get.find<PrepProfileService>();

  final pageController = PageController();
  final currentStep = 0.obs;

  final examType = Rxn<ExamType>();
  final selectedSubjects = <String>[].obs;
  final level = Rxn<PrepLevel>();
  final examDate = Rxn<DateTime>();
  final daysPerWeek = 5.obs;
  final minutesPerDay = 30.obs;
  final targetScore = 70.obs;
  final estimatedScore = 45.obs;
  final attendedCourse = Rxn<bool>();
  final lastPracticeScore = Rxn<int>();
  final hasLastPractice = false.obs;
  final wantsDiagnostic = false.obs;

  static const steps = OnboardingStep.values;

  OnboardingStep get activeStep => steps[currentStep.value];

  bool get isFirst => currentStep.value == 0;
  bool get isLast => currentStep.value == steps.length - 1;

  double get progress => (currentStep.value + 1) / steps.length;

  int get dailyQuestionGoal =>
      PrepCatalog.questionsForMinutes(minutesPerDay.value);

  bool get canContinue {
    switch (activeStep) {
      case OnboardingStep.welcome:
      case OnboardingStep.examDate:
      case OnboardingStep.schedule:
      case OnboardingStep.scores:
      case OnboardingStep.lastPractice:
      case OnboardingStep.diagnostic:
      case OnboardingStep.summary:
        return true;
      case OnboardingStep.examType:
        return examType.value != null;
      case OnboardingStep.subjects:
        return selectedSubjects.isNotEmpty;
      case OnboardingStep.level:
        return level.value != null;
      case OnboardingStep.priorCourse:
        return attendedCourse.value != null;
    }
  }

  void onPageChanged(int index) => currentStep.value = index;

  void selectExamType(ExamType type) {
    final option =
        PrepCatalog.examTypes.firstWhereOrNull((e) => e.type == type);
    if (option == null || !option.enabled) {
      SnackbarHelper.showInfo(
        'coming_soon'.tr,
        'onboarding_hint_exam_locked'.tr,
      );
      return;
    }
    HapticHelper.selection();
    examType.value = type;
  }

  void toggleSubject(String id) {
    HapticHelper.selection();
    if (selectedSubjects.contains(id)) {
      selectedSubjects.remove(id);
    } else {
      selectedSubjects.add(id);
    }
  }

  void selectLevel(PrepLevel value) {
    HapticHelper.selection();
    level.value = value;
  }

  void selectDaysPerWeek(int days) {
    HapticHelper.selection();
    daysPerWeek.value = days;
  }

  void selectMinutesPerDay(int minutes) {
    HapticHelper.selection();
    minutesPerDay.value = minutes;
  }

  void setTargetScore(int value) {
    targetScore.value = value.clamp(PrepCatalog.scoreMin, PrepCatalog.scoreMax);
  }

  void setEstimatedScore(int value) {
    estimatedScore.value =
        value.clamp(PrepCatalog.scoreMin, PrepCatalog.scoreMax);
  }

  void selectAttendedCourse(bool value) {
    HapticHelper.selection();
    attendedCourse.value = value;
  }

  void setHasLastPractice(bool value) {
    HapticHelper.selection();
    hasLastPractice.value = value;
    if (!value) {
      lastPracticeScore.value = null;
    } else {
      lastPracticeScore.value ??= 50;
    }
  }

  void setLastPracticeScore(int value) {
    lastPracticeScore.value =
        value.clamp(PrepCatalog.scoreMin, PrepCatalog.scoreMax);
  }

  void setWantsDiagnostic(bool value) {
    HapticHelper.selection();
    wantsDiagnostic.value = value;
  }

  Future<void> pickExamDate(BuildContext context) async {
    final now = DateTime.now();
    final initial = examDate.value ?? now.add(const Duration(days: 90));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 3)),
      helpText: 'onboarding_date_picker_help'.tr,
      cancelText: 'cancel'.tr,
      confirmText: 'save'.tr,
    );
    if (picked != null) {
      HapticHelper.light();
      examDate.value = picked;
    }
  }

  void clearExamDate() {
    HapticHelper.selection();
    examDate.value = null;
  }

  void nextPage() {
    if (!canContinue) {
      _showStepHint();
      return;
    }

    if (isLast) {
      completeOnboarding();
      return;
    }

    HapticHelper.light();
    pageController.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeInOutCubic,
    );
  }

  void previousPage() {
    if (isFirst) return;
    HapticHelper.light();
    pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
    );
  }

  void _showStepHint() {
    final message = switch (activeStep) {
      OnboardingStep.examType => 'onboarding_hint_exam',
      OnboardingStep.subjects => 'onboarding_hint_subjects',
      OnboardingStep.level => 'onboarding_hint_level',
      OnboardingStep.priorCourse => 'onboarding_hint_course',
      _ => 'onboarding_hint_generic',
    };
    SnackbarHelper.showError(message.tr);
  }

  Future<void> completeOnboarding({bool skipped = false}) async {
    HapticHelper.success();

    final startDiagnostic = !skipped && wantsDiagnostic.value;

    if (!skipped) {
      await _prep.completeSetup(
        examType: examType.value ?? ExamType.magistratura,
        subjectIds: selectedSubjects.isEmpty
            ? [PrepCatalog.subjects.first.id]
            : List<String>.from(selectedSubjects),
        level: level.value ?? PrepLevel.intermediate,
        examDate: examDate.value,
        dailyMinutes: minutesPerDay.value,
        dailyQuestionGoal: dailyQuestionGoal,
        daysPerWeek: daysPerWeek.value,
        targetScore: targetScore.value,
        estimatedScore: estimatedScore.value,
        attendedCourse: attendedCourse.value,
        lastPracticeScore:
            hasLastPractice.value ? lastPracticeScore.value : null,
        diagnosticCompleted: false,
      );
    }

    await _storage.write(StorageKeys.onboardingCompleted, true);

    if (startDiagnostic) {
      Get.offAllNamed(
        AppRoutes.testSession,
        arguments: TestSessionArgs(
          topicId: PrepCatalog.onboardingDiagnosticTopicId,
          topicTitle: 'onboarding_diagnostic_session_title'.tr,
          mode: SessionMode.mockExam,
          questionLimit: 20,
        ),
      );
      return;
    }

    Get.offAllNamed(AppRoutes.login);
  }

  String formatExamDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  int? get daysUntilExam {
    final date = examDate.value;
    if (date == null) return null;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final exam = DateTime(date.year, date.month, date.day);
    return exam.difference(start).inDays;
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
