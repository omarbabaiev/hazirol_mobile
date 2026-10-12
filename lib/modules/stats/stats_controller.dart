import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/relative_time.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/progress_api_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/modules/main/main_controller.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/catalog_service.dart';
import 'package:hazirol_mobile/services/home_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class StatsController extends GetxController {
  static const recentAttemptsLimit = 10;

  final AuthService _auth = Get.find<AuthService>();
  final UserProgressService _progress = Get.find<UserProgressService>();
  final MistakesService _mistakes = Get.find<MistakesService>();
  final HomeService _home = Get.find<HomeService>();
  final ProgressRepository _progressRepo = Get.find<ProgressRepository>();
  final ExamRepository _exam = Get.find<ExamRepository>();
  final CatalogService _catalog = Get.find<CatalogService>();

  final isLoading = false.obs;
  final examPrep = Rxn<ExamPrep>();

  /// "Son testlər" expanded to the whole loaded history.
  final showAllAttempts = false.obs;

  /// Attempt whose result is being fetched (`/exam/attempts/{id}/result`).
  final openingAttemptId = RxnString();

  /// Finished attempts from `/exam/attempts/history`, newest first.
  List<AttemptSummary> get recentAttempts {
    final all = _progress.history;
    return showAllAttempts.value
        ? all.toList()
        : all.take(recentAttemptsLimit).toList();
  }

  bool get hasMoreAttempts => _progress.history.length > recentAttemptsLimit;

  void toggleAllAttempts() => showAllAttempts.toggle();

  String attemptTitle(AttemptSummary a) {
    final topic = _catalog.topicById(a.topicId)?.name;
    if (topic != null && topic.trim().isNotEmpty) return topic;
    final quiz = _catalog.quizById(a.quizId)?.title;
    if (quiz != null && quiz.trim().isNotEmpty) return quiz;
    final subject = _catalog.subjectById(a.subjectId)?.name;
    if (subject != null && subject.trim().isNotEmpty) {
      return '$subject · ${attemptFormatLabel(a.format)}';
    }
    return attemptFormatLabel(a.format);
  }

  String attemptFormatLabel(String format) => switch (format) {
        QuizFormats.subjectMock => 'attempt_format_subject_mock'.tr,
        QuizFormats.generalMock => 'attempt_format_general_mock'.tr,
        QuizFormats.mistakeReview => 'attempt_format_mistake_review'.tr,
        QuizFormats.weakTopicReview => 'attempt_format_weak_topic_review'.tr,
        _ => 'attempt_format_topic_quiz'.tr,
      };

  String attemptDateLabel(AttemptSummary a) =>
      a.finishedAt == null ? '' : RelativeTime.format(a.finishedAt!);

  Future<void> openAttempt(AttemptSummary a) async {
    if (openingAttemptId.value != null || a.attemptId.isEmpty) return;
    openingAttemptId.value = a.attemptId;
    try {
      final api = await _exam.getResult(a.attemptId);
      final quizId = api.quizId ?? a.quizId;
      final format = api.format.isNotEmpty ? api.format : a.format;
      final result = TestResultModel.fromAttemptResult(
        api,
        topicId: a.topicId ?? quizId ?? a.attemptId,
        topicTitle: attemptTitle(a),
        mode: sessionModeForFormat(format),
        previousBest: quizId == null ? 0 : _progress.bestStarsFor(quizId),
        fallbackDurationSeconds: a.durationMs ~/ 1000,
        fallbackQuizId: a.quizId,
        review: reviewKindForFormat(format),
        subjectId: a.subjectId,
        fromHistory: true,
      );
      Get.toNamed(AppRoutes.testResult, arguments: result);
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      openingAttemptId.value = null;
    }
  }

  /// Paid-plan analytics (`/progress/analytics`); null while loading/locked.
  final analytics = Rxn<ProgressAnalytics>();

  /// Backend returned 403 — free plan, show upsell instead.
  final analyticsLocked = false.obs;

  bool get isGuest => !_auth.hasAccount;

  int get xp => _progress.profile.value?.totalXp ?? _progress.energyPoints;

  String get rankLabel => _progress.rankLabel;

  int? get nextThreshold => _progress.profile.value?.nextThreshold;

  double get levelProgress {
    final next = nextThreshold;
    if (next == null || next <= 0) return xp > 0 ? 1 : 0;
    return (xp / next).clamp(0.0, 1.0);
  }

  ProgressStatistics get _week => _progress.weekStats.value;

  int get questionsThisWeek => _week.answeredCount;
  int get weekAccuracy => _week.accuracyPct.round().clamp(0, 100);
  int get studySecondsThisWeek => _week.timeSpentMs ~/ 1000;
  int get activeDaysThisWeek =>
      _week.days.where((d) => d.answeredCount > 0).length.clamp(0, 7);
  int get mistakesCount => _mistakes.summary.value.notFixed;

  ScorePrediction? get prediction => _home.prediction.value;

  int? get predictedScore {
    final p = prediction;
    if (p == null || !p.hasEnoughData) return null;
    return p.predictedPct.round().clamp(0, 100);
  }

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

  /// Per-subject accuracy from `/progress/overview`.
  List<({String title, int percent})> get subjectPercents {
    return [
      for (final s in _progress.overview.value.subjects)
        (
          title: s.name.isNotEmpty ? s.name : s.code,
          percent: s.accuracyPct.round().clamp(0, 100),
        ),
    ];
  }

  List<SubjectProgressApi> get _practisedSubjects => _progress
      .overview.value.subjects
      .where((s) => s.answeredCount > 0)
      .toList();

  String get strongestSubject {
    final items = _practisedSubjects
      ..sort((a, b) => b.accuracyPct.compareTo(a.accuracyPct));
    return items.isEmpty ? '—' : items.first.name;
  }

  String get weakestSubject {
    final items = _practisedSubjects
      ..sort((a, b) => a.accuracyPct.compareTo(b.accuracyPct));
    return items.isEmpty ? '—' : items.first.name;
  }

  @override
  void onInit() {
    super.onInit();
    refreshStats();
  }

  Future<void> refreshStats() async {
    if (isGuest) return;
    isLoading.value = _progress.overview.value.subjects.isEmpty;
    try {
      await Future.wait([
        _progress.syncRemote(),
        _mistakes.syncRemote(),
        if (_home.prediction.value == null) _home.refreshHome(),
        _loadAnalytics(),
        _loadExamPrep(),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadExamPrep() async {
    try {
      examPrep.value = await _progressRepo.getExamPrep();
    } on ApiException catch (e) {
      if (e.status == 403 || e.status == 409) examPrep.value = null;
    } catch (_) {}
  }

  Future<void> _loadAnalytics() async {
    try {
      analytics.value = await _progressRepo.getAnalytics();
      analyticsLocked.value = false;
    } on ApiException catch (e) {
      if (e.status == 403) {
        analytics.value = null;
        analyticsLocked.value = true;
      }
    } catch (_) {
      // Keep last known state.
    }
  }

  void openMistakes() => Get.toNamed(AppRoutes.mistakes);

  void openMockExam() => Get.toNamed(AppRoutes.mockExam);

  void openStore() => Get.toNamed(AppRoutes.store);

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
