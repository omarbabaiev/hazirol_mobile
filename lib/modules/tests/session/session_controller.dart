import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/quiz_stars.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/data/mock/question_mock_data.dart';
import 'package:hazirol_mobile/data/models/prep_profile_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/modules/tests/widgets/question_navigator_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

class SessionController extends GetxController {
  final UserProgressService _progress = Get.find<UserProgressService>();
  final StorageService _storage = Get.find<StorageService>();
  late final TestSessionArgs args;
  final questions = <QuestionModel>[].obs;
  late DateTime _startedAt;
  PageController? _pageController;

  PageController get pageController => _pageController!;

  final isLoading = true.obs;
  final currentIndex = 0.obs;
  final selectedOptionId = RxnString();
  final answers = <String, String>{}.obs;
  final flaggedQuestionIds = <String>{}.obs;
  final isTransitioning = false.obs;

  final _questionDurations = <String, int>{};
  DateTime? _currentQuestionStartedAt;
  bool _sessionCompleted = false;

  static const _pageDuration = Duration(milliseconds: 160);
  static const _pageCurve = Curves.easeOutCubic;

  QuestionModel get currentQuestion => questions[currentIndex.value];

  bool get isLastQuestion =>
      questions.isNotEmpty && currentIndex.value >= questions.length - 1;

  int get answeredCount => answers.length;

  bool get isCurrentQuestionFlagged =>
      flaggedQuestionIds.contains(currentQuestion.id);

  Set<int> get answeredIndices {
    return questions
        .asMap()
        .entries
        .where((entry) {
          return answers.containsKey(entry.value.id);
        })
        .map((entry) => entry.key)
        .toSet();
  }

  Set<int> get flaggedIndices {
    return questions
        .asMap()
        .entries
        .where((entry) {
          return flaggedQuestionIds.contains(entry.value.id);
        })
        .map((entry) => entry.key)
        .toSet();
  }

  String get _draftKey => TestSessionArgs.draftKey(args.topicId, args.mode);

  @override
  void onInit() {
    super.onInit();
    args = TestSessionArgs.fromArguments(Get.arguments);
    _pageController = PageController();
    _startedAt = DateTime.now();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    isLoading.value = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));

      List<QuestionModel> loaded;
      if (args.presetQuestions != null && args.presetQuestions!.isNotEmpty) {
        loaded = List<QuestionModel>.from(args.presetQuestions!);
      } else if (args.mode == SessionMode.mockExam) {
        loaded = QuestionMockData.pooled(
          limit: args.questionLimit ?? 60,
        );
      } else {
        loaded = QuestionMockData.forTopic(args.topicId);
        final limit = args.questionLimit;
        if (limit != null && loaded.length > limit) {
          loaded = loaded.take(limit).toList();
        }
      }

      questions.assignAll(loaded);

      if (questions.isEmpty) {
        SnackbarHelper.showError('test_session_no_questions'.tr);
        Future.microtask(Get.back);
        return;
      }

      final initialIndex = args.initialQuestionIndex;
      if (initialIndex != null) {
        await _applyInitialIndex(initialIndex);
        _startQuestionTimer();
        return;
      }

      final draft = _readDraft();
      if (draft != null) {
        final shouldResume = await _askResumeDraft();
        if (shouldResume == true) {
          _restoreDraft(draft);
        } else if (shouldResume == false) {
          await _clearDraft();
        }
      }

      _startQuestionTimer();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _applyInitialIndex(int index) async {
    final safeIndex = index.clamp(0, questions.length - 1);
    currentIndex.value = safeIndex;
    await Future<void>.delayed(Duration.zero);
    pageController.jumpToPage(safeIndex);
    selectedOptionId.value = answers[currentQuestion.id];
  }

  void _startQuestionTimer() {
    _currentQuestionStartedAt = DateTime.now();
  }

  void _recordQuestionTime(String questionId) {
    final startedAt = _currentQuestionStartedAt;
    if (startedAt == null) return;

    final elapsed = DateTime.now().difference(startedAt).inSeconds;
    _questionDurations[questionId] =
        (_questionDurations[questionId] ?? 0) + elapsed;
    _currentQuestionStartedAt = null;
  }

  @override
  void onClose() {
    if (!_sessionCompleted) {
      _saveDraft();
    }
    _pageController?.dispose();
    super.onClose();
  }

  void selectOption(String optionId) {
    if (isTransitioning.value) return;

    if (selectedOptionId.value == optionId) {
      selectedOptionId.value = null;
      answers.remove(currentQuestion.id);
      HapticHelper.light();
      _saveDraft();
      return;
    }

    HapticHelper.selection();
    selectedOptionId.value = optionId;
    answers[currentQuestion.id] = optionId;
    _saveDraft();
  }

  void toggleFlag() {
    if (isTransitioning.value) return;

    final questionId = currentQuestion.id;
    if (flaggedQuestionIds.contains(questionId)) {
      flaggedQuestionIds.remove(questionId);
      HapticHelper.light();
    } else {
      flaggedQuestionIds.add(questionId);
      HapticHelper.medium();
    }
    _saveDraft();
  }

  void _saveCurrentSelection() {
    final selected = selectedOptionId.value;
    if (selected != null) {
      answers[currentQuestion.id] = selected;
    } else {
      answers.remove(currentQuestion.id);
    }
  }

  Future<void> goToQuestion(int targetIndex) async {
    if (isTransitioning.value) return;
    if (targetIndex == currentIndex.value) return;
    if (targetIndex < 0 || targetIndex >= questions.length) return;

    _saveCurrentSelection();
    _recordQuestionTime(currentQuestion.id);
    HapticHelper.medium();

    isTransitioning.value = true;
    try {
      await pageController.animateToPage(
        targetIndex,
        duration: _pageDuration,
        curve: _pageCurve,
      );

      currentIndex.value = targetIndex;
      selectedOptionId.value = answers[currentQuestion.id];
      _startQuestionTimer();
      _saveDraft();
    } finally {
      isTransitioning.value = false;
    }
  }

  Future<void> openQuestionNavigator() async {
    if (isTransitioning.value) return;

    HapticHelper.light();

    final targetIndex = await QuestionNavigatorSheet.show(
      currentIndex: currentIndex.value,
      total: questions.length,
      answeredIndices: answeredIndices,
      flaggedIndices: flaggedIndices,
    );

    if (targetIndex == null) return;
    await goToQuestion(targetIndex);
  }

  Future<void> goNext() async {
    if (isTransitioning.value) return;

    _saveCurrentSelection();

    if (isLastQuestion) {
      final unanswered = questions
          .where((question) => !answers.containsKey(question.id))
          .length;
      if (unanswered > 0) {
        final confirmed = await _confirmFinish(unanswered);
        if (!confirmed) return;
      }

      HapticHelper.success();
      _finishSession();
      return;
    }

    await goToQuestion(currentIndex.value + 1);
  }

  Future<void> goPrevious() async {
    if (isTransitioning.value || currentIndex.value == 0) return;
    await goToQuestion(currentIndex.value - 1);
  }

  Future<bool> _confirmFinish(int unanswered) async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        title: Text('test_finish_unanswered_title'.tr),
        content: Text(
          'test_finish_unanswered_message'.trParams({
            'total': '${questions.length}',
            'unanswered': '$unanswered',
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text('test_finish_confirm'.tr),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    return result ?? false;
  }

  Future<bool?> _askResumeDraft() async {
    return Get.dialog<bool>(
      AlertDialog(
        title: Text('test_resume_session_title'.tr),
        content: Text('test_resume_session_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('test_resume_new'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text('test_resume_confirm'.tr),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  void _restoreDraft(SavedTestSession draft) {
    answers.assignAll(draft.answers);
    flaggedQuestionIds
      ..clear()
      ..addAll(draft.flaggedQuestionIds);
    _questionDurations
      ..clear()
      ..addAll(draft.questionDurations);
    _startedAt = DateTime.tryParse(draft.startedAtIso) ?? DateTime.now();

    final safeIndex = draft.currentIndex.clamp(0, questions.length - 1);
    currentIndex.value = safeIndex;
    selectedOptionId.value = answers[currentQuestion.id];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pageController.hasClients) {
        pageController.jumpToPage(safeIndex);
      }
    });
  }

  SavedTestSession? _readDraft() {
    final allDrafts =
        _storage.read<Map<String, dynamic>>(StorageKeys.testSessionDrafts);
    if (allDrafts == null) return null;

    final raw = allDrafts[_draftKey];
    if (raw is! Map) return null;

    return SavedTestSession.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _saveDraft() async {
    if (questions.isEmpty) return;

    final allDrafts = Map<String, dynamic>.from(
      _storage.read<Map<String, dynamic>>(StorageKeys.testSessionDrafts) ?? {},
    );

    final draft = SavedTestSession(
      topicId: args.topicId,
      topicTitle: args.topicTitle,
      mode: args.mode,
      currentIndex: currentIndex.value,
      answers: Map<String, String>.from(answers),
      flaggedQuestionIds: flaggedQuestionIds.toList(),
      questionDurations: Map<String, int>.from(_questionDurations),
      startedAtIso: _startedAt.toIso8601String(),
      savedAtIso: DateTime.now().toIso8601String(),
    );

    allDrafts[_draftKey] = draft.toJson();
    await _storage.write(StorageKeys.testSessionDrafts, allDrafts);
  }

  Future<void> _clearDraft() async {
    final allDrafts =
        _storage.read<Map<String, dynamic>>(StorageKeys.testSessionDrafts);
    if (allDrafts == null || !allDrafts.containsKey(_draftKey)) return;

    final updated = Map<String, dynamic>.from(allDrafts)..remove(_draftKey);
    if (updated.isEmpty) {
      await _storage.remove(StorageKeys.testSessionDrafts);
      return;
    }
    await _storage.write(StorageKeys.testSessionDrafts, updated);
  }

  Future<void> _finishSession() async {
    _recordQuestionTime(currentQuestion.id);

    final questionStats = <QuestionResultStat>[];
    var correctCount = 0;

    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      final selected = answers[question.id];
      final wasAnswered = selected != null;
      final isCorrect = wasAnswered && selected == question.correctOptionId;
      if (isCorrect) correctCount++;

      questionStats.add(
        QuestionResultStat(
          questionNumber: i + 1,
          questionId: question.id,
          durationSeconds: _questionDurations[question.id] ?? 0,
          isCorrect: isCorrect,
          wasAnswered: wasAnswered,
          wasFlagged: flaggedQuestionIds.contains(question.id),
        ),
      );
    }

    final duration = DateTime.now().difference(_startedAt).inSeconds;
    final countsTowardProgress = args.mode != SessionMode.startFresh &&
        args.mode != SessionMode.mistakesReview;

    final provisional = TestResultModel(
      topicId: args.topicId,
      topicTitle: args.topicTitle,
      mode: args.mode,
      totalQuestions: questions.length,
      correctCount: correctCount,
      durationSeconds: duration,
      questionStats: questionStats,
      countsTowardProgress: countsTowardProgress,
    );

    final earnedXp = countsTowardProgress
        ? UserProgressService.calculateEnergyPoints(provisional)
        : 0;
    final earnedStars = countsTowardProgress
        ? QuizStars.fromScore(provisional.scorePercent)
        : 0;
    final previousBest = _progress.bestStarsFor(args.topicId);
    final isNewStarRecord =
        countsTowardProgress && earnedStars > previousBest;

    final result = TestResultModel(
      topicId: provisional.topicId,
      topicTitle: provisional.topicTitle,
      mode: provisional.mode,
      totalQuestions: provisional.totalQuestions,
      correctCount: provisional.correctCount,
      durationSeconds: provisional.durationSeconds,
      questionStats: provisional.questionStats,
      countsTowardProgress: countsTowardProgress,
      earnedXp: earnedXp,
      earnedStars: earnedStars,
      isNewStarRecord: isNewStarRecord,
      bestStars: isNewStarRecord
          ? earnedStars
          : (countsTowardProgress
              ? (previousBest > 0 ? previousBest : earnedStars)
              : previousBest),
    );

    _sessionCompleted = true;
    await _clearDraft();

    if (Get.isRegistered<MistakesService>()) {
      await Get.find<MistakesService>().recordFromSession(
        topicId: args.topicId,
        topicTitle: args.topicTitle,
        questions: questions.toList(),
        answers: Map<String, String>.from(answers),
      );
    }

    await _progress.recordTestResult(result);
    Get.offNamed(AppRoutes.testResult, arguments: result);
  }

  bool get isOnboardingDiagnostic =>
      args.topicId == PrepCatalog.onboardingDiagnosticTopicId;

  bool handleBackPress() {
    if (isTransitioning.value) return false;

    if (answeredCount == 0 &&
        selectedOptionId.value == null &&
        flaggedQuestionIds.isEmpty) {
      _clearDraft();
      leaveSession();
      return false;
    }

    Get.dialog(
      AlertDialog(
        title: Text('test_exit_title'.tr),
        content: Text('test_exit_message'.tr),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () async {
              await _saveDraft();
              Get.back();
              leaveSession();
            },
            child: Text('test_exit_confirm'.tr),
          ),
        ],
      ),
    );
    return false;
  }

  void leaveSession() {
    if (isOnboardingDiagnostic) {
      final loggedIn =
          Get.isRegistered<AuthService>() && Get.find<AuthService>().isLoggedIn;
      Get.offAllNamed(loggedIn ? AppRoutes.home : AppRoutes.login);
      return;
    }
    Get.back();
  }
}
