import 'package:hazirol_mobile/features/leaderboard/weekly_changes.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/data/api/api_reward_repository.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/load_state_illustration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/network_image_view.dart';
import 'package:hazirol_mobile/core/design_system/widgets/question_slide_transition.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/quiz_controller.dart';
import 'package:hazirol_mobile/features/quiz/quiz_result_screen.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
import 'package:hazirol_mobile/features/quiz/widgets/quiz_motion.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.quizId,
    required this.topicId,
    required this.subject,
    required this.quizTitle,
    this.previousMistakes = const {},
  });

  final String quizId;
  final String topicId;
  final Subject subject;
  final String quizTitle;
  final Set<String> previousMistakes;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  final _progressKey = GlobalKey();
  final _finishKey = GlobalKey();
  QuizController? _controller;
  int _goalBeforeStart = 0;
  int? _previousStars;
  int? _previousBest;
  bool _firstTest = false;
  bool _navigatedToResult = false;
  bool _isExitDialogOpen = false;
  bool _isExiting = false;
  String? _lastDisplayedError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller?.syncTimer();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final deps = AppScope.of(context);
      _goalBeforeStart = deps.progressRepository.getDailySolvedCount();
      final progress = deps.progressRepository.getQuizProgress(widget.quizId);
      _previousStars = progress?.earnedStars;
      _previousBest = progress?.bestScorePercent;
      _firstTest = deps.progressRepository.getCompletedQuizzesCount() == 0;
      _controller = QuizController(
        quizId: widget.quizId,
        topicId: widget.topicId,
        subjectId: widget.subject.id,
        quizTitle: widget.quizTitle,
        quizRepository: deps.quizRepository,
        progressRepository: deps.progressRepository,
      )
        ..addListener(_onControllerChanged)
        ..load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller == null) return;
    final err = controller.errorMessage;
    if (err != null &&
        err != _lastDisplayedError &&
        controller.currentQuestion != null &&
        mounted) {
      _lastDisplayedError = err;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(err)));
      });
    } else if (err == null) {
      _lastDisplayedError = null;
    }

    if (_navigatedToResult) return;
    final result = controller.result;
    if (controller.isCompleted && result != null && controller.isServerGraded) {
      if (_isExitDialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop(false);
        _isExitDialogOpen = false;
      }
      _openResult(result);
    }
  }

  Future<void> _handleExit() async {
    if (_isExiting || _isExitDialogOpen) return;
    final controller = _controller;
    if (controller == null ||
        !controller.hasProgress ||
        controller.isCompleted) {
      _isExiting = true;
      if (mounted) Navigator.of(context).pop();
      return;
    }

    _isExitDialogOpen = true;
    final shouldLeave = await showIziExitDialog(
      context,
      title: 'Testdən çıxmaq istəyirsən?',
      stayLabel: 'Davam et',
      message: controller.isServerGraded
          ? 'Cavabların saxlanacaq. Sonra qaldığın yerdən davam edə bilərsən.'
          : 'İndi çıxsan, bu testdə verdiyin cavablar saxlanmayacaq.',
    );
    _isExitDialogOpen = false;

    if (shouldLeave == true && mounted) {
      _isExiting = true;
      await controller
          .saveProgressOnExit()
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _handleContinue() async {
    final controller = _controller!;
    final deps = AppScope.of(context);
    final before = deps.progressRepository.getDailySolvedCount();
    final previousStars = controller.isLastQuestion
        ? deps.progressRepository.getQuizProgress(widget.quizId)?.earnedStars
        : null;
    final result = await controller.nextQuestion();
    if (!mounted || result == null) return;

    await _openResult(
      result,
      beforeCount: before,
      previousStars: previousStars,
    );
  }

  Future<void> _handleServerSubmit() async {
    final controller = _controller!;
    try {
      final result = await controller.submitAndAdvance();
      if (!mounted || result == null) return;
      await _openResult(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Cavab göndərilmədi. İnterneti yoxla.'),
          ),
        );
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content:
                Text('Nəticə alınmadı. İnterneti yoxlayıb yenidən cəhd et.'),
          ),
        );
    }
  }

  Future<void> _openResult(
    QuizAttemptResult result, {
    int? beforeCount,
    int? previousStars,
  }) async {
    if (_navigatedToResult || !mounted) return;
    _navigatedToResult = true;

    final deps = AppScope.of(context);
    if (deps.rewards is ApiRewardRepository) {
      unawaited((deps.rewards as ApiRewardRepository).refreshCoins());
    }
    final xpGain =
        !(_controller?.isServerGraded ?? false) && result.correctCount > 0
            ? _creditXp(deps, result.correctCount * 10)
            : null;
    final goal = deps.authRepository.currentUser?.dailyGoalQuestions;
    final before = beforeCount ?? _goalBeforeStart;
    final prevStars = previousStars ?? _previousStars;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => WeeklyCelebration(
            changes: deps.weeklyChanges,
            child: QuizResultScreen(
              result: result,
              xpGain: xpGain,
              previousBest: _previousBest,
              firstTest: _firstTest,
              previousMistakeCount: widget.previousMistakes.length,
              correctedCount: result.correctedCount(widget.previousMistakes),
              improvedStars:
                  prevStars != null && result.earnedStars > prevStars,
              reachedGoal: goal != null &&
                  before < goal &&
                  deps.progressRepository.getDailySolvedCount() >= goal,
              subject: widget.subject,
            )),
      ),
    );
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
      return selected == optionId
          ? OptionCardState.selected
          : OptionCardState.idle;
    }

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
              return const Center(
                  child: RewardAnimation(RewardMotion.loading, size: 108));
            }

            final question = controller.currentQuestion;
            if (question == null) {
              return SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LoadStateIllustration(error: controller.loadError),
                        Text(
                          controller.errorMessage ??
                              'Bu test üçün sual tapılmadı.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          alignment: WrapAlignment.center,
                          children: [
                            TactileButton(
                              label: 'Yenidən cəhd et',
                              isExpanded: false,
                              onPressed: controller.load,
                            ),
                            TactileButton(
                              label: 'Geri qayıt',
                              isExpanded: false,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final perfect = controller.hasPerfectFinish;
            final content = Column(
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
                        IconButton(
                          onPressed: _handleExit,
                          tooltip: 'Testdən çıx',
                          icon: PhosphorIcon(
                            PhosphorIconsBold.x,
                            color: palette.muted,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: QuizProgress(
                            key: _progressKey,
                            progress: controller.progress,
                            perfect: perfect,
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
                                        (controller.remainingSeconds ?? 0) <= 60
                                            ? palette.error
                                            : palette.ink,
                                    fontSize: 12,
                                  ),
                            ),
                          ),
                        ],
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.questionBackground,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${controller.currentIndex + 1}/${controller.questions.length}',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: palette.questionInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.xl,
                    ),
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : questionSlideTransitionDuration,
                      reverseDuration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : questionSlideTransitionDuration,
                      transitionBuilder: questionSlideTransition,
                      child: Column(
                        key: ValueKey<String>(question.id),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.quizTitle,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: accent.primary,
                                  fontSize: 13,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border:
                                  Border.all(color: palette.border, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  question.prompt,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                if (question.imageUrl != null &&
                                    question.imageUrl!.trim().isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  NetworkImageView(
                                    url: question.imageUrl,
                                    maxHeight: 220,
                                    semanticLabel: 'Sual şəkli',
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          for (var i = 0; i < question.options.length; i++) ...[
                            if (i > 0)
                              const SizedBox(height: AppSpacing.sm + 2),
                            Stack(children: [
                              TactileOptionCard(
                                labelId: question.options[i].id,
                                text: question.options[i].text,
                                imageUrl: question.options[i].imageUrl,
                                accentColor: AppColors.iziOrange,
                                state: _optionStateFor(
                                  question,
                                  question.options[i].id,
                                ),
                                onTap: controller.isChecked ||
                                        controller.isSubmitting
                                    ? null
                                    : () => controller
                                        .selectOption(question.options[i].id),
                              ),
                              if (controller.isCurrentCorrect &&
                                  controller.selectedOptionId ==
                                      question.options[i].id)
                                const Positioned.fill(child: AnswerShine()),
                            ]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: controller.isChecked
                      ? FeedbackBannerSheet(
                          key: const ValueKey('feedback_banner'),
                          finishKey: perfect ? _finishKey : null,
                          run: controller.currentRun,
                          isCorrect: controller.isCurrentCorrect,
                          correctOptionId: question.correctOptionId,
                          explanation: question.explanation,
                          isLastQuestion: controller.isLastQuestion,
                          isSubmitting: controller.isSubmitting,
                          onContinue: _handleContinue,
                        )
                      : Container(
                          key: const ValueKey('check_bar'),
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.md,
                            AppSpacing.xl,
                            AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: palette.canvas,
                            border: Border(
                              top: BorderSide(color: palette.border, width: 1),
                            ),
                          ),
                          child: SafeArea(
                            top: false,
                            child: TactileButton(
                              label: controller.isTimeExpired &&
                                      !controller.isCompleted
                                  ? 'Nəticəyə bax (Yenidən yoxla)'
                                  : controller.isServerGraded
                                      ? (controller.isLastQuestion
                                          ? 'Nəticəyə bax'
                                          : 'Davam et')
                                      : 'Yoxla',
                              backgroundColor: accent.primary,
                              shadowColor: accent.shadow,
                              onPressed: controller.isSubmitting
                                  ? null
                                  : (controller.isTimeExpired &&
                                          !controller.isCompleted)
                                      ? _handleAutoFinishRetry
                                      : (controller.selectedOptionId != null
                                          ? (controller.isServerGraded
                                              ? _handleServerSubmit
                                              : controller.checkAnswer)
                                          : null),
                            ),
                          ),
                        ),
                ),
              ],
            );
            return Stack(fit: StackFit.expand, children: [
              content,
              if (perfect) PerfectStrike(bar: _progressKey, button: _finishKey),
            ]);
          },
        ),
      ),
    );
  }
}
