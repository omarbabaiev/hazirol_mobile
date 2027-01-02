import 'weekly_record.dart';
import 'package:hazirol_mobile/core/design_system/widgets/success_gleam.dart';
import 'package:hazirol_mobile/features/quiz/widgets/izi_reaction.dart';
import 'package:hazirol_mobile/features/rewards/xp_boost_badge.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/features/quiz/resume_attempt.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/features/energy/quiz_energy_options.dart';
import 'package:hazirol_mobile/features/energy/energy_charge.dart';
import 'package:hazirol_mobile/features/energy/energy_controller.dart';
import 'result_reveal.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/features/quiz/widgets/question_header.dart';
import 'package:hazirol_mobile/features/quiz/widgets/question_feedback_actions.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'dart:async';
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/features/quiz/widgets/quiz_exit_sheet.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/api/api_energy_controller.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/data/repositories/quiz_repository.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/question_slide_transition.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/energy/energy_art.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';
import 'package:hazirol_mobile/features/quiz/widgets/izi_checkpoint.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.quizId,
    required this.topicId,
    this.topicTitle,
    required this.subject,
    required this.quizTitle,
    this.practiceIds = const {},
    this.isSpacedReview = false,
    this.previousMistakes = const {},
    this.sessionLoader,
    this.energyPromptShown = false,
  });

  final bool energyPromptShown;
  final Set<String> practiceIds;
  final bool isSpacedReview;
  final String quizId;
  final String topicId;
  final String? topicTitle;
  final Subject subject;
  final String quizTitle;
  final Set<String> previousMistakes;
  final Future<QuizSession> Function()? sessionLoader;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  QuizController? _controller;
  int _goalBeforeStart = 0;
  int? _xpBeforeStart;
  int? _previousStars;
  int? _previousBest;
  bool _firstTest = false;
  WeeklyBaseline? _weeklyBaseline;
  bool _saveFailed = false;
  bool _openingHint = false;
  final Set<String> _revealedHints = {};
  final Map<String, Set<String>> _eliminatedOptions = {};
  final Set<String> _prefetchedImageUrls = {};

  String? _account;
  Set<String> _savedMedals = const {};
  AchievementReport? _achievementsBefore;
  int? _initialCompletedTopics;
  Subject? _initialSubject;
  bool _navigatedToResult = false;
  QuizExitRoute? _exitSheet;
  bool _isExiting = false;
  String? _lastDisplayedError;

  bool get _isRetake => (_previousStars ?? 0) > 0 || (_previousBest ?? 0) > 0;

  bool get _isMockExam =>
      widget.sessionLoader != null || (_controller?.remainingSeconds != null);

  bool get _usesEnergy =>
      widget.practiceIds.isEmpty &&
      !widget.isSpacedReview &&
      !_isMockExam &&
      !_isRetake;

  final _energyBadge = GlobalKey();
  Future<int>? _pendingBonus;
  bool _charging = false;
  bool _entryChecked = false;
  bool _showingEntrySheet = false;

  Future<void> _checkEntryEnergy(QuizController controller) async {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        controller.hasProgress ||
        controller.isCompleted) {
      return;
    }
    final energy = AppScope.of(context).energy;
    final state = energy.state;
    if (state.isFull ||
        state.current > 10 ||
        (widget.energyPromptShown && state.hasEnergy)) {
      return;
    }

    _showingEntrySheet = true;
    controller.setForeground(false);
    try {
      await showLowEnergySheet(context);
      if (mounted &&
          energy.state.isEmpty &&
          ModalRoute.isCurrentOf(context) == true) {
        await Navigator.of(context).maybePop();
      }
    } finally {
      _showingEntrySheet = false;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (mounted) {
        controller.setForeground(
            lifecycle == null || lifecycle == AppLifecycleState.resumed);
      }
    }
  }

  Future<void> _showBonus(Future<int> award) async {
    _charging = true;
    try {
      final gained = await award;
      if (!mounted ||
          gained <= 0 ||
          ModalRoute.of(context)?.isCurrent != true ||
          AppScope.of(context).authRepository.currentUser?.accountKey !=
              _account) {
        return;
      }
      AppHaptics.reward();
      Sfx.energyCharge.play();
      if (MediaQuery.disableAnimationsOf(context)) {
        showIziNotice(context, '+$gained enerji əlavə olundu!');
        return;
      }
      await showGeneralDialog<void>(
        context: context,
        barrierColor: Colors.transparent,
        transitionDuration: Duration.zero,
        pageBuilder: (dialog, _, __) => PopScope(
          canPop: false,
          child: IgnorePointer(
              child: EnergyCharge(
            target: _energyBadge,
            targetFraction: .5,
            amount: gained,
            onDone: () => Navigator.of(dialog).pop(),
          )),
        ),
      );
    } finally {
      _charging = false;
    }
  }

  Future<void>? _energyWrite;
  bool _waiting = false;

  void _handleCheckAnswer() {
    final controller = _controller!;
    if (controller.isChecked || controller.selectedOptionId == null) return;
    if (_accountChanged(AppScope.of(context))) return;
    final wasRetry = controller.isInRetryPhase;
    controller.checkAnswer();
    if (!_usesEnergy || wasRetry || !controller.isChecked) return;
    _energyWrite = AppScope.of(context).energy.consume(1).then<void>((_) {},
        onError: (Object _) {
      if (mounted) showIziNotice(context, 'Enerji yenilənmədi.');
    });
    if (controller.isCurrentCorrect &&
        controller.currentRun > 0 &&
        controller.currentRun % EnergyController.streakLength == 0) {
      _pendingBonus = AppScope.of(context).energy.grantStreakBonus();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Sfx.preload([...Sfx.quizPreload, Sfx.energyCharge]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _controller?.setForeground(
        !_showingEntrySheet && state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed) {
      _controller?.syncTimer();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final deps = AppScope.of(context);
      _account = deps.authRepository.currentUser?.accountKey;
      if (_account != null) _savedMedals = deps.achievements.medals(_account!);
      _weeklyBaseline = WeeklyBaseline.capture(deps.progressRepository);
      _goalBeforeStart = deps.progressRepository.getDailySolvedCount();
      _xpBeforeStart = deps.authRepository.currentUser?.xpPoints;
      final progress = deps.progressRepository.getQuizProgress(widget.quizId);
      _previousStars = progress?.earnedStars;
      _previousBest = progress?.bestScorePercent;
      _firstTest = deps.progressRepository.getCompletedQuizzesCount() == 0;
      _achievementsBefore = AchievementEvaluator.evaluate(
        user: deps.authRepository.currentUser,
        progress: deps.progressRepository,
        wallet: deps.rewards.state,
        store: deps.achievements,
      );
      unawaited(_captureInitialTopics(deps));
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      _controller = QuizController(
        practiceIds: widget.practiceIds,
        isSpacedReview: widget.isSpacedReview,
        sessionLoader: widget.sessionLoader,
        onEnergyUpdated: (json) {
          final energy = deps.energy;
          if (mounted && energy is ApiEnergyController) {
            energy.applyServerJson(json);
          }
        },
        quizId: widget.quizId,
        topicId: widget.topicId,
        subjectId: widget.subject.id,
        quizTitle: widget.quizTitle,
        quizRepository: deps.quizRepository,
        progressRepository: deps.progressRepository,
      )
        ..setForeground(
            lifecycle == null || lifecycle == AppLifecycleState.resumed)
        ..addListener(_onControllerChanged)
        ..load();
    }
  }

  // A saved local attempt must remain accessible if its optional metadata fails.
  Future<void> _achievementWrite(
      AppDependencies deps, Future<void> write) async {
    try {
      await write;
    } catch (error) {
      if (deps.progressRepository is! LocalProgressRepository) rethrow;
      debugPrint('Local quiz achievement write failed (${error.runtimeType})');
    }
  }

  Future<void> _captureInitialTopics(AppDependencies deps) async {
    try {
      final subjects = await deps.catalogRepository.getSubjects();
      if (!mounted ||
          deps.authRepository.currentUser?.accountKey != _account ||
          _navigatedToResult) {
        return;
      }
      final completed =
          subjects.fold<int>(0, (sum, s) => sum + s.completedTopics);
      _initialCompletedTopics = completed;
      _initialSubject =
          subjects.where((s) => s.id == widget.subject.id).firstOrNull;
      final user = deps.authRepository.currentUser;
      if (user != null) {
        unawaited(
          _achievementWrite(
              deps,
              deps.achievements
                  .cacheCompletedTopics(user.accountKey, completed)),
        );
      }
      _achievementsBefore = AchievementEvaluator.evaluate(
        user: user,
        progress: deps.progressRepository,
        wallet: deps.rewards.state,
        store: deps.achievements,
        completedTopicsCount: completed,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.removeListener(_onControllerChanged);
    _stepTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _prefetchUpcomingImages(QuizController controller) {
    if (!mounted || controller.questions.isEmpty) return;
    final start = controller.currentIndex + 1;
    final end = (start + 2).clamp(0, controller.questions.length);
    for (var i = start; i < end; i++) {
      final q = controller.questions[i];
      final urls = [
        q.imageUrl,
        for (final o in q.options) o.imageUrl,
      ];
      for (final raw in urls) {
        if (raw == null || raw.isEmpty) continue;
        if (!_prefetchedImageUrls.add(raw)) continue;
        final uri = NetworkImageView.resolveUri(raw);
        if (uri == null) continue;
        unawaited(
          precacheImage(NetworkImage(uri.toString()), context)
              .catchError((Object _) {}),
        );
      }
    }
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller == null) return;
    if (controller.isCompleted &&
        controller.result != null &&
        !_navigatedToResult) {
      final finished = controller.result!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_navigatedToResult &&
            ModalRoute.isCurrentOf(context) == true) {
          unawaited(_openResult(finished));
        }
      });
    }
    if (!controller.isLoading && controller.questions.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prefetchUpcomingImages(controller);
      });
    }
    if (!_entryChecked &&
        _usesEnergy &&
        widget.sessionLoader == null &&
        !controller.isLoading &&
        controller.currentQuestion != null &&
        controller.remainingSeconds == null) {
      _entryChecked = true;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _checkEntryEnergy(controller));
    }
    final err = controller.errorMessage;
    if (err != null &&
        err != _lastDisplayedError &&
        controller.currentQuestion != null &&
        mounted) {
      _lastDisplayedError = err;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showIziNotice(context, err);
      });
    } else if (err == null) {
      _lastDisplayedError = null;
    }

    if (_navigatedToResult) return;
    final result = controller.result;
    if (controller.isCompleted && result != null && controller.isServerGraded) {
      if (_exitSheet?.isCurrent == true) {
        Navigator.of(context, rootNavigator: true).pop(false);
      }
      _openResult(result);
    }
  }

  Future<void> _handleExit() async {
    if (_isExiting || _exitSheet != null || _navigatedToResult) return;
    final controller = _controller;
    if (controller == null ||
        !controller.hasProgress ||
        controller.isCompleted) {
      _isExiting = true;
      if (mounted) Navigator.of(context).pop();
      return;
    }

    final sheet = QuizExitRoute(
      context,
      message: controller.isServerGraded
          ? controller.remainingSeconds == null
              ? 'Cavabların saxlanılıb. Sonra qaldığın yerdən davam edə bilərsən.'
              : 'Sınaqdan çıxsan da, vaxt işləməyə davam edəcək.'
          : 'İndi çıxsan, bu testdə verdiyin cavablar itəcək.',
    );
    setState(() => _exitSheet = sheet);
    Sfx.progressBreak.play();
    final leave = await Navigator.of(context, rootNavigator: true).push(sheet);
    if (!mounted) return;
    Sfx.progressBreak.stop();
    if (_navigatedToResult || controller.isCompleted) return;

    if (leave == true) {
      setState(() => _isExiting = true);
      await controller
          .saveProgressOnExit()
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      if (mounted && !_navigatedToResult) Navigator.of(context).pop();
    } else {
      Sfx.progressRestore.play();
      await sheet.completed;
      if (mounted) setState(() => _exitSheet = null);
    }
  }

  Future<void> _openHint(
      ShopRewardRepository rewards, Question question) async {
    final deps = AppScope.of(context);
    final controller = _controller!;
    if (_openingHint ||
        _revealedHints.contains(question.id) ||
        controller.isChecked ||
        controller.currentQuestion != question ||
        deps.authRepository.currentUser?.accountKey != _account) {
      return;
    }
    setState(() => _openingHint = true);
    try {
      if (rewards.state.hintCount == 0 &&
          !await showShopPurchase(context, ShopItem.hint,
              useImmediately: true)) {
        return;
      }
      if (_accountChanged(deps)) {
        return;
      }
      final attemptId = controller.attemptId;
      if (rewards is ApiRewardRepository &&
          controller.isServerGraded &&
          attemptId != null &&
          attemptId.isNotEmpty) {
        final result = await rewards.consumeHintForQuestion(
          attemptId: attemptId,
          questionId: question.id,
        );
        if (!mounted) return;
        if (result != null && result.eliminatedLabels.isNotEmpty) {
          setState(() {
            _revealedHints.add(question.id);
            _eliminatedOptions[question.id] = result.eliminatedLabels.toSet();
          });
          Sfx.quizHint.play();
          AppHaptics.light();
        } else {
          showIziNotice(context, 'İpucu açılmadı.');
        }
        return;
      }
      final consumed = await rewards.consumeHint();
      if (!mounted) return;
      if (consumed) {
        _revealedHints.add(question.id);
        Sfx.quizHint.play();
        AppHaptics.light();
      } else {
        showIziNotice(context, 'İpucun qalmayıb.');
      }
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'İpucu açılmadı. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => _openingHint = false);
    }
  }

  Future<void> _reportQuestion(Question question) async {
    final deps = AppScope.of(context);
    await showQuestionReportSheet(
      context,
      quizId: widget.quizId,
      attemptId: _controller?.attemptId,
      question: question,
      quizTitle: widget.quizTitle,
      shouldAbort: () => _accountChanged(deps),
    );
  }

  final _seenSteps = <QuizCheckpoint>{};

  QuizCheckpoint? _checkpoint(QuizController controller) {
    if (!AppScope.of(context)
            .studyPreferences
            .enabled(StudyOption.checkpoints) ||
        !controller.isCurrentCorrect ||
        controller.isInRetryPhase ||
        controller.isServerGraded ||
        controller.remainingSeconds != null) {
      return null;
    }
    final step = QuizCheckpoint.at(
        controller.answers.where((a) => a.isCorrect).length,
        controller.questions.length - controller.currentIndex - 1);
    return _seenSteps.contains(step) ? null : step;
  }

  Future<void> _handleContinue() async {
    if (_charging) return;
    if (_waiting) return;
    if (_energyWrite != null) {
      _waiting = true;
      await _energyWrite;
      _energyWrite = null;
      _waiting = false;
      if (!mounted) return;
    }
    final award = _pendingBonus;
    _pendingBonus = null;
    final step = _checkpoint(_controller!);
    if (step != null) {
      _charging = true;
      try {
        final gained = await award ?? 0;
        if (!mounted ||
            _accountChanged(AppScope.of(context)) ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        await _showCheckpoint(step, gained);
      } finally {
        _charging = false;
      }
      if (!mounted || _accountChanged(AppScope.of(context))) return;
    } else if (award != null) {
      await _showBonus(award);
      if (!mounted) return;
    }
    final controller = _controller!;
    final deps = AppScope.of(context);
    if (_usesEnergy &&
        !controller.isLastQuestion &&
        !controller.hasPendingRetries &&
        !controller.isInRetryPhase &&
        !deps.energy.state.hasEnergy) {
      final refilled = await showOutOfEnergySheet(context);
      if (!mounted || !refilled) return;
    }
    final before = deps.progressRepository.getDailySolvedCount();
    final previousStars = controller.isLastQuestion
        ? deps.progressRepository.getQuizProgress(widget.quizId)?.earnedStars
        : null;
    if (_accountChanged(deps)) return;
    QuizAttemptResult? result;
    try {
      result = await controller.nextQuestion();
    } catch (_) {
      if (mounted) {
        setState(() => _saveFailed = true);
        showIziNotice(
            context, 'Nəticə saxlanmadı. Cavabların bu ekranda qalıb.');
      }
      return;
    }
    if (!mounted || result == null) return;

    await _openResult(
      result,
      beforeCount: before,
      previousStars: previousStars,
    );
  }

  Future<void> _showCheckpoint(QuizCheckpoint step, int gained) async {
    _seenSteps.add(step);
    final serverGraded = _controller!.isServerGraded;
    AppHaptics.reward();
    step.sound.play();
    await showGeneralDialog<void>(
      context: context,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 140),
      pageBuilder: (_, __, ___) =>
          IziCheckpoint(step: step, energy: gained, serverGraded: serverGraded),
    );
  }

  QuizCheckpoint? _timedStep;
  Timer? _stepTimer;

  Future<void> _handleServerCheck() async {
    final controller = _controller!;
    if (controller.isChecked || controller.selectedOptionId == null) return;
    final deps = AppScope.of(context);
    if (_accountChanged(deps)) return;
    final wasRetry = controller.isInRetryPhase;
    final question = controller.currentQuestion;
    final attemptId = controller.attemptId;
    try {
      final usedInstantCheck = controller.isUntimedServerLesson &&
          !wasRetry &&
          (question?.hasImmediateAnswer ?? false);
      final check = await controller.submitAndCheck();
      if (!mounted || check == null || wasRetry || !_usesEnergy) return;
      final energy = deps.energy;
      // Backend already deducted energy during PUT /answer and returned the
      // updated snapshot inline; avoid a duplicate POST /energy/consume call.
      if (check.energy != null && energy is ApiEnergyController) {
        energy.applyServerJson(check.energy!);
        return;
      }
      if (usedInstantCheck) return;
      if (energy is ApiEnergyController &&
          attemptId != null &&
          question != null) {
        _energyWrite = energy
            .consumeForQuestion(attemptId: attemptId, questionId: question.id)
            .then<void>((_) {}, onError: (Object _) {
          if (mounted) showIziNotice(context, 'Enerji yenilənmədi.');
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showIziNotice(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showIziNotice(context, 'Cavab göndərilmədi. İnterneti yoxla.');
    }
  }

  Future<void> _handleServerSubmit() async {
    final controller = _controller!;
    try {
      final index = controller.currentIndex;
      final before = controller.answers.length;
      final result = await controller.submitAndAdvance();
      if (!mounted) return;
      if (result != null) {
        await _openResult(result);
        return;
      }
      if (controller.currentIndex == index ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final answered = controller.answers.length;
      final step =
          QuizCheckpoint.at(answered, controller.questions.length - answered);
      if (!AppScope.of(context)
              .studyPreferences
              .enabled(StudyOption.checkpoints) ||
          step == null ||
          answered <= before ||
          _seenSteps.contains(step)) {
        Sfx.quizNext.play();
      } else if (controller.remainingSeconds == null) {
        await _showCheckpoint(step, 0);
      } else {
        _seenSteps.add(step);
        step.sound.play();
        _stepTimer?.cancel();
        setState(() => _timedStep = step);
        _stepTimer = Timer(const Duration(milliseconds: 1750), () {
          if (mounted) setState(() => _timedStep = null);
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showIziNotice(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showIziNotice(context, 'Cavab göndərilmədi. İnterneti yoxla.');
    }
  }

  Future<void> _handleAutoFinishRetry() async {
    final controller = _controller!;
    try {
      final result = await controller.finishServerAttempt();
      if (!mounted || result == null) return;
      await _openResult(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      showIziNotice(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showIziNotice(
          context, 'Nəticə alınmadı. İnterneti yoxlayıb yenidən cəhd et.');
    }
  }

  bool _accountChanged(AppDependencies deps) {
    if (!mounted) return true;
    if (deps.authRepository.currentUser?.accountKey == _account) return false;
    _navigatedToResult = false;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
    return true;
  }

  Future<void> _openResult(
    QuizAttemptResult result, {
    int? beforeCount,
    int? previousStars,
  }) async {
    if (_navigatedToResult || !mounted) return;
    _navigatedToResult = true;

    final deps = AppScope.of(context);
    if (_usesEnergy &&
        _controller!.isServerGraded &&
        deps.authRepository.currentUser?.accountKey == _account) {
      int run = 0, milestones = 0;
      for (final answer in result.answers) {
        run = answer.isCorrect ? run + 1 : 0;
        if (run > 0 && run % EnergyController.streakLength == 0) milestones++;
      }
      if (milestones > 0) {
        await _showBonus(deps.energy.grantStreakBonus(milestones: milestones));
        if (!mounted) return;
      }
    }
    if (_accountChanged(deps)) return;
    final rewardRefresh = deps.rewards is ApiRewardRepository
        ? (deps.rewards as ApiRewardRepository)
            .refreshDiamonds()
            .timeout(const Duration(seconds: 2))
            .catchError((Object e) =>
                logIgnoredError('quiz_screen.refresh_diamonds', e))
        : null;
    final local = deps.progressRepository;
    final practice = widget.practiceIds.isNotEmpty;
    final xpGain = practice
        ? null
        : local is LocalProgressRepository
            ? Future.value(local.gainFor(result.attemptId))
            : (_controller?.isServerGraded ?? false)
                ? _serverXpGain(deps)
                : result.correctCount > 0
                    ? _creditXp(deps, result.correctCount * 10)
                    : null;
    Topic? topic;
    bool finishedSubject = false;
    if (!practice && widget.subject.id.isNotEmpty) {
      try {
        final topics =
            await deps.catalogRepository.getTopics(widget.subject.id);
        topic = topics.where((t) => t.id == result.topicId).firstOrNull;
        finishedSubject =
            topics.isNotEmpty && topics.every((t) => t.isCompleted);
      } catch (_) {/* The saved result remains available offline. */}
    }
    if (rewardRefresh != null) {
      await rewardRefresh;
    }
    if (_accountChanged(deps)) {
      return;
    }
    final goal = deps.rewards.state.goalClaimed
        ? null
        : deps.rewards.state
            .goalFor(deps.authRepository.currentUser?.dailyGoalQuestions ?? 10);
    final before = beforeCount ?? _goalBeforeStart;
    final prevStars = previousStars ?? _previousStars;
    final corrected = result.correctedCount(widget.previousMistakes);
    final improvedStars =
        !practice && prevStars != null && result.earnedStars > prevStars;

    final user = deps.authRepository.currentUser;
    if (user != null) {
      final dailyGoal = deps.rewards.state.goalFor(user.dailyGoalQuestions);
      final reached = !practice &&
          dailyGoal > 0 &&
          deps.progressRepository.getDailySolvedCount() >= dailyGoal;
      final fixes = corrected > 0
          ? corrected
          : improvedStars
              ? 1
              : 0;
      if (local is LocalProgressRepository) {
        if (reached || fixes > 0) {
          await _achievementWrite(
              deps,
              deps.achievements.recordLocalQuiz(user.accountKey,
                  goalDay: reached ? deps.rewards.state.day : null,
                  fixes: fixes));
        }
      } else {
        if (reached) {
          await deps.achievements
              .recordDailyGoalReached(user.accountKey, deps.rewards.state.day);
        }
        if (fixes > 0) {
          await deps.achievements.recordMistakeFixed(user.accountKey, fixes);
        }
      }
    }

    Subject? updated;
    int? completedTopicsAfter = _achievementsBefore?.completedTopics;
    if (_initialCompletedTopics != null && !practice) {
      try {
        final subjects = await deps.catalogRepository.getSubjects();
        updated = subjects.where((s) => s.id == widget.subject.id).firstOrNull;
        completedTopicsAfter =
            subjects.fold<int>(0, (sum, s) => sum + s.completedTopics);
        if (user != null) {
          unawaited(
            _achievementWrite(
                deps,
                deps.achievements.cacheCompletedTopics(
                    user.accountKey, completedTopicsAfter)),
          );
        }
      } catch (_) {}
    }

    if (_accountChanged(deps)) return;
    final after = AchievementEvaluator.evaluate(
      user: deps.authRepository.currentUser,
      progress: deps.progressRepository,
      wallet: deps.rewards.state,
      store: deps.achievements,
      completedTopicsCount: completedTopicsAfter,
    );
    final prior = _achievementsBefore;
    final unlockedAchievements = prior == null
        ? const <UnlockedAchievement>[]
        : AchievementEvaluator.diffUnlocked(prior, after);
    final earned = Medal.earned(after, _savedMedals);
    final newMedals = prior == null
        ? <Medal>[]
        : earned.difference(Medal.earned(prior, _savedMedals)).toList();
    if (user != null && earned.isNotEmpty) {
      unawaited(deps.achievements
          .awardMedals(user.accountKey, earned.map((m) => m.name))
          .catchError(
              (Object e) => debugPrint('Medal save failed: ${e.runtimeType}')));
    }
    if (_accountChanged(deps)) {
      return;
    }

    final initial = _initialSubject;
    CourseGain? gain;
    if (initial != null &&
        updated != null &&
        initial.topicCount == updated.topicCount &&
        updated.completedTopics > initial.completedTopics &&
        updated.completedTopics <= updated.topicCount) {
      gain = CourseGain(initial.name, initial.completedTopics,
          updated.completedTopics, updated.topicCount, 'mövzu');
    } else if (topic != null &&
        (prevStars ?? 0) == 0 &&
        topic.quizzes.any((q) => q.id == result.quizId && q.earnedStars > 0)) {
      gain = CourseGain(topic.title, topic.passedCount - 1, topic.passedCount,
          topic.quizzes.length, 'test');
    }
    final multiplier = local is LocalProgressRepository
        ? local.multiplierFor(result.attemptId)
        : 1;
    final showReveal = !practice &&
        result.totalCount > 0 &&
        deps.studyPreferences.enabled(StudyOption.results);
    final reachedGoal = goal != null &&
        before < goal &&
        deps.progressRepository.getDailySolvedCount() >= goal;
    final details = WeeklyCelebration(
        changes: deps.weeklyChanges,
        child: QuizResultScreen(
          result: result,
          xpGain: xpGain,
          xpMultiplier: multiplier,
          weeklyRecord:
              practice || !deps.studyPreferences.enabled(StudyOption.results)
                  ? null
                  : _weeklyBaseline?.highlight(local),
          previousBest: practice ? null : _previousBest,
          firstTest: _firstTest && !practice,
          topic: topic,
          finishedSubject: finishedSubject,
          practice: practice,
          isSpacedReview: widget.isSpacedReview,
          previousMistakeCount: widget.previousMistakes.length,
          correctedCount: corrected,
          improvedStars: improvedStars,
          reachedGoal: reachedGoal,
          playResultSounds: !showReveal,
          unlockedAchievements: unlockedAchievements,
          newMedals: newMedals,
          subject: widget.subject,
        ));
    if (!mounted) return;
    // The ribbon animates in from the edge itself. A second route slide
    // would move the whole scene and expose the checked question behind it.
    await Navigator.of(context).pushReplacement(showReveal
        ? PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, __, ___) => ResultReveal(
                reachedGoal: reachedGoal,
                result: result,
                subject: widget.subject,
                xp: xpGain,
                xpMultiplier: multiplier,
                gain: deps.studyPreferences.enabled(StudyOption.courseProgress)
                    ? gain
                    : null,
                streak: deps.studyPreferences.enabled(StudyOption.streak) &&
                        before == 0 &&
                        (local is LocalProgressRepository ||
                            deps.rewards.state.streak > 0)
                    ? deps.rewards.state
                    : null,
                details: details),
          )
        : MaterialPageRoute<void>(builder: (_) => details));
  }

  Future<int> _serverXpGain(AppDependencies deps) async {
    final auth = deps.authRepository;
    final before = _xpBeforeStart;
    if (auth is ApiAuthRepository) {
      try {
        await auth.refreshGamificationSnapshot();
      } catch (_) {}
    }
    final after = auth.currentUser?.xpPoints;
    if (before != null && after != null && after > before) {
      return after - before;
    }
    return 0;
  }

  // Keep result navigation independent of persistence. Never show a
  // speculative gain if the account changed or the local write failed.
  Future<int> _creditXp(AppDependencies deps, int delta) async {
    final auth = deps.authRepository;
    final before = auth.currentUser;
    if (before == null) return 0;
    try {
      await auth.awardLocalXp(delta);
      final after = auth.currentUser;
      if (after != null &&
          after.accountKey == before.accountKey &&
          after.xpPoints - before.xpPoints >= delta) {
        return delta;
      }
    } catch (error) {
      debugPrint('Local XP update failed: ${error.runtimeType}');
    }
    return 0;
  }

  String _formatCountdown(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  OptionCardState _optionStateFor(Question question, String optionId) {
    final controller = _controller!;
    final selected = controller.selectedOptionId;

    if (!controller.isChecked) {
      if (_eliminatedOptions[question.id]?.contains(optionId) ?? false) {
        return OptionCardState.dimmed;
      }
      return selected == optionId
          ? OptionCardState.selected
          : OptionCardState.idle;
    }

    if (controller.skipped) return OptionCardState.dimmed;
    if (optionId == question.correctOptionId) {
      return OptionCardState.correct;
    }
    if (optionId == selected) {
      return OptionCardState.incorrect;
    }
    return OptionCardState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final rewards = AppScope.of(context).rewards;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleExit();
      },
      child: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            if (controller.isLoading) {
              return const IziQuizSkeleton();
            }

            if (controller.allAnswersLocked) {
              return SafeArea(
                  child: Center(
                      child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Bütün sualları cavablandırmısan.',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TactileButton(
                      label: 'Nəticəyə bax',
                      onPressed: controller.isSubmitting
                          ? null
                          : _handleAutoFinishRetry),
                  TextButton(
                      onPressed: controller.isSubmitting ? null : _handleExit,
                      child: const Text('Geri qayıt')),
                ]),
              )));
            }
            final question = controller.currentQuestion;
            if (question == null) {
              return SafeArea(
                child: Column(children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child:
                        IziBackButton(onPressed: () => Navigator.pop(context)),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          if (controller.loadError
                              case AttemptConflict(:final attempt))
                            ResumeAttemptCard(
                                attempt: attempt,
                                topicTitle: widget.topicId == attempt.topicId
                                    ? widget.topicTitle
                                    : null,
                                replace: true,
                                onAbandoned: controller.load,
                                subject: widget.subject.id == attempt.subjectId
                                    ? widget.subject
                                    : null)
                          else
                            LoadStateIllustration(error: controller.loadError),
                          Text(
                            controller.errorMessage ??
                                'Bu test üçün sual tapılmadı.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TactileButton(
                            label: 'Yenidən cəhd et',
                            isExpanded: false,
                            onPressed: controller.load,
                          ),
                        ]),
                      ),
                    ),
                  ),
                ]),
              );
            }

            final textScaler = MediaQuery.textScalerOf(context);
            final largeText = textScaler.scale(16) > 20;
            final separateRetryLabel = controller.isInRetryPhase && largeText;
            final retryLabel =
                controller.retryingBlank ? 'Təkrar' : 'Səhv təkrarı';
            final combos = AppScope.of(context)
                .studyPreferences
                .enabled(StudyOption.combos);
            final perfectFinish = combos && controller.isPerfectFinish;
            final actionButton = controller.isChecked
                ? TactileButton(
                    label: _saveFailed || controller.finishFailed
                        ? 'YENİDƏN SAXLA'
                        : controller.isLastQuestion
                            ? 'NƏTİCƏYƏ BAX'
                            : 'DAVAM ET',
                    variant: controller.skipped
                        ? TactileButtonVariant.warning
                        : controller.isCurrentCorrect
                            ? TactileButtonVariant.success
                            : TactileButtonVariant.error,
                    fontSize: FeedbackBannerSheet.buttonFontSize,
                    fontWeight: FeedbackBannerSheet.buttonFontWeight,
                    letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                    onPressed: controller.isSubmitting ? null : _handleContinue,
                  )
                : TactileButton(
                    label:
                        (controller.finishFailed || controller.isTimeExpired) &&
                                !controller.isCompleted
                            ? 'NƏTİCƏYƏ BAX (YENİDƏN YOXLA)'
                            : controller.isServerGraded &&
                                    !controller.isUntimedServerLesson
                                ? (controller.isLastQuestion
                                    ? 'NƏTİCƏYƏ BAX'
                                    : 'DAVAM ET')
                                : 'NÖVBƏTİ',
                    backgroundColor: accent.primary,
                    shadowColor: accent.shadow,
                    fontSize: FeedbackBannerSheet.buttonFontSize,
                    fontWeight: FeedbackBannerSheet.buttonFontWeight,
                    letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                    onPressed: controller.isSubmitting || _openingHint
                        ? null
                        : (controller.finishFailed ||
                                    controller.isTimeExpired) &&
                                !controller.isCompleted
                            ? _handleAutoFinishRetry
                            : (controller.selectedOptionId != null
                                ? (controller.isServerGraded
                                    ? (controller.isUntimedServerLesson
                                        ? _handleServerCheck
                                        : _handleServerSubmit)
                                    : _handleCheckAnswer)
                                : null),
                  );
            final canShowHint = !controller.isChecked &&
                rewards is ShopRewardRepository &&
                ((controller.isServerGraded &&
                        controller.remainingSeconds == null &&
                        controller.attemptId != null) ||
                    (!controller.isServerGraded &&
                        (question.hint?.trim().isNotEmpty ?? false)));
            final hintRevealed = _revealedHints.contains(question.id);
            final eliminated = _eliminatedOptions[question.id];
            final hintText = eliminated == null
                ? question.hint
                : eliminated.length == 1
                    ? '${eliminated.single} variantı yanlışdır.'
                    : '${eliminated.join(', ')} variantları yanlışdır.';
            final hintButton = canShowHint && !hintRevealed
                ? ListenableBuilder(
                    listenable: rewards,
                    builder: (context, _) => QuestionHintButton(
                      label: 'İpucu (${rewards.state.hintCount})',
                      onPressed: _openingHint || controller.isSubmitting
                          ? null
                          : () => _openHint(rewards, question),
                    ),
                  )
                : null;
            final content = QuizDockLayout(
              isChecked: controller.isChecked,
              actionButton: perfectFinish
                  ? SuccessSweep(
                      radius: AppRadius.md,
                      delay: const Duration(milliseconds: 530),
                      child: actionButton,
                    )
                  : actionButton,
              feedback: controller.isChecked
                  ? FeedbackBannerSheet(
                      key: const ValueKey('feedback_banner'),
                      reaction: AppScope.of(context)
                              .studyPreferences
                              .enabled(StudyOption.checkpoints)
                          ? IziReaction.forAnswer(controller)
                          : null,
                      run: controller.currentRun,
                      skipped: controller.skipped,
                      isCorrect: controller.isCurrentCorrect,
                      correctOptionId: question.correctOptionId,
                      explanation: question.explanation,
                      isLastQuestion: controller.isLastQuestion,
                      isSubmitting: controller.isSubmitting,
                      hideButton: true,
                      continueLabel: _saveFailed ? 'YENİDƏN SAXLA' : null,
                      onShare: () => shareQuestion(
                        context,
                        question,
                        quizTitle: widget.quizTitle,
                      ),
                      onReport: () => _reportQuestion(question),
                      onContinue: _handleContinue,
                    )
                  : null,
              body: Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.xl,
                        AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          IziCloseButton(
                            onPressed: _handleExit,
                            tooltip: 'Testdən çıx',
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          ListenableBuilder(
                              listenable: rewards,
                              builder: (_, __) => ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 88),
                                  child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: XpBoostBadge(rewards.state)))),
                          Expanded(
                            child: _timedStep != null && _exitSheet == null
                                ? SizedBox(
                                    height: 38,
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IgnorePointer(
                                                  child: HazirolMascot(
                                                      size: 38,
                                                      mood: _timedStep!.mood,
                                                      showShadowPad: false)),
                                              Text(
                                                  '${_timedStep!.count} cavab!',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium),
                                            ])))
                                : ChunkyProgressBar(
                                    value: controller.progress,
                                    height:
                                        textScaler.scale(13).clamp(13.0, 26.0) +
                                            8,
                                    label: controller.isInRetryPhase
                                        ? null
                                        : '${controller.currentIndex + 1}/${controller.questions.length}',
                                    labelStyle: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          fontSize: AppFontSize.sm,
                                          fontWeight: FontWeight.w700,
                                          height: 1,
                                        ),
                                    fillBuilder: _exitSheet?.wrapFill,
                                    sweep: controller.isCurrentCorrect,
                                    fillGradient: perfectFinish
                                        ? const LinearGradient(colors: [
                                            AppColors.primary,
                                            AppColors.iziOrange
                                          ])
                                        : null,
                                    color: AppColors.iziOrange,
                                    burstTrigger: controller.progressBurstCount,
                                    streakLabel: perfectFinish
                                        ? 'QÜSURSUZ!'
                                        : controller.currentRun >= 2
                                            ? '${controller.currentRun} ardıcıl'
                                            : null,
                                  ),
                          ),
                          if (controller.remainingSeconds != null) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm + 2,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: (controller.remainingSeconds ?? 0) <= 60
                                    ? palette.errorTint
                                    : palette.surfaceElevated,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                _formatCountdown(controller.remainingSeconds!),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color:
                                          (controller.remainingSeconds ?? 0) <=
                                                  60
                                              ? (palette.brightness ==
                                                      Brightness.dark
                                                  ? palette.error
                                                  : const Color(0xFFC62828))
                                              : palette.ink,
                                      fontSize: AppFontSize.xs,
                                    ),
                              ),
                            ),
                          ],
                          if (_usesEnergy) ...[
                            const SizedBox(width: AppSpacing.xs),
                            ListenableBuilder(
                              listenable: AppScope.of(context).energy,
                              builder: (context, _) {
                                final energyState =
                                    AppScope.of(context).energy.state;
                                return EnergyTopBarBadge(
                                  key: _energyBadge,
                                  buttonKey: const Key('quiz_energy_button'),
                                  compact: true,
                                  current: energyState.current,
                                  max: energyState.max,
                                  showDot: false,
                                  onTap: () => showEnergyScreen(context),
                                );
                              },
                            ),
                          ],
                          if (controller.isInRetryPhase &&
                              !separateRetryLabel) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              retryLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: palette.questionInk,
                                    fontWeight: FontWeight.w500,
                                    fontSize: AppFontSize.sm,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : questionSlideTransitionDuration,
                      transitionBuilder: questionSlideTransition,
                      layoutBuilder: (current, previous) => ClipRect(
                        child: Stack(fit: StackFit.expand, children: [
                          for (final old in previous) IgnorePointer(child: old),
                          if (current != null) current,
                        ]),
                      ),
                      // Each turn owns its scroll position, including a repeated retry.
                      child: SingleChildScrollView(
                        key: ValueKey((question.id, controller.retryTurn)),
                        primary: false,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          0,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        child: Column(
                          key: ValueKey<String>(question.id),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (separateRetryLabel)
                              Text(retryLabel,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                            if (controller.isInRetryPhase) ...[
                              Text(
                                  controller.retryRemaining == 0
                                      ? 'Təkrarı tamamladın!'
                                      : 'Bir də sına! ${controller.retryRemaining} sual qalıb.',
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            QuestionHeader(
                              topic: widget.topicTitle ?? widget.quizTitle,
                              prompt: question.prompt,
                            ),
                            if (question.imageUrl?.trim().isNotEmpty ==
                                true) ...[
                              const SizedBox(height: AppSpacing.md),
                              NetworkImageView(
                                  url: question.imageUrl!,
                                  maxHeight: 220,
                                  semanticLabel: 'Sual şəkli'),
                            ],
                            if (hintButton != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              hintButton,
                              const SizedBox(height: AppSpacing.sm),
                            ] else ...[
                              if (canShowHint &&
                                  hintRevealed &&
                                  hintText != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                QuestionHint(hintText),
                              ],
                              const SizedBox(height: AppSpacing.md),
                            ],
                            for (var i = 0;
                                i < question.options.length;
                                i++) ...[
                              if (i > 0)
                                const SizedBox(height: AppSpacing.sm + 2),
                              TactileOptionCard(
                                labelId: question.options[i].id,
                                text: question.options[i].text,
                                imageUrl: question.options[i].imageUrl,
                                accentColor: AppColors.iziOrange,
                                selected: controller.selectedOptionId ==
                                    question.options[i].id,
                                state: _optionStateFor(
                                  question,
                                  question.options[i].id,
                                ),
                                onTap: controller.isChecked ||
                                        controller.isSubmitting ||
                                        (_eliminatedOptions[question.id]
                                                ?.contains(
                                                    question.options[i].id) ??
                                            false)
                                    ? null
                                    : () => controller
                                        .selectOption(question.options[i].id),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                AbsorbPointer(absorbing: _isExiting, child: content),
                if (controller.isCurrentCorrect &&
                    combos &&
                    _checkpoint(controller) == null)
                  AnswerStreakOverlay(
                      run: controller.currentRun, perfectFinish: perfectFinish),
              ],
            );
          },
        ),
      ),
    );
  }
}
