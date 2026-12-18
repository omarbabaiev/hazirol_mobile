import 'package:hazirol_mobile/core/sounds.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/subject_visuals.dart';
import 'package:hazirol_mobile/core/design_system/widgets/animated_stagger_item.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/question_slide_transition.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_option_card.dart';
import 'package:hazirol_mobile/features/quiz/widgets/review_question_card.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/auth/auth_choice_screen.dart';
import 'package:hazirol_mobile/features/onboarding/onboarding_controller.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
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

  void _handleStageTransition() {
    if (_controller.stage != _lastStage) {
      final prev = _lastStage;
      _lastStage = _controller.stage;
      if (_lastStage == OnboardingStage.hookResult) {
        if (prev == OnboardingStage.diagnosticQuiz &&
            _controller.totalCount > 0) {
          AppHaptics.reward();
          Sfx.results(context, _controller.earnedStars,
              perfect: _controller.correctCount == _controller.totalCount,
              xp: true);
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
    if ((_controller.stage == OnboardingStage.diagnosticQuiz ||
            _controller.stage == OnboardingStage.hookResult) &&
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

  void _openAuthChoice(bool enableReminders) {
    _controller.setReminders(enableReminders);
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
                            IconButton(
                              tooltip: isQuizStage ? 'İlk məşqdən çıx' : 'Geri',
                              onPressed: _handleBack,
                              icon: PhosphorIcon(
                                isQuizStage
                                    ? PhosphorIconsBold.x
                                    : PhosphorIconsBold.caretLeft,
                                color: palette.ink,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: ChunkyProgressBar(
                                value: _controller.flowProgress,
                                color: AppColors.iziOrange,
                              ),
                            ),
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
                                accent: accent,
                                onChoice: _openAuthChoice,
                              ),
                          },
                        ),
                      ),
                    ),
                  ],
                ),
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
                const MascotSpeechHeader(
                  mood: MascotMood.examReady,
                  message: 'Nə öyrənmək istəyirsən?',
                  subtitle: 'Hazırda magistraturaya hazırlaşa bilərik.',
                ),
                const SizedBox(height: AppSpacing.xl),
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
                for (final item in const [
                  ('Sürücülük vəsiqəsi', PhosphorIconsDuotone.car),
                  ('Dövlət qulluğu', PhosphorIconsDuotone.bank),
                  ('Şahmat', PhosphorIconsDuotone.crown),
                ]) ...[
                  const SizedBox(height: AppSpacing.md),
                  AnimatedStaggerItem(
                      index: 1,
                      child: Semantics(
                        enabled: false,
                        button: true,
                        container: true,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border:
                                  Border.all(color: palette.border, width: 2)),
                          child: Row(children: [
                            PhosphorIcon(item.$2,
                                size: 40, color: palette.muted),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(item.$1,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(color: palette.muted)),
                                  Text('Tezliklə',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: palette.muted)),
                                ])),
                            const AppSvgIcon(AppIconAssets.nodeLock, size: 22),
                          ]),
                        ),
                      )),
                ],
              ],
            ),
          ),
        ),
        _BottomCtaBar(
          child: TactileButton(
            label: 'DAVAM ET',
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
    final trackName = controller.selectedTrack?.name ?? '';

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
                  subtitle:
                      '$trackName üçün gündəlik sual sayı təklif edəcəyəm.',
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
                  subtitle:
                      'Bu, gündəlik məşq hədəfindir. İndi üç sualla başlayırıq.',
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
          child: TactileButton(
            label: 'İLK 3 SUALA BAŞLA',
            backgroundColor: accent.primary,
            shadowColor: accent.shadow,
            onPressed: controller.startDiagnostic,
          ),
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

    return Column(
      children: [
        Expanded(
          child: AnimatedSwitcher(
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
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        constraints: const BoxConstraints(minHeight: 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.questionBackground,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Align(
                          widthFactor: 1,
                          child: Text(
                            'Yoxlama sualı ${controller.questionIndex + 1}/${controller.totalCount}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: palette.questionInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                          ),
                        ),
                      ),
                      if (controller.currentStreakCombo >= 2)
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
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: palette.warning.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                RewardAnimation(
                                  RewardMotion.flame,
                                  key: ValueKey(controller.currentStreakCombo),
                                  size: 21,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${controller.currentStreakCombo} ardıcıl!',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: palette.warning,
                                        fontSize: 12,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(question.prompt,
                              style: Theme.of(context).textTheme.titleLarge),
                          if (question.hint != null)
                            ExpansionTile(
                              key: ValueKey(controller.isChecked),
                              enabled: !controller.isChecked,
                              tilePadding: EdgeInsets.zero,
                              shape: const Border(),
                              onExpansionChanged: (open) {
                                if (open) {
                                  AppHaptics.light();
                                  Sfx.quizHint.play();
                                }
                              },
                              title: const Text('İzidən ipucu'),
                              children: [
                                MascotSpeechHeader(
                                  accent: accent,
                                  message: question.hint!,
                                  mood: MascotMood.hint,
                                ),
                              ],
                            ),
                        ]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < question.options.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
                    TactileOptionCard(
                      labelId: question.options[i].id,
                      text: question.options[i].text,
                      accentColor: AppColors.iziOrange,
                      state: _stateFor(question, question.options[i].id),
                      onTap: controller.isChecked
                          ? null
                          : () =>
                              controller.selectOption(question.options[i].id),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.bottomCenter,
            children: [
              for (final old in previous) IgnorePointer(child: old),
              if (current != null) current,
            ],
          ),
          child: controller.isChecked
              ? FeedbackBannerSheet(
                  key: const ValueKey('onboarding_feedback'),
                  isCorrect: controller.isCurrentCorrect,
                  correctOptionId: question.correctOptionId,
                  explanation: question.explanation,
                  isLastQuestion: controller.isLastQuestion,
                  isSubmitting: false,
                  continueLabel: controller.isLastQuestion
                      ? 'Nəticəmə bax'
                      : 'Növbəti sual',
                  onContinue: controller.nextFromQuestion,
                )
              : _BottomCtaBar(
                  key: const ValueKey('onboarding_check'),
                  child: TactileButton(
                    label: 'Yoxla',
                    backgroundColor: accent.primary,
                    shadowColor: accent.shadow,
                    onPressed: controller.selectedOptionId != null
                        ? controller.checkAnswer
                        : null,
                  ),
                ),
        ),
      ],
    );
  }
}

class _HookResultStep extends StatelessWidget {
  const _HookResultStep({
    required this.controller,
    required this.accent,
    required this.onContinue,
  });

  final OnboardingController controller;
  final SubjectAccent accent;
  final VoidCallback onContinue;

  int get _missed => controller.totalCount - controller.correctCount;

  String get _headline =>
      _missed == 0 ? 'Hamısını düz tapdın!' : 'İlk məşqi bitirdin!';

  String get _message => _missed == 0
      ? 'İndi bir mövzu seçib daha çox sual həll edə bilərsən.'
      : 'Gəl, $_missed sualın həllinə bir də baxaq.';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final track = controller.selectedTrack;
    final answers = controller.answers;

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
                  onPressed: controller.returnToTracks),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: Column(
          children: [
            HazirolMascot(
              size: 100,
              mood: _missed == 0 ? MascotMood.highFive : MascotMood.review,
              accent: accent,
            ),
            const SizedBox(height: AppSpacing.sm),
            StarRatingRow(
              earned: controller.earnedStars,
              size: 32,
              spacing: 10,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _headline,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: palette.border, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ResultPillBox(
                      label: 'Nəticə',
                      value: '${controller.scorePercent}%',
                      color: accent.primary,
                      tint: accent.tint(palette.brightness),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: controller.earnedXp),
                      duration: const Duration(milliseconds: 600),
                      builder: (context, xp, _) => _ResultPillBox(
                        showXp: true,
                        label: 'Qazanılan',
                        value: '+$xp XP',
                        color: palette.warning,
                        tint: palette.warningTint,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _ResultPillBox(
                      label: 'Gündəlik hədəf',
                      value: '${controller.selectedDailyGoal}/gün',
                      color: palette.success,
                      tint: palette.successTint,
                    ),
                  ),
                ],
              ),
            ),
            if (_missed > 0)
              ExpansionTile(
                title: const Text('İzi ilə təkrar'),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                children: [
                  for (final (index, answer) in answers.indexed)
                    if (!answer.isCorrect)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ReviewQuestionCard(
                            number: index + 1,
                            answered: answer,
                            accent: accent),
                      ),
                ],
              ),
            if (track != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                '${track.name} • ${controller.correctCount}/${controller.totalCount} düzgün cavab',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            TactileButton(
              label: 'DAVAM ET',
              backgroundColor: accent.primary,
              shadowColor: accent.shadow,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderStep extends StatelessWidget {
  const _ReminderStep({
    required this.accent,
    required this.onChoice,
  });

  final SubjectAccent accent;
  final ValueChanged<bool> onChoice;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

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
              MascotSpeechHeader(
                accent: accent,
                mood: MascotMood.goodNight,
                message: 'Axşam məşqini xatırladım?',
                subtitle:
                    'Hələlik yalnız seçimini saxlayırıq. Bildiriş göndərilmir.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              AnimatedStaggerItem(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: palette.borderStrong, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: palette.border,
                        offset: const Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: palette.warningTint,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const RewardAnimation(RewardMotion.repair),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hazır Ol • Nümunə',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: accent.primary,
                                    fontSize: 12,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Bir az vaxtın var? Gəl, bir sualdan başlayaq.',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              TactileButton(
                label: 'BƏLİ, İSTƏYİRƏM',
                icon: PhosphorIconsFill.checkCircle,
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                onPressed: () => onChoice(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              TactileButton(
                label: 'İNDİ YOX',
                variant: TactileButtonVariant.ghost,
                onPressed: () => onChoice(false),
              ),
            ],
          ),
        ));
  }
}

class _ResultPillBox extends StatelessWidget {
  const _ResultPillBox({
    this.showXp = false,
    required this.label,
    required this.value,
    required this.color,
    required this.tint,
  });

  final bool showXp;
  final String label;
  final String value;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          if (showXp) const RewardAnimation(RewardMotion.xp, size: 32),
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _BottomCtaBar extends StatelessWidget {
  const _BottomCtaBar({
    super.key,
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
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topOffset = _pressed ? _lip : 0.0;
    final bottomLip = _pressed ? 0.0 : _lip;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        Sfx.uiOptionSelect.play();
        AppHaptics.select();
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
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
                                  color: Colors.white,
                                  fontSize: 10,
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
    );
  }
}
