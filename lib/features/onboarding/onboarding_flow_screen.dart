import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/network/push_notifications.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_back_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_time_picker.dart';
import 'evening_reminder_art.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/animated_stagger_item.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/question_slide_transition.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/features/quiz/widgets/review_question_card.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/auth/auth_choice_screen.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/features/quiz/result_reveal.dart';
import 'package:hazirol_mobile/features/quiz/widgets/answer_streak_overlay.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
import 'package:hazirol_mobile/features/quiz/widgets/question_feedback_actions.dart';
import 'package:hazirol_mobile/features/quiz/widgets/question_header.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class OnboardingFlowScreen extends StatefulWidget {
  const OnboardingFlowScreen({super.key});

  @override
  State<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends State<OnboardingFlowScreen> {
  final OnboardingController _controller = OnboardingController();
  late final ConfettiController _confettiController;
  late OnboardingStage _lastStage;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 1200),
    );
    _lastStage = _controller.stage;
    _controller.addListener(_handleStageTransition);
  }

  bool _loadedDraft = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedDraft) return;
    final deps = AppScope.maybeOf(context);
    if (deps == null) return;
    _loadedDraft = true;
    final auth = deps.authRepository;
    if (auth is MockAuthRepository) {
      _controller.attachDraft(deps.profileStore);
      _lastStage = _controller.stage;
    } else if (auth is ApiAuthRepository && auth.syncPostLoginWithServer) {
      _controller.configureRemoteApi(
        tracksLoader: auth.fetchPublicOnboardingTracks,
        diagnosticLoader: auth.fetchPublicDiagnosticQuestions,
        diagnosticChecker: (trackId, answers) => auth.checkPublicDiagnostic(
          trackId: trackId,
          answers: answers,
        ),
        onDiagnosticCompleted: (trackId, answers) async {
          await deps.profileStore.write(
            ApiAuthRepository.pendingDiagnosticKey,
            {
              'trackId': trackId,
              'answers': [
                for (final a in answers)
                  {
                    'questionId': a.questionId,
                    'selectedLabel': a.selectedLabel,
                  },
              ],
            },
          );
        },
        onDiagnosticSkipped: () {
          deps.profileStore.remove(ApiAuthRepository.pendingDiagnosticKey);
        },
      );
      _controller.loadTracks();
    }
  }

  void _handleStageTransition() {
    if (_controller.stage != _lastStage) {
      final prev = _lastStage;
      _lastStage = _controller.stage;
      if (_lastStage == OnboardingStage.hookResult) {
        if (prev == OnboardingStage.diagnosticQuiz &&
            _controller.totalCount > 0) {
          AppHaptics.reward();
        }
        if (prev == OnboardingStage.diagnosticQuiz &&
            _controller.correctCount == _controller.totalCount &&
            !MediaQuery.disableAnimationsOf(context)) {
          _confettiController.play();
        }
      } else if (prev == OnboardingStage.hookResult) {
        _confettiController.stop(clearAllParticles: true);
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleStageTransition);
    _controller.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    if (_controller.stage == OnboardingStage.diagnosticQuiz &&
        (_controller.answers.isNotEmpty ||
            _controller.selectedOptionId != null)) {
      final leave = await showIziExitDialog(
        context,
        title: 'İlk məşqdən çıxmaq istəyirsən?',
        message:
            'Gündəlik hədəf seçiminə qayıdacaqsan. Bu məşqin cavabları saxlanmayacaq.',
      );
      if (!mounted || leave != true) return;
    }
    if (!_controller.goBack()) {
      Navigator.of(context).pop();
    }
  }

  bool _asking = false;
  Future<void> _openAuthChoice(bool enableReminders) async {
    if (_asking) return;
    _asking = true;
    final push = PushNotificationCoordinator.active;
    if (enableReminders && push != null) {
      enableReminders = await push.allowStudy();
      if (!mounted) return;
      if (!enableReminders) {
        showIziNotice(context,
            'Bildiriş icazəsi verilmədi. Daha sonra ayarlardan qoşa bilərsən.');
      }
    }
    _asking = false;
    _controller.setReminders(enableReminders);
    final store = AppScope.maybeOf(context)?.profileStore;
    if (enableReminders) {
      await store?.write(PushNotificationCoordinator.onboardingTimeKey,
          _controller.reminderTimeLabel);
    } else {
      await store?.remove(PushNotificationCoordinator.onboardingTimeKey);
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthChoiceScreen(
          track: _controller.selectedTrack!,
          diagnosticScorePercent: _controller.scorePercent,
          dailyGoalQuestions: _controller.selectedDailyGoal,
          experienceLevel:
              _controller.selectedLevel ?? ExperienceLevel.beginner,
          earnedXp: _controller.earnedXp,
          remindersEnabled: _controller.remindersEnabled,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final selectedTrack = _controller.selectedTrack;
            final accent = selectedTrack != null
                ? palette.accentFor(selectedTrack.accentKey)
                : palette.accentFor('informatics');
            final isQuizStage =
                _controller.stage == OnboardingStage.diagnosticQuiz;

            return Stack(
              alignment: Alignment.topCenter,
              children: [
                Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.xl,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            if (isQuizStage)
                              IziCloseButton(
                                tooltip: 'İlk məşqdən çıx',
                                onPressed: _handleBack,
                              )
                            else
                              IziBackButton(onPressed: _handleBack),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: ChunkyProgressBar(
                                value: _controller.flowProgress,
                                color: AppColors.iziOrange,
                              ),
                            ),
                            if (isQuizStage && _controller.totalCount > 0) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                '${_controller.questionIndex + 1}/${_controller.totalCount}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color: palette.questionInk,
                                      fontWeight: FontWeight.w700,
                                      fontSize: AppFontSize.md,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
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
                            : const Duration(milliseconds: 1580),
                        reverseDuration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                        transitionBuilder: _stageTransition,
                        child: KeyedSubtree(
                          key: ValueKey<OnboardingStage>(_controller.stage),
                          child: switch (_controller.stage) {
                            OnboardingStage.chooseTrack => _TrackStep(
                                controller: _controller,
                              ),
                            OnboardingStage.chooseLevel => _LevelStep(
                                controller: _controller,
                                accent: accent,
                              ),
                            OnboardingStage.chooseDailyGoal => _DailyGoalStep(
                                controller: _controller,
                                accent: accent,
                              ),
                            OnboardingStage.diagnosticQuiz =>
                              _DiagnosticQuizStep(
                                controller: _controller,
                                accent: accent,
                              ),
                            OnboardingStage.hookResult => _HookResultStep(
                                controller: _controller,
                                accent: accent,
                                onContinue: _controller.continueFromResult,
                              ),
                            OnboardingStage.reminderPrompt => _ReminderStep(
                                controller: _controller,
                                accent: accent,
                                onChoice: _openAuthChoice,
                              ),
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                if (isQuizStage && _controller.isCurrentCorrect)
                  Positioned.fill(
                    child: AnswerStreakOverlay(
                        run: _controller.currentStreakCombo),
                  ),
                if (_controller.stage == OnboardingStage.hookResult)
                  ConfettiWidget(
                    confettiController: _confettiController,
                    blastDirectionality: BlastDirectionality.explosive,
                    numberOfParticles: 24,
                    gravity: 0.25,
                    colors: [
                      accent.primary,
                      palette.success,
                      palette.warning,
                      palette.primary,
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

Widget _stageTransition(Widget child, Animation<double> animation) {
  final stage = (child.key as ValueKey<OnboardingStage>).value;
  final question = stage == OnboardingStage.chooseTrack ||
      stage == OnboardingStage.chooseLevel ||
      stage == OnboardingStage.chooseDailyGoal;
  return AnimatedBuilder(
    animation: animation,
    child:
        question ? _QuestionClock(animation: animation, child: child) : child,
    builder: (context, content) {
      final leaving = animation.status == AnimationStatus.reverse;
      return IgnorePointer(
        ignoring: leaving,
        child: ExcludeSemantics(
          excluding: leaving,
          child: Opacity(
            opacity: question
                ? 1
                : leaving
                    ? animation.value
                    : const Interval(0, .16).transform(animation.value),
            child: content,
          ),
        ),
      );
    },
  );
}

// AnimatedSwitcher starts its initial child at 1. Give the first question
// its own entrance, then follow the switcher's clock on exit.
class _QuestionClock extends StatefulWidget {
  const _QuestionClock({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;
  @override
  State<_QuestionClock> createState() => _QuestionClockState();
}

class _QuestionClockState extends State<_QuestionClock>
    with SingleTickerProviderStateMixin {
  AnimationController? intro;
  int lastBeat = -1;
  late final Animation<double> speechClock;
  void speech() {
    final t = speechClock.value;
    if (speechClock.status != AnimationStatus.forward || t < .43 || t >= .8) {
      return;
    }
    final beat = ((t - .43) * 10).floor();
    if (beat != lastBeat) {
      lastBeat = beat;
      Sfx.iziSpeech.play();
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.animation.isCompleted) {
      intro = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 1580))
        ..forward();
    }
    speechClock = intro ?? widget.animation;
    speechClock.addListener(speech);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.animation,
        child: widget.child,
        builder: (context, child) => SpeechStep(
          animation: widget.animation.isCompleted
              ? intro ?? widget.animation
              : widget.animation,
          child: child!,
        ),
      );
  @override
  void dispose() {
    speechClock.removeListener(speech);
    intro?.dispose();
    super.dispose();
  }
}

class _TrackStep extends StatelessWidget {
  const _TrackStep({required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MascotSpeechHeader(
                  mood: MascotMood.examReady,
                  message: MediaQuery.textScalerOf(context).scale(16) > 21
                      ? 'Hədəfin nədir?'
                      : 'Nə öyrənmək istəyirsən?',
                  subtitle: 'Hazırda magistraturaya hazırlaşa bilərik.',
                ),
                const SizedBox(height: AppSpacing.xl),
                if (controller.isLoadingTracks)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (controller.tracksError != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: palette.errorTint,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      children: [
                        Text(
                          controller.tracksError!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: palette.error),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TactileButton(
                          label: 'YENİDƏN CƏHD ET',
                          fontWeight: FontWeight.w700,
                          onPressed: controller.loadTracks,
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < controller.tracks.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    AnimatedStaggerItem(
                      index: i,
                      child: _TactileSelectCard(
                        title: controller.tracks[i].name,
                        subtitle: controller.tracks[i].subtitle,
                        svgAsset: subjectSvgFor(controller.tracks[i].iconKey),
                        showIconBox: false,
                        accent: palette.accentFor(controller.tracks[i].accentKey),
                        selected: controller.selectedTrack?.id ==
                            controller.tracks[i].id,
                        onTap: () => controller.selectTrack(controller.tracks[i]),
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
        _BottomCtaBar(
          child: TactileButton(
            label: 'DAVAM ET',
            fontWeight: FontWeight.w700,
            onPressed: controller.selectedTrack != null
                ? controller.continueFromTrack
                : null,
          ),
        ),
      ],
    );
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep({
    required this.controller,
    required this.accent,
  });

  final OnboardingController controller;
  final SubjectAccent accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MascotSpeechHeader(
                  accent: accent,
                  mood: MascotMood.thinking,
                  message: 'Hazırlığın hansı mərhələsindəsən?',
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedStaggerItem(
                  index: 0,
                  child: _TactileSelectCard(
                    title: 'Təzə başlayıram',
                    subtitle: 'Mövzularla yeni tanış oluram.',
                    svgAsset: AppIconAssets.nodeBook,
                    accent: accent,
                    selected:
                        controller.selectedLevel == ExperienceLevel.beginner,
                    onTap: () =>
                        controller.selectLevel(ExperienceLevel.beginner),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedStaggerItem(
                  index: 1,
                  child: _TactileSelectCard(
                    title: 'Əsasları bilirəm',
                    subtitle:
                        'Hansı mövzuları təkrarlayacağımı bilmək istəyirəm.',
                    svgAsset: AppIconAssets.onboardingLevelChart,
                    accent: accent,
                    selected: controller.selectedLevel ==
                        ExperienceLevel.intermediate,
                    onTap: () =>
                        controller.selectLevel(ExperienceLevel.intermediate),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedStaggerItem(
                  index: 2,
                  child: _TactileSelectCard(
                    title: 'Sürətli təkrar edirəm',
                    subtitle: 'Daha çox sual işləmək istəyirəm.',
                    svgAsset: AppIconAssets.streakFlame,
                    showIconBox: false,
                    accent: accent,
                    selected:
                        controller.selectedLevel == ExperienceLevel.advanced,
                    onTap: () =>
                        controller.selectLevel(ExperienceLevel.advanced),
                  ),
                ),
              ],
            ),
          ),
        ),
        _BottomCtaBar(
          child: TactileButton(
            label: 'DAVAM ET',
            fontWeight: FontWeight.w700,
            backgroundColor: accent.primary,
            shadowColor: accent.shadow,
            onPressed: controller.selectedLevel != null
                ? controller.continueFromLevel
                : null,
          ),
        ),
      ],
    );
  }
}

class _DailyGoalStep extends StatelessWidget {
  const _DailyGoalStep({
    required this.controller,
    required this.accent,
  });

  final OnboardingController controller;
  final SubjectAccent accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MascotSpeechHeader(
                  accent: accent,
                  mood: MascotMood.focus,
                  message: 'Gündə neçə sual sənə uyğundur?',
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedStaggerItem(
                  index: 0,
                  child: _TactileSelectCard(
                    title: 'Rahat',
                    subtitle: 'Gündə 10 sual',
                    badgeLabel:
                        controller.suggestedDailyGoal == 10 ? 'TÖVSİYƏ' : null,
                    svgAsset: AppIconAssets.onboardingGoalSun,
                    accent: accent,
                    selected: controller.selectedDailyGoal == 10,
                    onTap: () => controller.selectDailyGoal(10),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedStaggerItem(
                  index: 1,
                  child: _TactileSelectCard(
                    title: 'Müntəzəm',
                    subtitle: 'Gündə 20 sual',
                    badgeLabel:
                        controller.suggestedDailyGoal == 20 ? 'TÖVSİYƏ' : null,
                    svgAsset: AppIconAssets.streakFlame,
                    showIconBox: false,
                    accent: accent,
                    selected: controller.selectedDailyGoal == 20,
                    onTap: () => controller.selectDailyGoal(20),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedStaggerItem(
                  index: 2,
                  child: _TactileSelectCard(
                    title: 'İntensiv',
                    subtitle: 'Gündə 30 sual',
                    badgeLabel:
                        controller.suggestedDailyGoal == 30 ? 'TÖVSİYƏ' : null,
                    svgAsset: AppIconAssets.navLeaderboardActive,
                    showIconBox: false,
                    accent: accent,
                    selected: controller.selectedDailyGoal == 30,
                    onTap: () => controller.selectDailyGoal(30),
                  ),
                ),
              ],
            ),
          ),
        ),
        _BottomCtaBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (controller.diagnosticError != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: context.palette.errorTint,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    controller.diagnosticError!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.palette.error),
                  ),
                ),
              ],
              TactileButton(
                label: controller.isLoadingDiagnostic
                    ? 'YÜKLƏNİR...'
                    : 'İLK ${controller.selectedTrack?.diagnosticQuestionCount ?? 3} SUALA BAŞLA',
                fontWeight: FontWeight.w700,
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                onPressed: controller.isLoadingDiagnostic
                    ? null
                    : controller.startDiagnostic,
              ),
              if (controller.diagnosticError != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: TextButton(
                    onPressed: controller.skipDiagnostic,
                    child: const Text(
                      'Diaqnostikasız davam et',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagnosticHint extends StatefulWidget {
  const _DiagnosticHint({required this.accent, required this.message});

  final SubjectAccent accent;
  final String message;

  @override
  State<_DiagnosticHint> createState() => _DiagnosticHintState();
}

class _DiagnosticHintState extends State<_DiagnosticHint> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuestionHintButton(
          label: _open ? 'İpucunu gizlət' : 'İzidən ipucu',
          onPressed: () {
            setState(() => _open = !_open);
            if (_open) {
              AppHaptics.light();
              Sfx.quizHint.play();
            }
          },
        ),
        if (_open)
          MascotSpeechHeader(
            accent: widget.accent,
            message: widget.message,
            mood: MascotMood.hint,
          ),
      ],
    );
  }
}

class _DiagnosticQuizStep extends StatelessWidget {
  const _DiagnosticQuizStep({
    required this.controller,
    required this.accent,
  });

  final OnboardingController controller;
  final SubjectAccent accent;

  OptionCardState _stateFor(Question question, String optionId) {
    final selected = controller.selectedOptionId;
    if (!controller.isChecked) {
      return selected == optionId
          ? OptionCardState.selected
          : OptionCardState.idle;
    }
    if (optionId == question.correctOptionId) return OptionCardState.correct;
    if (optionId == selected) return OptionCardState.incorrect;
    return OptionCardState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final question = controller.currentQuestion;
    if (question == null) return const SizedBox.shrink();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : questionSlideTransitionDuration;

    final actionButton = controller.isChecked
        ? TactileButton(
            label: controller.isLastQuestion ? 'NƏTİCƏMƏ BAX' : 'NÖVBƏTİ',
            variant: controller.isCurrentCorrect
                ? TactileButtonVariant.success
                : TactileButtonVariant.error,
            fontSize: FeedbackBannerSheet.buttonFontSize,
            fontWeight: FeedbackBannerSheet.buttonFontWeight,
            letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
            onPressed: controller.nextFromQuestion,
          )
        : controller.isCheckingDiagnostic
            ? TactileButton(
                label: 'YOXLANILIR...',
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                fontSize: FeedbackBannerSheet.buttonFontSize,
                fontWeight: FeedbackBannerSheet.buttonFontWeight,
                letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                onPressed: null,
              )
            : controller.diagnosticError != null && !question.hasImmediateAnswer
                ? TactileButton(
                    label: 'YENİDƏN CƏHD ET',
                    backgroundColor: accent.primary,
                    shadowColor: accent.shadow,
                    fontSize: FeedbackBannerSheet.buttonFontSize,
                    fontWeight: FeedbackBannerSheet.buttonFontWeight,
                    letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                    onPressed: controller.retryFinishRemoteDiagnostic,
                  )
                : TactileButton(
                    label: controller.isLastQuestion &&
                            !question.hasImmediateAnswer
                        ? 'NƏTİCƏMƏ BAX'
                        : 'NÖVBƏTİ',
                    backgroundColor: accent.primary,
                    shadowColor: accent.shadow,
                    fontSize: FeedbackBannerSheet.buttonFontSize,
                    fontWeight: FeedbackBannerSheet.buttonFontWeight,
                    letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                    onPressed: controller.selectedOptionId != null
                        ? controller.checkAnswer
                        : null,
                  );

    return QuizDockLayout(
      isChecked: controller.isChecked,
      actionButton: actionButton,
      body: AnimatedSwitcher(
        duration: duration == Duration.zero
            ? Duration.zero
            : questionSlideTransitionDuration,
        transitionBuilder: questionSlideTransition,
        layoutBuilder: (current, previous) => ClipRect(
            child: Stack(
          fit: StackFit.expand,
          children: [
            for (final old in previous) IgnorePointer(child: old),
            if (current != null) current,
          ],
        )),
        child: SingleChildScrollView(
          key: ValueKey<String>(question.id),
          primary: false,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (controller.currentStreakCombo >= 2) ...[
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.6, end: 1.0),
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.warningTint,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: palette.warning.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppSvgIcon(
                          AppIconAssets.streakFlame,
                          key: ValueKey(controller.currentStreakCombo),
                          size: 21,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${controller.currentStreakCombo} ardıcıl!',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: palette.brightness == Brightness.dark
                                        ? palette.warning
                                        : const Color(0xFF9C4900),
                                    fontSize: AppFontSize.xs,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              QuestionHeader(topic: 'İlkin yoxlama', prompt: question.prompt),
              if (question.imageUrl != null &&
                  question.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Image.network(
                    question.imageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ],
              if (!controller.isChecked && question.hint != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _DiagnosticHint(accent: accent, message: question.hint!),
                const SizedBox(height: AppSpacing.sm),
              ] else
                const SizedBox(height: AppSpacing.lg),
              if (controller.diagnosticError != null &&
                  !question.hasImmediateAnswer) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.errorTint,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    controller.diagnosticError!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.error),
                  ),
                ),
              ],
              for (var i = 0; i < question.options.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
                TactileOptionCard(
                  labelId: question.options[i].id,
                  text: question.options[i].text,
                  accentColor: AppColors.iziOrange,
                  selected:
                      controller.selectedOptionId == question.options[i].id,
                  state: _stateFor(question, question.options[i].id),
                  onTap: controller.isChecked
                      ? null
                      : () => controller.selectOption(question.options[i].id),
                ),
              ],
            ],
          ),
        ),
      ),
      feedback: controller.isChecked
          ? FeedbackBannerSheet(
              key: const ValueKey('onboarding_feedback'),
              isCorrect: controller.isCurrentCorrect,
              correctOptionId: question.correctOptionId,
              explanation: question.explanation,
              isLastQuestion: controller.isLastQuestion,
              isSubmitting: false,
              hideButton: true,
              continueLabel:
                  controller.isLastQuestion ? 'NƏTİCƏMƏ BAX' : 'NÖVBƏTİ',
              onShare: () => shareQuestion(
                context,
                question,
                quizTitle: 'İlkin yoxlama',
              ),
              onReport: () => showQuestionReportSheet(
                context,
                quizId: 'onboarding_diagnostic',
                question: question,
                quizTitle: 'İlkin yoxlama',
              ),
              onContinue: controller.nextFromQuestion,
            )
          : null,
    );
  }
}

class _HookResultStep extends StatefulWidget {
  const _HookResultStep({
    required this.controller,
    required this.accent,
    required this.onContinue,
  });

  final OnboardingController controller;
  final SubjectAccent accent;
  final VoidCallback onContinue;

  @override
  State<_HookResultStep> createState() => _HookResultStepState();
}

class _HookResultStepState extends State<_HookResultStep> {
  late Future<int> _xpFuture;
  bool _reviewExpanded = false;

  OnboardingController get controller => widget.controller;
  SubjectAccent get accent => widget.accent;
  VoidCallback get onContinue => widget.onContinue;

  @override
  void initState() {
    super.initState();
    _xpFuture = Future.value(controller.earnedXp);
  }

  @override
  void didUpdateWidget(_HookResultStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller.earnedXp != controller.earnedXp) {
      _xpFuture = Future.value(controller.earnedXp);
    }
  }

  int get _missed => controller.totalCount - controller.correctCount;

  String get _headline =>
      _missed == 0 ? 'Hamısını düz tapdın!' : 'İlk məşqi bitirdin!';

  String get _message => _missed == 0
      ? 'İndi bir mövzu seçib daha çox sual həll edə bilərsən.'
      : 'Gəl, $_missed sualın həllinə bir də baxaq.';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context).textTheme;
    final track = controller.selectedTrack;
    final answers = controller.answers;
    final ink = accent.inkFor(palette.brightness);
    final reduced = MediaQuery.disableAnimationsOf(context);

    if (answers.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MascotSpeechHeader(
                  mood: MascotMood.discovery,
                  message: 'Bu istiqamət üçün hələ sual yoxdur.',
                  subtitle: 'Başqa istiqamət seçə bilərsən.'),
              const SizedBox(height: AppSpacing.xl),
              TactileButton(
                  label: 'İstiqaməti dəyiş',
                  fontSize: FeedbackBannerSheet.buttonFontSize,
                  fontWeight: FeedbackBannerSheet.buttonFontWeight,
                  letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                  onPressed: controller.returnToTracks),
            ],
          ),
        ),
      );
    }

    final summaryContent = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarRatingRow(
            earned: controller.earnedStars,
            size: 30,
            spacing: 10,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _headline,
            textAlign: TextAlign.center,
            style: theme.headlineMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _message,
            textAlign: TextAlign.center,
            style: theme.bodyMedium?.copyWith(color: palette.muted),
          ),
          if (track != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: palette.border,
                  width: 1.5,
                ),
              ),
              child: Text(
                '${track.name} • ${controller.correctCount}/${controller.totalCount} düzgün cavab',
                textAlign: TextAlign.center,
                style: theme.bodyMedium?.copyWith(
                  color: palette.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: AppFontSize.sm,
                ),
              ),
            ),
          ],
          if (_missed > 0) ...[
            const SizedBox(height: AppSpacing.xl),
            Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: palette.border,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.border,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(
                      AppRadius.lg,
                    ),
                    onTap: () {
                      AppHaptics.light();
                      setState(() => _reviewExpanded = !_reviewExpanded);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md + 2,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: palette.errorTint,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: palette.error,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'İzi ilə təkrar',
                              style: theme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.errorTint,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              '$_missed səhv',
                              style: theme.labelLarge?.copyWith(
                                color: palette.error,
                                fontSize: AppFontSize.xs,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          AnimatedRotation(
                            turns: _reviewExpanded ? 0.5 : 0,
                            duration: reduced
                                ? Duration.zero
                                : const Duration(
                                    milliseconds: 220,
                                  ),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: _reviewExpanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              0,
                              AppSpacing.md,
                              AppSpacing.md,
                            ),
                            child: Column(
                              children: [
                                for (final (index, answer) in answers.indexed)
                                  if (!answer.isCorrect)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.sm,
                                      ),
                                      child: ReviewQuestionCard(
                                        number: index + 1,
                                        answered: answer,
                                        accent: accent,
                                      ),
                                    ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    final subject = Subject(
      id: track?.id ?? 'track_mag',
      code: track?.code ?? 'MAGISTRATURA',
      name: track?.name ?? 'İlkin yoxlama',
      description: track?.subtitle ?? '',
      accentKey: track?.accentKey ?? 'general',
      iconKey: track?.iconKey ?? 'graduation',
      ordinal: track?.ordinal ?? 1,
      topicCount: 0,
    );
    final result = QuizAttemptResult(
      quizId: 'onboarding_diagnostic',
      topicId: 'onboarding',
      subjectId: subject.id,
      quizTitle: 'İlkin yoxlama',
      answers: answers,
      elapsed: controller.diagnosticElapsed,
    );

    return ResultReveal(
      result: result,
      subject: subject,
      xp: _xpFuture,
      gain: null,
      safeTop: false,
      summaryContent: summaryContent,
      summaryActionLabel: 'DAVAM ET',
      summaryActionColor: accent.primary,
      summaryActionShadow: accent.shadow,
      onSummaryAction: onContinue,
    );
  }
}

class _ReminderStep extends StatelessWidget {
  const _ReminderStep({
    required this.controller,
    required this.accent,
    required this.onChoice,
  });

  final OnboardingController controller;
  final SubjectAccent accent;
  final ValueChanged<bool> onChoice;

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showIziTimePicker(
      context,
      initialTime: TimeOfDay(
        hour: controller.reminderHour,
        minute: controller.reminderMinute,
      ),
      accent: accent,
    );
    if (picked != null) {
      controller.setReminderTime(picked.hour, picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEvening = controller.reminderHour >= 17;
    final timeLabel = controller.reminderTimeLabel;
    return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              Text(
                  isEvening
                      ? 'Axşam məşqini xatırladım?'
                      : 'Gündəlik məşqi xatırladım?',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700, color: context.palette.ink)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                  'Hər gün bildiriş ala bilərsən. Sənə uyğun saatı seç.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: context.palette.muted)),
              const SizedBox(height: AppSpacing.md),
              EveningReminderArt(timeLabel: timeLabel),
              const SizedBox(height: AppSpacing.md),
              IziReminderTimeChip(
                timeLabel: timeLabel,
                accent: accent,
                onTap: () => _pickTime(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              TactileButton(
                label: 'BƏLİ, İSTƏYİRƏM',
                fontWeight: FontWeight.w700,
                icon: PhosphorIconsFill.checkCircle,
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                onPressed: () => onChoice(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              TactileButton(
                label: 'İNDİ YOX',
                fontWeight: FontWeight.w700,
                variant: TactileButtonVariant.ghost,
                onPressed: () => onChoice(false),
              ),
            ],
          ),
        ));
  }
}

class _BottomCtaBar extends StatelessWidget {
  const _BottomCtaBar({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: palette.canvas,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: child,
      ),
    );
  }
}

class _TactileSelectCard extends StatefulWidget {
  const _TactileSelectCard({
    required this.title,
    required this.subtitle,
    required this.svgAsset,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.showIconBox = true,
    this.badgeLabel,
  });

  final String title;
  final String subtitle;
  final String svgAsset;
  final SubjectAccent accent;
  final bool selected;
  final VoidCallback onTap;
  final bool showIconBox;
  final String? badgeLabel;

  @override
  State<_TactileSelectCard> createState() => _TactileSelectCardState();
}

class _TactileSelectCardState extends State<_TactileSelectCard> {
  static const double _lip = 3;
  late final TactilePressController _press;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    if (mounted) {
      setState(() => _pressed = next);
    } else {
      _pressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topOffset = _pressed ? _lip : 0.0;
    final bottomLip = _pressed ? 0.0 : _lip;
    final reduce = MediaQuery.disableAnimationsOf(context);

    return TactilePressListener(
      controller: _press,
      enabled: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapCancel: _press.cancel,
        onTap: () {
          Sfx.uiOptionSelect.play();
          AppHaptics.select();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: TactilePressController.animationDuration(
            pressed: _pressed,
            reduceMotion: reduce,
          ),
        margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: widget.selected
              ? widget.accent.tint(palette.brightness)
              : palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color:
                widget.selected ? widget.accent.primary : palette.borderStrong,
            width: 2,
          ),
          boxShadow: bottomLip > 0
              ? [
                  BoxShadow(
                    color: widget.selected
                        ? widget.accent.primary
                        : palette.borderStrong,
                    offset: Offset(0, bottomLip),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            if (widget.showIconBox)
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.accent.primary,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: [
                    BoxShadow(
                      color: widget.accent.shadow,
                      offset: const Offset(0, 3),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: AppSvgIcon(widget.svgAsset, size: 24),
              )
            else
              SizedBox(
                width: 46,
                height: 46,
                child: Center(
                  child: AppSvgIcon(widget.svgAsset, size: 44),
                ),
              ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(widget.title,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (widget.badgeLabel != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: widget.accent.primary,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            widget.badgeLabel!,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color:
                                      AppColors.onAccent(widget.accent.primary),
                                  fontSize: AppFontSize.xs,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            if (widget.selected) ...[
              const SizedBox(width: AppSpacing.sm),
              const AppSvgIcon(AppIconAssets.statusCorrect, size: 24),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
