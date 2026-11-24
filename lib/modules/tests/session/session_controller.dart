import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/utils/snackbar_helper.dart';
import 'package:hazirol_mobile/core/widgets/soft_dialog.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/test_session_models.dart';
import 'package:hazirol_mobile/data/repositories/exam_repository.dart';
import 'package:hazirol_mobile/modules/tests/widgets/question_navigator_sheet.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/mistakes_service.dart';
import 'package:hazirol_mobile/services/user_progress_service.dart';

/// Server-side exam attempt: answers and flags are persisted immediately,
/// so an unfinished attempt can be resumed later (home "continue" card).
class SessionController extends GetxController {
  final UserProgressService _progress = Get.find<UserProgressService>();
  final ExamRepository _exam = Get.find<ExamRepository>();
  late final TestSessionArgs args;
  final questions = <QuestionModel>[].obs;
  late DateTime _startedAt;
  PageController? _pageController;
  ExamAttempt? _attempt;

  PageController get pageController => _pageController!;

  final isLoading = true.obs;

  /// Attempt loaded but the quiz has no questions — view shows empty state.
  final hasNoQuestions = false.obs;
  final isFinishing = false.obs;
  final currentIndex = 0.obs;
  final selectedOptionId = RxnString();
  final answers = <String, String>{}.obs;
  final flaggedQuestionIds = <String>{}.obs;
  final isTransitioning = false.obs;

  /// Calculated from the server's `expiresAt`; null means untimed.
  final remainingSeconds = RxnInt();

  final _questionDurations = <String, int>{};
  final _pendingWrites = <Future<void>>{};
  DateTime? _currentQuestionStartedAt;
  bool _sessionCompleted = false;

  static const _pageDuration = Duration(milliseconds: 160);
  static const _pageCurve = Curves.easeOutCubic;

  QuestionModel get currentQuestion => questions[currentIndex.value];

  bool get isLastQuestion =>
      questions.isNotEmpty && currentIndex.value >= questions.length - 1;

  int get answeredCount => answers.length;

  DateTime? get expiresAt => _attempt?.expiresAt;

  bool get isCurrentQuestionFlagged =>
      flaggedQuestionIds.contains(currentQuestion.id);

  Set<int> get answeredIndices {
    return {
      for (var i = 0; i < questions.length; i++)
        if (answers.containsKey(questions[i].id)) i,
    };
  }

  Set<int> get flaggedIndices {
    return {
      for (var i = 0; i < questions.length; i++)
        if (flaggedQuestionIds.contains(questions[i].id)) i,
    };
  }

  @override
  void onInit() {
    super.onInit();
    args = TestSessionArgs.fromArguments(Get.arguments);
    _pageController = PageController();
    _startedAt = DateTime.now();
    _loadAttempt();
  }

  Future<void> _loadAttempt() async {
    isLoading.value = true;
    try {
      if (!Get.find<AuthService>().hasAccount) {
        throw ApiException(message: 'auth_required_for_tests'.tr);
      }

      final attempt = await _startOrResume();
      _attempt = attempt;
      if (attempt.startedAt != null) _startedAt = attempt.startedAt!;

      questions.assignAll(attempt.questions.map(QuestionModel.fromAttempt));
      if (questions.isEmpty) {
        hasNoQuestions.value = true;
        return;
      }

      for (final q in attempt.questions) {
        final label = q.selectedLabel;
        if (label != null) answers[q.questionId] = label;
        if (q.flagged) flaggedQuestionIds.add(q.questionId);
      }

      final initialIndex = args.initialQuestionIndex ?? _firstUnansweredIndex();
      if (initialIndex > 0) {
        await _applyInitialIndex(initialIndex);
      } else {
        selectedOptionId.value = answers[currentQuestion.id];
      }
      _startQuestionTimer();
      _startDeadlineTimer();
    } on ApiException catch (e) {
      if (isClosed) return;
      SnackbarHelper.showError(e.message);
      Future.microtask(Get.back);
    } catch (_) {
      if (isClosed) return;
      SnackbarHelper.showError('error_generic'.tr);
      Future.microtask(Get.back);
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<ExamAttempt> _startOrResume() async {
    final attemptId = args.attemptId;
    if (attemptId != null) return _exam.getAttempt(attemptId);

    switch (args.review) {
      case ReviewKind.mistakes:
        return _exam.replayMistakes(subjectId: args.subjectId);
      case ReviewKind.weakTopics:
        return _exam.reviewWeakTopics(subjectId: args.subjectId);
      case null:
        break;
    }

    final quizId = args.quizId;
    if (quizId == null) {
      throw ApiException(message: 'test_session_no_questions'.tr);
    }
    try {
      return await _exam.startAttempt(
        quizId,
        payWithCoins: args.payWithCoins,
      );
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      final inProgress = await _exam.getInProgress();
      for (final attempt in inProgress) {
        if (attempt.quizId == quizId) return attempt;
      }
      rethrow;
    }
  }

  int _firstUnansweredIndex() {
    if (answers.isEmpty) return 0;
    for (var i = 0; i < questions.length; i++) {
      if (!answers.containsKey(questions[i].id)) return i;
    }
    return 0;
  }

  Future<void> _applyInitialIndex(int index) async {
    final safeIndex = index.clamp(0, questions.length - 1);
    currentIndex.value = safeIndex;
    selectedOptionId.value = answers[currentQuestion.id];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pageController.hasClients) pageController.jumpToPage(safeIndex);
    });
  }

  void _startQuestionTimer() {
    _currentQuestionStartedAt = DateTime.now();
  }

  Timer? _deadlineTimer;

  void _startDeadlineTimer() {
    _deadlineTimer?.cancel();
    final expiresAt = _attempt?.expiresAt;
    if (expiresAt == null) {
      remainingSeconds.value = null;
      return;
    }

    void refresh() {
      final difference = expiresAt.difference(DateTime.now()).inMilliseconds;
      final seconds = difference <= 0 ? 0 : (difference + 999) ~/ 1000;
      remainingSeconds.value = seconds;
      if (seconds == 0) {
        _deadlineTimer?.cancel();
        if (!_sessionCompleted && !isFinishing.value) _finishSession();
      }
    }

    refresh();
    if (remainingSeconds.value != 0) {
      _deadlineTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => refresh(),
      );
    }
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
    _deadlineTimer?.cancel();
    _pageController?.dispose();
    super.onClose();
  }

  DateTime _lastOptionTapTime = DateTime.fromMillisecondsSinceEpoch(0);

  void selectOption(String optionId) {
    if (isTransitioning.value || isFinishing.value) return;
    final now = DateTime.now();
    if (now.difference(_lastOptionTapTime) < const Duration(milliseconds: 150)) {
      return;
    }
    _lastOptionTapTime = now;
    final questionId = currentQuestion.id;

    if (selectedOptionId.value == optionId) {
      selectedOptionId.value = null;
      answers.remove(questionId);
      HapticHelper.light();
      _sendAnswer(questionId, null);
      return;
    }

    HapticHelper.selection();
    selectedOptionId.value = optionId;
    answers[questionId] = optionId;
    _sendAnswer(questionId, optionId);
  }

  void toggleFlag() {
    if (isTransitioning.value || isFinishing.value) return;

    final questionId = currentQuestion.id;
    final flagged = !flaggedQuestionIds.contains(questionId);
    if (flagged) {
      flaggedQuestionIds.add(questionId);
      HapticHelper.medium();
    } else {
      flaggedQuestionIds.remove(questionId);
      HapticHelper.light();
    }
    final attemptId = _attempt?.attemptId;
    if (attemptId == null) return;
    _track(
      _exam
          .flag(attemptId: attemptId, questionId: questionId, flagged: flagged)
          .catchError((_) {}),
    );
  }

  void _sendAnswer(String questionId, String? label) {
    final attemptId = _attempt?.attemptId;
    if (attemptId == null) return;
    _track(() async {
      try {
        await _exam.answer(
          attemptId: attemptId,
          questionId: questionId,
          label: label,
        );
      } on ApiException catch (e) {
        if (e.status == 410) {
          SnackbarHelper.showError('test_attempt_expired'.tr);
          await _finishSession();
          return;
        }
        SnackbarHelper.showError(e.message);
      } catch (_) {
        SnackbarHelper.showError('error_generic'.tr);
      }
    }());
  }

  void _track(Future<void> future) {
    _pendingWrites.add(future);
    future.whenComplete(() => _pendingWrites.remove(future));
  }

  Future<void> goToQuestion(int targetIndex) async {
    if (isTransitioning.value) return;
    if (targetIndex == currentIndex.value) return;
    if (targetIndex < 0 || targetIndex >= questions.length) return;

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
    } finally {
      isTransitioning.value = false;
    }
  }

  Future<void> openQuestionNavigator() async {
    if (isTransitioning.value || isFinishing.value) return;
    HapticHelper.light();

    final result = await QuestionNavigatorSheet.show(
      currentIndex: currentIndex.value,
      total: questions.length,
      answeredIndices: answeredIndices,
      flaggedIndices: flaggedIndices,
    );

    if (result == null) return;
    if (result.finish) {
      await requestFinish();
      return;
    }
    final targetIndex = result.index;
    if (targetIndex == null) return;
    await goToQuestion(targetIndex);
  }

  Future<void> goNext() async {
    if (isTransitioning.value || isFinishing.value) return;

    if (isLastQuestion) {
      await requestFinish();
      return;
    }

    await goToQuestion(currentIndex.value + 1);
  }

  bool _isRequestingFinish = false;

  /// Finish from the question navigator sheet or the last-question CTA.
  Future<void> requestFinish() async {
    if (isTransitioning.value || isFinishing.value || _isRequestingFinish) {
      return;
    }
    _isRequestingFinish = true;
    try {
      final unanswered =
          questions.where((q) => !answers.containsKey(q.id)).length;
      if (unanswered > 0) {
        final confirmed = await _confirmFinish(unanswered);
        if (!confirmed) return;
      }
      HapticHelper.success();
      await _finishSession();
    } finally {
      _isRequestingFinish = false;
    }
  }

  Future<void> goPrevious() async {
    if (isTransitioning.value || currentIndex.value == 0) return;
    await goToQuestion(currentIndex.value - 1);
  }

  Future<bool> _confirmFinish(int unanswered) async {
    final result = await SoftDialog.show<bool>(
      title: 'test_finish_unanswered_title'.tr,
      message: 'test_finish_unanswered_message'.trParams({
        'total': '${questions.length}',
        'unanswered': '$unanswered',
      }),
      icon: AppIcons.warning,
      iconBackground: AppColors.secondary.withValues(alpha: 0.9),
      iconColor: AppColors.secondaryDark,
      cancelLabel: 'cancel'.tr,
      confirmLabel: 'test_finish_confirm'.tr,
      confirmBackground: AppColors.primary,
      confirmForeground: AppColors.primaryDark,
      onCancel: () => Get.back(result: false),
      onConfirm: () => Get.back(result: true),
    );
    return result ?? false;
  }

  Future<void> _finishSession() async {
    final attempt = _attempt;
    if (attempt == null || _sessionCompleted || isFinishing.value) return;
    isFinishing.value = true;
    if (questions.isNotEmpty) _recordQuestionTime(currentQuestion.id);

    try {
      if (_pendingWrites.isNotEmpty) {
        await Future.wait(_pendingWrites.toList());
      }
      final previousBest =
          attempt.quizId == null ? 0 : _progress.bestStarsFor(attempt.quizId!);
      final apiResult = await _exam.finish(attempt.attemptId);
      _sessionCompleted = true;

      final result = _toResultModel(apiResult, previousBest);
      final earnedXp = await _progress.recordTestResult(result);
      if (Get.isRegistered<MistakesService>()) {
        Get.find<MistakesService>().syncRemote();
      }
      Get.offNamed(
        AppRoutes.testResult,
        arguments: _toResultModel(apiResult, previousBest, earnedXp: earnedXp),
      );
    } on ApiException catch (e) {
      SnackbarHelper.showError(e.message);
    } catch (_) {
      SnackbarHelper.showError('error_generic'.tr);
    } finally {
      isFinishing.value = false;
    }
  }

  TestResultModel _toResultModel(
    AttemptResult api,
    int previousBest, {
    int earnedXp = 0,
  }) {
    return TestResultModel.fromAttemptResult(
      api,
      topicId: args.topicId,
      topicTitle: args.topicTitle,
      mode: args.mode,
      questionIds: [for (final q in questions) q.id],
      answers: answers,
      flaggedQuestionIds: flaggedQuestionIds,
      questionDurations: _questionDurations,
      previousBest: previousBest,
      fallbackDurationSeconds: DateTime.now().difference(_startedAt).inSeconds,
      fallbackQuizId: _attempt?.quizId,
      review: args.review,
      subjectId: args.subjectId,
      earnedXp: earnedXp,
    );
  }

  bool handleBackPress() {
    if (isTransitioning.value || isFinishing.value) return false;

    if (answeredCount == 0 && flaggedQuestionIds.isEmpty) {
      leaveSession();
      return false;
    }

    SoftDialog.show(
      title: 'test_exit_title'.tr,
      message: 'test_exit_message'.tr,
      icon: AppIcons.logout,
      iconBackground: AppColors.sky.withValues(alpha: 0.9),
      iconColor: AppColors.primary,
      cancelLabel: 'cancel'.tr,
      confirmLabel: 'test_exit_confirm'.tr,
      confirmBackground: AppColors.primary,
      confirmForeground: AppColors.primaryDark,
      onConfirm: () {
        Get.back();
        leaveSession();
      },
    );
    return false;
  }

  void leaveSession() {
    Get.back();
  }
}
