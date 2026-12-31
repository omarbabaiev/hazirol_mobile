import 'package:hazirol_mobile/features/rewards/demo/highlights.dart';
import 'package:hazirol_mobile/features/rewards/demo/highlight_player.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/quiz/quiz_review_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:hazirol_mobile/features/quiz/widgets/quiz_motion.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({
    super.key,
    required this.result,
    this.reachedGoal = false,
    this.improvedStars = false,
    this.correctedCount = 0,
    this.firstTest = false,
    this.previousBest,
    this.xpGain,
    this.previousMistakeCount = 0,
    required this.subject,
  });

  final QuizAttemptResult result;
  final bool reachedGoal;
  final bool improvedStars;
  final int correctedCount;
  final int previousMistakeCount;
  final int? previousBest;
  final Future<int>? xpGain;
  final bool firstTest;
  final Subject subject;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    if (widget.result.earnedStars > 0) AppHaptics.reward();
    Sfx.results(context, widget.result.earnedStars,
        perfect: widget.result.scorePercent == 100, goal: widget.reachedGoal);
    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 1400),
    );
  }

  bool _played = false;
  bool _introDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _introDone = true;
      _confettiController.stop(clearAllParticles: true);
    } else if (!_played &&
        widget.result.scorePercent >= 60 &&
        widget.result.scorePercent < 100) {
      _played = true;
      _confettiController.play();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _finishIntro() {
    if (!_introDone) setState(() => _introDone = true);
  }

  Widget _reveal(Widget child) => ColoredBox(
        color: context.palette.canvas,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOut,
          child: child,
        ),
      );

  String _headlineForStars(int stars) {
    return switch (stars) {
      3 => 'Əla nəticə!',
      2 => 'Yaxşı irəliləyirsən!',
      1 => 'Yaxşı başlanğıc!',
      _ => 'Məşqi tamamladın!',
    };
  }

  String _formatDuration(Duration duration) {
    final seconds = duration.inSeconds;
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    if (mins == 0) return '$secs san';
    return '$mins dəq $secs san';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final result = widget.result;
    final perfect = result.scorePercent == 100 &&
        result.totalCount > 0 &&
        result.correctCount == result.totalCount;
    if (perfect && !_introDone) {
      return _reveal(Scaffold(
        key: const ValueKey('perfect-intro'),
        body: QuizFinishIntro(
          onFinish: _finishIntro,
          serverGraded:
              result.serverScorePercent != null || result.attemptId != null,
        ),
      ));
    }
    final run = result.longestCorrectRun;
    // Surface a single achievement, even if the attempt qualifies for several.
    final award = switch (run) {
      _ when widget.reachedGoal => (
          RewardMotion.goal,
          'Gündəlik hədəfə çatdın!'
        ),
      _ when widget.correctedCount > 0 => (
          RewardMotion.mistakeFixed,
          '${widget.correctedCount} səhvini düzəltdin!',
        ),
      >= 10 => (RewardMotion.comboTen, 'Ardıcıl $run düzgün cavab!'),
      >= 5 => (RewardMotion.comboFive, 'Ardıcıl $run düzgün cavab!'),
      _ when perfect => (RewardMotion.medal, 'Qüsursuz nəticə!'),
      _ => null,
    };
    final missed = result.wrongCount + result.blankCount;
    final best = widget.previousBest;
    final highlights = [
      if (widget.firstTest && result.totalCount > 0)
        const HighlightItem(Highlight.first, sample: false),
      if (best != null && result.scorePercent > best)
        HighlightItem(Highlight.record,
            from: best, to: result.scorePercent, sample: false),
      if (widget.correctedCount > 0 &&
          widget.correctedCount == widget.previousMistakeCount &&
          missed == 0)
        const HighlightItem(Highlight.corrected, sample: false),
      if (perfect) const HighlightItem(Highlight.jump, sample: false),
    ];

    final screen = Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          if (perfect)
            const Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                    opacity: .55,
                    child: RewardAnimation(RewardMotion.celebration)),
              ),
            ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xxl,
                AppSpacing.xl,
                AppSpacing.xxxl,
              ),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  HazirolMascot(
                    size: 118,
                    mood: perfect
                        ? MascotMood.perfectQuiz
                        : widget.improvedStars
                            ? MascotMood.personalBest
                            : result.earnedStars > 0
                                ? MascotMood.clapping
                                : MascotMood.explaining,
                    accent: accent,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (award != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RewardAnimation(award.$1, size: 54),
                        Flexible(
                            child: Text(
                          award.$2,
                          style: Theme.of(context).textTheme.titleMedium,
                        )),
                      ],
                    ),
                  StarRatingRow(
                    earned: result.earnedStars,
                    size: 36,
                    spacing: 10,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _headlineForStars(result.earnedStars),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    missed == 0
                        ? 'Bütün cavabların doğrudur. Növbəti mövzunu seçə bilərsən.'
                        : 'Gəl, $missed sualın həllinə bir də baxaq.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                      horizontal: AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${result.scorePercent}%',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontSize: 44,
                                color: accent.primary,
                              ),
                        ),
                        if (widget.xpGain != null)
                          FutureBuilder<int>(
                              future: widget.xpGain,
                              builder: (_, snapshot) {
                                final gain = snapshot.data ?? 0;
                                if (gain <= 0) return const SizedBox.shrink();
                                return TweenAnimationBuilder<double>(
                                    duration:
                                        MediaQuery.disableAnimationsOf(context)
                                            ? Duration.zero
                                            : const Duration(milliseconds: 960),
                                    tween: Tween(begin: 0, end: 1),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, t, __) => Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Transform.translate(
                                                  offset: Offset(-26 * (1 - t),
                                                      20 * (1 - t)),
                                                  child: const RewardAnimation(
                                                      RewardMotion.xp,
                                                      size: 46)),
                                              Text('+${(gain * t).round()} XP',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                          color: accent.primary,
                                                          fontWeight:
                                                              FontWeight.w900)),
                                            ]));
                              }),
                        if (widget.improvedStars)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const RewardAnimation(RewardMotion.level,
                                  size: 42),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  'Ulduz sayını artırdın!',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.subject.name} • ${result.quizTitle}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: palette.muted),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: _StatBox(
                                label: 'Düzgün',
                                index: 0,
                                value: result.correctCount,
                                color: palette.success,
                                tint: palette.successTint,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _StatBox(
                                label: 'Səhv',
                                index: 1,
                                value: result.wrongCount,
                                color: palette.error,
                                tint: palette.errorTint,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _StatBox(
                                label: 'Vaxt',
                                index: 2,
                                value: result.elapsed.inSeconds,
                                format: (n) =>
                                    _formatDuration(Duration(seconds: n)),
                                color: accent.primary,
                                tint: accent.tint(palette.brightness),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  AchievementButton(highlights),
                  const SizedBox(height: AppSpacing.xxl),
                  FinishButton(
                    active: perfect,
                    child: TactileButton(
                      label: result.wrongCount == 0
                          ? 'İzahlara bax'
                          : 'İzi ilə təkrar',
                      icon: PhosphorIconsDuotone.fileText,
                      backgroundColor: accent.primary,
                      shadowColor: accent.shadow,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => QuizReviewScreen(
                              result: result,
                              subject: widget.subject,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TactileButton(
                    label: 'Yenidən işlə',
                    icon: PhosphorIconsBold.arrowsClockwise,
                    variant: TactileButtonVariant.neutral,
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => QuizScreen(
                            quizId: result.quizId,
                            topicId: result.topicId,
                            subject: widget.subject,
                            quizTitle: result.quizTitle,
                            previousMistakes: result.mistakeIds,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TactileButton(
                    label: 'Mövzulara qayıt',
                    variant: TactileButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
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
      ),
    );
    return perfect && !MediaQuery.disableAnimationsOf(context)
        ? _reveal(screen)
        : screen;
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.index,
    this.format,
    required this.color,
    required this.tint,
  });

  final String label;
  final int value;
  final int index;
  final String Function(int)? format;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    String display(int n) => format?.call(n) ?? n.toString();
    return Semantics(
      label: '$label, ${display(value)}',
      excludeSemantics: true,
      child: StatReveal(
        index: index,
        color: color,
        builder: (progress) => Container(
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  display((value * progress).round()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
