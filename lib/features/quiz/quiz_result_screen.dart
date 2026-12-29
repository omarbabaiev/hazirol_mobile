import 'package:hazirol_mobile/features/quiz/widgets/izi_reaction.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/features/quiz/widgets/topic_results.dart';
import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/features/shop/diamond_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/diamond_count.dart';
import 'package:hazirol_mobile/features/achievements/medals.dart';
import 'package:hazirol_mobile/features/achievements/widgets/medal_art.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/streak_chest.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_badge_art.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_detail_sheet.dart';
import 'package:hazirol_mobile/features/energy/energy_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_review_screen.dart';
import 'package:hazirol_mobile/features/quiz/quiz_screen.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({
    super.key,
    required this.result,
    this.topic,
    this.finishedSubject = false,
    this.practice = false,
    this.isSpacedReview = false,
    this.reachedGoal = false,
    this.improvedStars = false,
    this.correctedCount = 0,
    this.firstTest = false,
    this.weeklyRecord,
    this.previousBest,
    this.xpGain,
    this.xpMultiplier = 1,
    this.previousMistakeCount = 0,
    this.unlockedAchievements = const [],
    this.newMedals = const [],
    required this.subject,
  });

  final Topic? topic;
  final bool finishedSubject, practice;
  final bool isSpacedReview;
  final QuizAttemptResult result;
  final bool reachedGoal;
  final bool improvedStars;
  final int correctedCount;
  final int previousMistakeCount;
  final HighlightItem? weeklyRecord;
  final int? previousBest;
  final Future<int>? xpGain;
  final int xpMultiplier;
  final bool firstTest;
  final List<UnlockedAchievement> unlockedAchievements;
  final List<Medal> newMedals;
  final Subject subject;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    if (!widget.practice) {
      if (widget.result.earnedStars > 0 ||
          widget.unlockedAchievements.isNotEmpty) {
        AppHaptics.reward();
      }
    } else if (widget.unlockedAchievements.isNotEmpty) {
      AppHaptics.reward();
    }
    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 1400),
    );
  }

  bool _navigating = false;

  Future<void> _navigate(Future<void> Function() action) async {
    if (_navigating || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => _navigating = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _navigating = false);
    }
  }

  bool _soundsPlayed = false;

  Future<void> _playResultSounds() async {
    if (!mounted ||
        widget.practice ||
        _soundsPlayed ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _soundsPlayed = true;
    final gain = await widget.xpGain;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Sfx.results(context, widget.result.earnedStars,
        perfect: widget.result.scorePercent == 100,
        goal: widget.reachedGoal,
        xp: (gain ?? 0) > 0);
  }

  bool _played = false;
  bool _autoPresented = false;
  bool _autoScheduled = false;
  bool _awaitingRewards = false;

  List<HighlightItem> _buildHighlights({required bool perfect}) {
    final result = widget.result;
    final missed = result.wrongCount + result.blankCount;
    final best = widget.previousBest;
    final hasFirstUnlockBadge = widget.unlockedAchievements.any(
      (u) =>
          u.progress.spec.id == AchievementId.quizExplorer && u.isFirstUnlock,
    );
    final highlights = [
      if (widget.firstTest && result.totalCount > 0 && !hasFirstUnlockBadge)
        const HighlightItem(Highlight.first, sample: false),
      if (widget.weeklyRecord != null) widget.weeklyRecord!,
      if (best != null && result.scorePercent > best)
        HighlightItem(Highlight.record,
            from: best, to: result.scorePercent, sample: false),
      if (widget.correctedCount > 0 &&
          widget.correctedCount == widget.previousMistakeCount &&
          missed == 0)
        HighlightItem(Highlight.corrected,
            to: widget.correctedCount, sample: false),
      if (perfect)
        HighlightItem(Highlight.jump, to: result.correctCount, sample: false),
    ];
    if (highlights.isEmpty &&
        widget.unlockedAchievements.isEmpty &&
        !widget.practice &&
        result.correctCount >= 10 &&
        result.scorePercent >= 80) {
      highlights.add(HighlightItem(Highlight.answers,
          to: result.correctCount, sample: false));
    }
    return highlights;
  }

  List<HighlightItem> _buildCelebrationQueue({required bool perfect}) => [
        for (final u in widget.unlockedAchievements)
          HighlightItem(
            Highlight.badge,
            sample: false,
            customTitle: u.progress.displayTitle == u.unlockedTierSpec.title
                ? u.progress.displayTitle
                : '${u.progress.displayTitle} · ${u.unlockedTierSpec.title}',
            customDetail: u.unlockedTierSpec.requirement,
            badgeProgress: u.progress,
            previousTier: u.previousTier,
          ),
        ..._buildHighlights(perfect: perfect),
      ];

  void _scheduleAutoPresentation() {
    if (_autoPresented || _autoScheduled) return;
    final result = widget.result;
    final perfect = !widget.practice &&
        result.scorePercent == 100 &&
        result.totalCount > 0 &&
        result.correctCount == result.totalCount;
    final queue = _buildCelebrationQueue(perfect: perfect);
    final deps = AppScope.maybeOf(context);
    final shouldOpenGoalChest = widget.reachedGoal &&
        deps != null &&
        deps.rewards is GoalRewardRepository &&
        !deps.rewards.state.goalClaimed;
    if (queue.isEmpty && !shouldOpenGoalChest) {
      _autoPresented = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _playResultSounds());
      return;
    }
    _awaitingRewards = true;
    _autoScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _autoScheduled = false;
      if (!mounted ||
          _autoPresented ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      _autoPresented = true;
      if (queue.isNotEmpty) {
        await Navigator.of(context).push(
          HighlightPlayer.route(context, queue),
        );
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final liveDeps = AppScope.maybeOf(context);
      if (widget.reachedGoal &&
          liveDeps != null &&
          liveDeps.rewards is GoalRewardRepository &&
          !liveDeps.rewards.state.goalClaimed) {
        await showStreakChest(context, goal: true);
      }
      if (!mounted) return;
      setState(() => _awaitingRewards = false);
      _syncConfetti();
      _playResultSounds();
    });
  }

  void _syncConfetti() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _confettiController.stop(clearAllParticles: true);
    } else if (!_awaitingRewards &&
        !widget.practice &&
        !_played &&
        widget.result.scorePercent >= 60 &&
        widget.result.scorePercent < 100) {
      _played = true;
      _confettiController.play();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    _scheduleAutoPresentation();
    _syncConfetti();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  String _headlineForStars(int stars) {
    return switch (stars) {
      3 => 'Əla nəticə!',
      2 => 'Yaxşı irəliləyirsən!',
      1 => 'Yaxşı başlanğıc!',
      _ => 'Məşqi tamamladın!',
    };
  }

  String _ordinalSuffix(int n) {
    final rem100 = n % 100;
    final rem1000 = n % 1000;
    if (rem100 == 0) {
      return rem1000 == 0 ? 'ci' : 'cü';
    }
    final last = n % 10;
    if (rem100 == 10 || rem100 == 30) return 'cu';
    if (rem100 == 20 || rem100 == 50 || rem100 == 70 || rem100 == 80) {
      return 'ci';
    }
    if (rem100 == 40 || rem100 == 60 || rem100 == 90) return 'cı';
    return switch (last) {
      1 || 2 || 5 || 7 || 8 => 'ci',
      3 || 4 => 'cü',
      6 => 'cı',
      9 => 'cu',
      _ => 'ci',
    };
  }

  String _formatDuration(Duration duration) {
    final seconds = duration.inSeconds;
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    if (mins == 0) return '$secs san';
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String _resultMessage(int missed) {
    if (widget.practice) {
      final summary = widget.correctedCount > 0
          ? '${widget.correctedCount} səhvi düzəltdin.'
          : 'Təkrar tamamlandı.';
      return '$summary Bu məşq test balını və XP-ni dəyişmir.';
    }
    final topic = widget.topic;
    if (topic != null && !topic.isCompleted && topic.quizzes.length > 1) {
      return '${topic.progressLabel}. Hər testdən ən azı 50% topla.';
    }
    final review = 'Gəl, $missed sualın həllinə bir də baxaq.';
    if (widget.finishedSubject && widget.result.earnedStars > 0) {
      const completed = 'Fənnin bütün mövzularını tamamladın!';
      return missed == 0 ? completed : '$completed $review';
    }
    if (missed > 0) return review;
    return topic?.isCompleted == true
        ? 'Mövzunu keçdin. Növbəti mövzuya davam et.'
        : 'Bütün cavabların doğrudur.';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final result = widget.result;
    final perfect = !widget.practice &&
        result.scorePercent == 100 &&
        result.totalCount > 0 &&
        result.correctCount == result.totalCount;
    final mascot = HazirolMascot(
      size: 88,
      mood: perfect
          ? MascotMood.perfectQuiz
          : widget.improvedStars
              ? MascotMood.personalBest
              : result.earnedStars > 0
                  ? MascotMood.clapping
                  : MascotMood.explaining,
      accent: accent,
    );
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
      >= 10 when !widget.practice => (
          RewardMotion.comboTen,
          'Ardıcıl $run düzgün cavab!',
        ),
      >= 5 when !widget.practice => (
          RewardMotion.comboFive,
          'Ardıcıl $run düzgün cavab!',
        ),
      _ when perfect => (RewardMotion.medal, 'Qüsursuz nəticə!'),
      _ => null,
    };
    final topic = widget.topic;
    final next = topic?.nextQuiz;
    final repo = AppScope.maybeOf(context)?.quizRepository;
    final missed = result.wrongCount + result.blankCount;
    final wallet =
        widget.reachedGoal ? AppScope.maybeOf(context)?.rewards : null;

    return Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          SafeArea(
            child: SingleChildScrollView(
              // Start the entry animations when the last reward route leaves.
              key: ValueKey(_awaitingRewards),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  if (perfect && !_awaitingRewards)
                    IziVictoryDance(child: mascot)
                  else
                    mascot,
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
                  if (!widget.practice)
                    StarRatingRow(
                      earned: result.earnedStars,
                      size: 36,
                      spacing: 10,
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    widget.practice
                        ? 'Təkrar tamamlandı!'
                        : _headlineForStars(result.earnedStars),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _resultMessage(missed),
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                      horizontal: AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.md,
                          children: [
                            Text(
                              '${result.scorePercent}%',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontSize: 36,
                                    color: accent.inkFor(palette.brightness),
                                  ),
                            ),
                            if (widget.xpGain != null)
                              FutureBuilder<int>(
                                  future: widget.xpGain,
                                  builder: (_, snapshot) {
                                    final gain = snapshot.data ?? 0;
                                    if (gain <= 0) {
                                      if (snapshot.data != 0 ||
                                          result.correctCount == 0) {
                                        return const SizedBox.shrink();
                                      }
                                      return const Text(
                                          'Bu sualların XP-sini bu gün artıq qazanmısan.',
                                          textAlign: TextAlign.center);
                                    }
                                    return TweenAnimationBuilder<double>(
                                        duration: MediaQuery
                                                .disableAnimationsOf(context)
                                            ? Duration.zero
                                            : const Duration(milliseconds: 960),
                                        tween: Tween(begin: 0, end: 1),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, t, __) => Row(
                                                mainAxisSize: MainAxisSize.min,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Transform.translate(
                                                      offset: Offset(
                                                          -26 * (1 - t),
                                                          20 * (1 - t)),
                                                      child: const AppSvgIcon(
                                                          AppIconAssets.xpBolt,
                                                          size: 34)),
                                                  Text(
                                                      '+${(gain * t).round()} XP',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium
                                                          ?.copyWith(
                                                              color:
                                                                  accent.inkFor(
                                                                palette
                                                                    .brightness,
                                                              ),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500)),
                                                  if (widget.xpMultiplier > 1)
                                                    Container(
                                                      margin:
                                                          const EdgeInsets.only(
                                                              left: 8),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 8,
                                                          vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: palette
                                                            .questionBackground,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                                    AppRadius
                                                                        .pill),
                                                      ),
                                                      child: Text(
                                                          '${widget.xpMultiplier}×',
                                                          style: Theme.of(
                                                                  context)
                                                              .textTheme
                                                              .labelLarge
                                                              ?.copyWith(
                                                                  color: palette
                                                                      .questionInk)),
                                                    ),
                                                ]));
                                  }),
                          ],
                        ),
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
                        const SizedBox(height: AppSpacing.md),
                        Builder(builder: (context) {
                          final isDark = palette.brightness == Brightness.dark;
                          final correctBox = _StatBox(
                            order: 0,
                            label: 'Düzgün',
                            value: '${result.correctCount}',
                            color: isDark
                                ? palette.success
                                : const Color(0xFF2F7A00),
                            tint: palette.successTint,
                          );
                          final wrongBox = _StatBox(
                            order: 1,
                            label: 'Səhv',
                            value: '${result.wrongCount}',
                            color: isDark
                                ? palette.error
                                : const Color(0xFFC62828),
                            tint: palette.errorTint,
                          );
                          final blankBox = _StatBox(
                            order: 2,
                            label: 'Boş',
                            value: '${result.blankCount}',
                            color: isDark
                                ? palette.warning
                                : const Color(0xFF9C4900),
                            tint: palette.warningTint,
                          );
                          final timeBox = _StatBox(
                            order: result.blankCount > 0 ? 3 : 2,
                            label: 'Vaxt',
                            value: _formatDuration(result.elapsed),
                            color: accent.inkFor(palette.brightness),
                            tint: accent.tint(palette.brightness),
                          );
                          if (result.blankCount > 0 &&
                              MediaQuery.sizeOf(context).width < 420) {
                            return Column(
                              children: [
                                Row(children: [
                                  Expanded(child: correctBox),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(child: wrongBox),
                                ]),
                                const SizedBox(height: AppSpacing.sm),
                                Row(children: [
                                  Expanded(child: blankBox),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(child: timeBox),
                                ]),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: correctBox),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: wrongBox),
                              if (result.blankCount > 0) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(child: blankBox),
                              ],
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: timeBox),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                  if (!widget.practice)
                    TopicResults(
                        result: result,
                        topic: topic,
                        onReview: repo is ApiQuizRepository &&
                                !widget.isSpacedReview &&
                                !_navigating
                            ? () => _navigate(() => Navigator.of(context)
                                .pushReplacement<void, void>(
                                    MaterialPageRoute<void>(
                                        builder: (_) => QuizScreen(
                                              quizId: 'weak_topic_review',
                                              subject: widget.subject,
                                              topicId: '',
                                              quizTitle:
                                                  'Zəif mövzuların təkrarı',
                                              isSpacedReview: true,
                                              sessionLoader: () =>
                                                  repo.startWeakTopicsReview(
                                                      subjectId:
                                                          result.subjectId),
                                            ))))
                            : null),
                  for (final medal in widget.newMedals) ...[
                    const SizedBox(height: AppSpacing.lg),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 860),
                      builder: (_, t, child) =>
                          RewardSlide(progress: t, child: child!),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: context.palette.primary, width: 2)),
                        child: Row(children: [
                          if (MediaQuery.disableAnimationsOf(context))
                            MedalArt(medal, size: 74)
                          else
                            SpinningMedal(medal, size: 74),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('Yeni medal qazandın!',
                                    style:
                                        Theme.of(context).textTheme.labelLarge),
                                Text(medal.title,
                                    style:
                                        Theme.of(context).textTheme.titleLarge),
                              ])),
                        ]),
                      ),
                    ),
                  ],
                  TextButton.icon(
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Nəticəni paylaş'),
                      onPressed: () {
                        final detail =
                            '${result.correctCount}/${result.totalCount} düzgün · ${result.scorePercent}%';
                        final name = AppScope.maybeOf(context)
                                ?.authRepository
                                .currentUser
                                ?.name ??
                            '';
                        const image =
                            AssetImage('assets/images/izi_map_star.png');
                        showIziShare(context,
                            heading: 'Nəticəni paylaş',
                            title: name.isEmpty
                                ? widget.subject.name
                                : '$name · ${widget.subject.name}',
                            detail: '${result.quizTitle}\n$detail',
                            images: const [image],
                            art: const Image(image: image, height: 112),
                            message:
                                'HazırOl · ${widget.subject.name} · $detail');
                      }),
                  if (widget.unlockedAchievements.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _UnlockedAchievementsCard(
                      items: widget.unlockedAchievements,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  if (!widget.practice &&
                      result.earnedStars > 0 &&
                      next != null &&
                      next.id != result.quizId) ...[
                    TactileButton(
                        label: () {
                          final idx = topic!.quizzes.indexOf(next) + 1;
                          return '$idx-${_ordinalSuffix(idx)} testə başla';
                        }(),
                        onPressed: _navigating
                            ? null
                            : () => _navigate(() async {
                                  final wasEmpty =
                                      AppScope.of(context).energy.state.isEmpty;
                                  if (!await ensureEnergyToStart(context)) {
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  await Navigator.of(context)
                                      .pushReplacement<void, void>(
                                    MaterialPageRoute<void>(
                                      builder: (_) => QuizScreen(
                                        energyPromptShown: wasEmpty,
                                        quizId: next.id,
                                        topicId: next.topicId,
                                        topicTitle: topic!.title,
                                        subject: widget.subject,
                                        quizTitle: next.title,
                                      ),
                                    ),
                                  );
                                })),
                    const SizedBox(height: 12),
                  ],
                  if (result.serverScorePercent == null &&
                      result.mistakeIds.isNotEmpty) ...[
                    const Text(
                        'Səhvlər üzərində məşq balını və XP-ni dəyişmir.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TactileButton(
                        label:
                            '${result.mistakeIds.length} səhvi yenidən həll et',
                        variant: TactileButtonVariant.success,
                        onPressed: _navigating
                            ? null
                            : () => _navigate(() => Navigator.of(context)
                                .push<void>(MaterialPageRoute<void>(
                                    builder: (_) => QuizScreen(
                                        quizId: result.quizId,
                                        topicId: result.topicId,
                                        topicTitle: topic?.title,
                                        subject: widget.subject,
                                        quizTitle: result.quizTitle,
                                        practiceIds: result.mistakeIds,
                                        previousMistakes:
                                            result.mistakeIds))))),
                    const SizedBox(height: 12),
                  ],
                  _ActionPair(
                    stacked: widget.practice,
                    first: TactileButton(
                      label: missed == 0 ? 'İzahlara bax' : 'İzi ilə təkrar',
                      icon: PhosphorIconsDuotone.fileText,
                      backgroundColor: accent.primary,
                      shadowColor: accent.shadow,
                      onPressed: _navigating
                          ? null
                          : () => _navigate(() async {
                                await Navigator.of(context).push<void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) => QuizReviewScreen(
                                      result: result,
                                      subject: widget.subject,
                                    ),
                                  ),
                                );
                              }),
                    ),
                    second: TactileButton(
                      label: widget.isSpacedReview
                          ? 'Dərslərə qayıt'
                          : widget.practice
                              ? 'Əvvəlki nəticəyə qayıt'
                              : 'Yenidən işlə',
                      icon: PhosphorIconsBold.arrowsClockwise,
                      variant: TactileButtonVariant.neutral,
                      onPressed: _navigating
                          ? null
                          : () => _navigate(() async {
                                if (widget.practice || widget.isSpacedReview) {
                                  Navigator.of(context).pop();
                                  return;
                                }
                                final wasEmpty =
                                    AppScope.of(context).energy.state.isEmpty;
                                if (!await ensureEnergyToStart(context)) return;
                                if (!context.mounted) return;
                                await Navigator.of(context)
                                    .pushReplacement<void, void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) => QuizScreen(
                                      energyPromptShown: wasEmpty,
                                      quizId: result.quizId,
                                      topicId: result.topicId,
                                      topicTitle: topic?.title,
                                      subject: widget.subject,
                                      quizTitle: result.quizTitle,
                                      previousMistakes: result.mistakeIds,
                                    ),
                                  ),
                                );
                              }),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (!widget.practice)
                    TactileButton(
                      label: 'Mövzulara qayıt',
                      variant: TactileButtonVariant.ghost,
                      onPressed: _navigating
                          ? null
                          : () => _navigate(() async {
                                Navigator.of(context).pop();
                              }),
                    ),
                ],
              ),
            ),
          ),
          if (wallet is GoalRewardRepository)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 4,
              right: MediaQuery.paddingOf(context).right + 8,
              child: ListenableBuilder(
                listenable: wallet,
                builder: (_, __) => Semantics(
                  button: true,
                  label: '${wallet.state.balance} almaz. Almaz paketlərini aç',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => showDiamondSheet(context),
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Center(
                          widthFactor: 1,
                          child: ExcludeSemantics(
                            child: DiamondCount(wallet.state.balance,
                                wallet: wallet,
                                style: Theme.of(context).textTheme.labelLarge),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (perfect && !_awaitingRewards)
            const Positioned.fill(
              child: IgnorePointer(
                child: RewardAnimation(RewardMotion.celebration),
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
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.order,
    required this.label,
    required this.value,
    required this.color,
    required this.tint,
  });

  final int order;
  final String label;
  final String value;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return RewardEntrance(
        order: order,
        child: Container(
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
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
        ));
  }
}

/// Two actions side by side to keep the result screen short; stacked when
/// labels could be too long for half width.
class _ActionPair extends StatelessWidget {
  const _ActionPair(
      {required this.first, required this.second, this.stacked = false});

  final Widget first, second;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    if (stacked || MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(children: [
        first,
        const SizedBox(height: AppSpacing.md),
        second,
      ]);
    }
    return Row(children: [
      Expanded(child: first),
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: second),
    ]);
  }
}

class _UnlockedAchievementsCard extends StatelessWidget {
  const _UnlockedAchievementsCard({required this.items});

  final List<UnlockedAchievement> items;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final isDark = palette.brightness == Brightness.dark;
    final lead = items.first;
    final accentColor = lead.progress.spec.primaryColor;
    final shadowColor = isDark
        ? lead.progress.spec.shadowColor
        : lead.progress.spec.shadowColor.withValues(alpha: 0.45);
    final labelInk = isDark
        ? accentColor
        : Color.lerp(lead.progress.spec.shadowColor, AppColors.lightText, 0.2)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: accentColor.withValues(alpha: 0.6), width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: lead.progress.spec.tint(palette.brightness),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    items.length == 1
                        ? 'YENİ NAİLİYYƏT AÇILDI!'
                        : '${items.length} YENİ NAİLİYYƏT AÇILDI!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(
                      fontSize: 11,
                      letterSpacing: 0.4,
                      color: labelInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Compact horizontal strip: each badge was already celebrated
          // full-screen, so here we only list them. Tap opens details.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final u in items)
                  Semantics(
                    button: true,
                    label:
                        '${u.progress.displayTitle}, ${u.progress.tierLabel}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () => showAchievementDetail(context, u.progress),
                      child: SizedBox(
                        width: 76,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              AchievementBadgeArt(
                                progress: u.progress,
                                size: 52,
                                showTierStars: true,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                u.progress.displayTitle,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
