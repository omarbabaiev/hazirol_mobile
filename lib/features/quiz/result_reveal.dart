import 'package:hazirol_mobile/core/design_system/widgets/tactile_icon_button.dart';
import 'package:hazirol_mobile/features/quiz/widgets/share_result.dart';
import 'package:hazirol_mobile/core/design_system/widgets/success_gleam.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/features/quiz/widgets/result_celebration.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/features/streak/streak_unfreeze_screen.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reveal_action.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/weekly_streak_strip.dart';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/features/quiz/widgets/feedback_banner_sheet.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class CourseGain {
  const CourseGain(this.title, this.before, this.after, this.total, this.unit);
  final String title, unit;
  final int before, after, total;
}

class ResultReveal extends StatefulWidget {
  const ResultReveal({
    super.key,
    required this.result,
    required this.subject,
    required this.xp,
    this.xpMultiplier = 1,
    this.reachedGoal = false,
    required this.gain,
    this.streak,
    this.details = const SizedBox.shrink(),
    this.safeTop = true,
    this.summaryContent,
    this.summaryActionLabel,
    this.summaryActionColor,
    this.summaryActionShadow,
    this.onSummaryAction,
  });
  final QuizAttemptResult result;
  final Subject subject;
  final Future<int>? xp;
  final int xpMultiplier;
  final bool reachedGoal;
  final CourseGain? gain;
  final RewardState? streak;
  final Widget details;
  final bool safeTop;
  final Widget? summaryContent;
  final String? summaryActionLabel;
  final Color? summaryActionColor;
  final Color? summaryActionShadow;
  final VoidCallback? onSummaryAction;
  @override
  State<ResultReveal> createState() => _ResultRevealState();
}

class _ResultRevealState extends State<ResultReveal>
    with SingleTickerProviderStateMixin {
  int step = 0;
  bool _thawed = false;
  bool _expanded = false;
  late final AnimationController _expandController;

  static const _expandDuration = Duration(milliseconds: 610);

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: _expandDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_expanded && MediaQuery.disableAnimationsOf(context)) {
      _expandController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (widget.summaryContent != null) {
      if (_expanded) return;
      final reduced = MediaQuery.disableAnimationsOf(context);
      setState(() => _expanded = true);
      if (reduced) {
        _expandController.value = 1.0;
      } else {
        _expandController.forward();
      }
      return;
    }
    setState(() => step++);
  }

  @override
  Widget build(BuildContext context) {
    final gain = step == 1 ? widget.gain : null;
    final hasInlineSummary = widget.summaryContent != null;
    if (step > 0 && gain == null && !hasInlineSummary) return widget.details;
    final r = widget.result;
    final streak = widget.streak;
    if (!_thawed &&
        streak != null &&
        streak.streak > 0 &&
        streak.practiceDays.contains(streak.day) &&
        streak.frozenDays.contains(streak.day - 1)) {
      return StreakUnfreezeScreen(
        onComplete: () => setState(() => _thawed = true),
      );
    }
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final ink = accent.inkFor(palette.brightness);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context).textTheme;
    final seconds = r.elapsed.inSeconds;
    String timeAt(double p) {
      final elapsed = (seconds * p).round();
      return '${elapsed ~/ 60}:${(elapsed % 60).toString().padLeft(2, '0')}';
    }

    final viewport = MediaQuery.sizeOf(context);
    final size = hasInlineSummary
        ? (viewport.shortestSide * .52).clamp(140.0, 230.0)
        : math
            .min(viewport.width * .67, viewport.height * .31)
            .clamp(140.0, 275.0);
    final recap = streak != null &&
        streak.streak > 0 &&
        streak.practiceDays.contains(streak.day);
    final timing = ResultTiming(
        celebrate: gain == null && r.earnedStars > 0,
        boosted: widget.xpMultiplier > 1);
    final duration = gain == null ? timing.duration(recap) : 3.4;
    final perfect = gain == null &&
        r.scorePercent == 100 &&
        (r.totalCount == 0 || r.correctCount == r.totalCount);
    return Scaffold(
        body: SafeArea(
            top: widget.safeTop,
            child: TweenAnimationBuilder<double>(
                key: ValueKey(gain != null ? 'gain' : 'main'),
                duration: reduced
                    ? Duration.zero
                    : Duration(milliseconds: (duration * 1000).round()),
                tween: Tween(begin: reduced ? duration : 0.0, end: duration),
                child: HazirolMascot(
                    size: size,
                    accent: accent,
                    idleMotion: true,
                    mood: gain != null
                        ? MascotMood.highFive
                        : perfect
                            ? MascotMood.perfectQuiz
                            : r.earnedStars > 0
                                ? MascotMood.clapping
                                : MascotMood.encouraging),
                builder: (context, t, fox) {
                  double phase(double start, double length) =>
                      ((t - start) / length).clamp(0.0, 1.0);
                  Widget appear(double start, Widget child) {
                    final p = Curves.easeOut.transform(phase(start, .36));
                    return IgnorePointer(
                        ignoring: p == 0,
                        child: Opacity(
                            opacity: p,
                            child: Transform.translate(
                                offset: Offset(0, 18 * (1 - p)),
                                child: child)));
                  }

                  final intro =
                      timing.intro == 0 ? 1.0 : phase(0, timing.intro);
                  final enter =
                      const Interval(0, .23, curve: Curves.easeOutCubic)
                          .transform(intro);
                  final zoom = 1 -
                      const Interval(.49, .77, curve: Curves.easeInOutCubic)
                          .transform(intro);
                  final celebrating =
                      perfect || gain != null || r.earnedStars > 0;
                  final launch = perfect ? .58 : (gain == null ? .24 : .92);
                  final jumpTime = phase(launch, .58);
                  final jump =
                      celebrating ? 4 * jumpTime * (1 - jumpTime) : 0.0;
                  final squash = celebrating
                      ? math.sin(math.pi * phase(launch - .15, .15)) +
                          .55 * math.sin(math.pi * phase(launch + .58, .17))
                      : 0.0;
                  return AnimatedBuilder(
                    animation: _expandController,
                    builder: (context, _) {
                      final e =
                          hasInlineSummary ? _expandController.value : 0.0;
                      double expandPhase(double start, double length) =>
                          ((e - start) / length).clamp(0.0, 1.0);

                      final motion = Curves.easeInOut.transform(e);
                      final mascotFade =
                          Curves.easeOut.transform(expandPhase(0.0, 0.75));
                      final titleFade =
                          Curves.easeOut.transform(expandPhase(0.0, 0.55));
                      final contentAppear = hasInlineSummary
                          ? Curves.easeOut.transform(expandPhase(0.41, 0.59))
                          : 0.0;

                      final sceneFox = perfect && !reduced
                          ? HazirolMascot(
                              size: size,
                              accent: accent,
                              idleMotion: true,
                              mood: t < .48
                                  ? MascotMood.discovery
                                  : MascotMood.perfectQuiz,
                            )
                          : fox!;
                      final trophyProgress =
                          perfect ? phase(timing.intro - .25, .42) : 0.0;
                      final mascotStack = CustomPaint(
                        painter: celebrating && !reduced
                            ? RewardFlare(phase(launch, 1.08), palette.warning)
                            : null,
                        foregroundPainter: perfect && !reduced
                            ? _PerfectConfetti(phase(.82, 1.3), palette.warning,
                                accent.primary)
                            : null,
                        child: Transform.translate(
                          offset: Offset(0, -size * .15 * jump),
                          child: Transform.rotate(
                            angle: -.085 * jump,
                            child: Transform.scale(
                              alignment: Alignment.bottomCenter,
                              scaleX: 1 + .08 * squash - .035 * jump,
                              scaleY: 1 - .11 * squash + .07 * jump,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  sceneFox,
                                  if (perfect)
                                    Positioned(
                                      right: size * .02,
                                      bottom: size * .06,
                                      child: ExcludeSemantics(
                                        child: Opacity(
                                          opacity: trophyProgress,
                                          child: Transform.scale(
                                            scale: Curves.easeOutBack
                                                .transform(trophyProgress),
                                            child: Icon(
                                                Icons.emoji_events_rounded,
                                                key: const ValueKey(
                                                    'perfect_result_trophy'),
                                                color: palette.warning,
                                                size: size * .32),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );

                      Widget buildMascotSection() {
                        final section = Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: CustomPaint(
                            painter: intro < 1
                                ? IziFinishArt(intro, viewport)
                                : null,
                            child: Transform.translate(
                              // Keep the enlarged ears inside the viewport on
                              // shorter screens and above a weekly recap.
                              offset: Offset(-viewport.width * .8 * (1 - enter),
                                  size * .18 * zoom),
                              child: Transform.scale(
                                scale: 1 + .42 * zoom,
                                child: mascotStack,
                              ),
                            ),
                          ),
                        );
                        if (!hasInlineSummary || e == 0.0) return section;
                        return ClipRect(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            heightFactor: (1 - motion).clamp(0.0, 1.0),
                            child: IgnorePointer(
                              ignoring: _expanded,
                              child: Opacity(
                                opacity: (1 - mascotFade).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, -size * 0.45 * motion),
                                  child: section,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      Widget buildHeadlineSection() {
                        final headline = Padding(
                          padding: const EdgeInsets.only(bottom: 36),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              RewardSlide(
                                progress: phase(timing.intro, .38),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        perfect
                                            ? 'Qüsursuz nəticə!'
                                            : r.earnedStars > 0
                                                ? 'Əla iş!'
                                                : 'Bir daha sınayaq!',
                                        textAlign: TextAlign.center,
                                        style: theme.headlineMedium?.copyWith(
                                          color: ink,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (r.totalCount > 0) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                            '${r.totalCount} sualdan ${r.correctCount} düzgün cavab',
                                            textAlign: TextAlign.center,
                                            style: theme.bodyLarge),
                                      ],
                                    ]),
                              ),
                              if (intro < .6 && !timing.boosted)
                                Transform.translate(
                                    offset: Offset(0, size * .33),
                                    child: Opacity(
                                      opacity: 1 -
                                          const Interval(.47, .6)
                                              .transform(intro),
                                      child: RewardSlide(
                                        progress: const Interval(.08, .28)
                                            .transform(intro),
                                        child: Text('Test bitdi!',
                                            textAlign: TextAlign.center,
                                            style: theme.headlineLarge
                                                ?.copyWith(
                                                    color: palette.questionInk,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                      ),
                                    )),
                            ],
                          ),
                        );
                        if (!hasInlineSummary || e == 0.0) return headline;
                        return ClipRect(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            heightFactor: (1 - motion).clamp(0.0, 1.0),
                            child: IgnorePointer(
                              ignoring: _expanded,
                              child: Opacity(
                                opacity: (1 - titleFade).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, -18 * motion),
                                  child: headline,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      Widget buildStatsSection() => FutureBuilder<int>(
                            key: const ValueKey('result_stats_row'),
                            future: widget.xp,
                            builder: (_, snapshot) {
                              final xp = (snapshot.data ?? 0) > 0
                                  ? snapshot.data
                                  : null;
                              final boosted =
                                  xp != null && widget.xpMultiplier > 1;
                              final bonus = boosted ? phase(.92, .46) : 0.0;
                              final focus = _expanded || !timing.boosted
                                  ? 0.0
                                  : 1 -
                                      Curves.easeInOutCubic
                                          .transform(phase(1.35, .46));
                              return ResultCues(
                                  seconds: _expanded ? duration : t,
                                  timing: timing,
                                  hasXp: xp != null,
                                  completion: widget.reachedGoal
                                      ? Sfx.dailyGoalComplete
                                      : perfect
                                          ? Sfx.lessonPerfect
                                          : Sfx.lessonComplete,
                                  child: Row(children: [
                                    ResultStatTile(
                                        focus: focus,
                                        progress: _expanded
                                            ? 1
                                            : phase(timing.first, .76),
                                        title: boosted && bonus > 0
                                            ? '${widget.xpMultiplier}× XP'
                                            : xp != null
                                                ? 'XP'
                                                : 'Düzgün',
                                        icon: xp != null
                                            ? const AppSvgIcon(
                                                AppIconAssets.xpBolt,
                                                size: 28)
                                            : const Icon(
                                                Icons.check_circle_rounded),
                                        color: Color.lerp(palette.warning,
                                            const Color(0xffb882ff), bonus)!,
                                        value: (p) {
                                          if (xp == null) {
                                            return '${(r.correctCount * p).round()}/${r.totalCount}';
                                          }
                                          final base = boosted
                                              ? xp ~/ widget.xpMultiplier
                                              : xp;
                                          final count = boosted
                                              ? Curves.easeOut
                                                  .transform(phase(.46, .36))
                                              : p;
                                          final total = base * count +
                                              (xp - base) *
                                                  Curves.easeOut
                                                      .transform(bonus);
                                          return '+${total.round()}';
                                        }),
                                    const SizedBox(width: 10),
                                    ResultStatTile(
                                        progress: _expanded
                                            ? 1
                                            : phase(timing.accuracy, .76),
                                        title: 'Dəqiqlik',
                                        icon: const Icon(
                                            Icons.track_changes_rounded),
                                        color: palette.success,
                                        value: (p) =>
                                            '${(r.scorePercent * p).round()}%'),
                                    const SizedBox(width: 10),
                                    ResultStatTile(
                                        progress: _expanded
                                            ? 1
                                            : phase(timing.time, .76),
                                        title: 'Vaxt',
                                        icon: const Icon(Icons.timer_rounded),
                                        color: accent.primary,
                                        value: timeAt),
                                  ]));
                            },
                          );

                      final summaryBody = hasInlineSummary && motion > 0
                          ? IgnorePointer(
                              ignoring: !_expanded,
                              child: Opacity(
                                opacity: contentAppear,
                                child: Transform.translate(
                                  offset: Offset(0, 18 * (1 - contentAppear)),
                                  child: widget.summaryContent!,
                                ),
                              ),
                            )
                          : null;

                      final nextButton = TactileButton(
                        label: 'NÖVBƏTİ',
                        fontSize: FeedbackBannerSheet.buttonFontSize,
                        fontWeight: FeedbackBannerSheet.buttonFontWeight,
                        letterSpacing: FeedbackBannerSheet.buttonLetterSpacing,
                        onPressed: _handleNext,
                      );
                      final footerButton = _expanded &&
                              hasInlineSummary &&
                              widget.summaryActionLabel != null
                          ? ConstrainedBox(
                              key: const ValueKey('reveal_summary_action'),
                              constraints: const BoxConstraints(minHeight: 56),
                              child: TactileButton(
                                label: widget.summaryActionLabel!,
                                fontSize: FeedbackBannerSheet.buttonFontSize,
                                fontWeight:
                                    FeedbackBannerSheet.buttonFontWeight,
                                letterSpacing:
                                    FeedbackBannerSheet.buttonLetterSpacing,
                                backgroundColor: widget.summaryActionColor,
                                shadowColor: widget.summaryActionShadow,
                                onPressed: widget.onSummaryAction,
                              ),
                            )
                          : RevealAction(
                              key: const ValueKey('reveal_next_action'),
                              progress: gain != null
                                  ? t / duration
                                  : phase(
                                      math.max(.4, timing.first - .55), 1.1),
                              child: hasInlineSummary ||
                                      gain != null ||
                                      r.totalCount == 0
                                  ? nextButton
                                  : Row(children: [
                                      TactileIconButton(
                                        tooltip: 'Nəticəni paylaş',
                                        icon: PhosphorIconsBold.export,
                                        size: 50,
                                        foregroundColor: palette.primary,
                                        onPressed: () => shareResult(
                                            context, r, widget.subject.name),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                          child: SuccessSweep(
                                              radius: 16,
                                              delay: const Duration(
                                                  milliseconds: 290),
                                              child: nextButton)),
                                    ]),
                            );

                      return Column(children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (_, box) => SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints:
                                    BoxConstraints(minHeight: box.maxHeight),
                                child: Align(
                                  alignment: Alignment.lerp(
                                    Alignment.center,
                                    Alignment.topCenter,
                                    motion,
                                  )!,
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(maxWidth: 490),
                                    padding: EdgeInsets.fromLTRB(
                                      18,
                                      lerpDouble(24, 12, motion)!,
                                      18,
                                      24,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        motion < 1.0
                                            ? buildMascotSection()
                                            : const SizedBox.shrink(),
                                        if (gain == null) ...[
                                          motion < 1.0
                                              ? buildHeadlineSection()
                                              : const SizedBox.shrink(),
                                          buildStatsSection(),
                                          if (summaryBody != null)
                                            motion >= 1.0
                                                ? summaryBody
                                                : ClipRect(
                                                    child: Align(
                                                      alignment:
                                                          Alignment.topCenter,
                                                      heightFactor: motion,
                                                      child: summaryBody,
                                                    ),
                                                  ),
                                          if (!_expanded && recap)
                                            _StreakRecap(streak,
                                                phase(timing.streak, 1.35)),
                                        ] else ...[
                                          appear(
                                              .1,
                                              Text(gain.title,
                                                  textAlign: TextAlign.center,
                                                  style: theme.titleLarge)),
                                          appear(
                                              .65,
                                              Text(
                                                  '${gain.after}/${gain.total} ${gain.unit}',
                                                  style: theme.headlineMedium
                                                      ?.copyWith(
                                                          color: ink,
                                                          fontWeight: FontWeight
                                                              .w900))),
                                          const SizedBox(height: 18),
                                          appear(
                                            .35,
                                            Builder(builder: (_) {
                                              final fill = Curves.easeOutCubic
                                                  .transform(phase(.7, 1.15));
                                              final from = gain.total <= 0
                                                  ? 0.0
                                                  : (gain.before / gain.total)
                                                      .clamp(0.0, 1.0);
                                              final to = gain.total <= 0
                                                  ? 0.0
                                                  : (gain.after / gain.total)
                                                      .clamp(0.0, 1.0);
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12),
                                                child: ChunkyProgressBar(
                                                  value:
                                                      from + (to - from) * fill,
                                                  height: 22,
                                                  color: accent.primary,
                                                  animate: false,
                                                  burstTrigger:
                                                      fill >= 1.0 ? 1 : 0,
                                                ),
                                              );
                                            }),
                                          ),
                                        ]
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                          child: hasInlineSummary
                              ? AnimatedSwitcher(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 280),
                                  child: footerButton,
                                )
                              : footerButton,
                        ),
                      ]);
                    },
                  );
                })));
  }
}

/// Framed animated stat tile matching the Duolingo-inspired result reveal.
class ResultStatTile extends StatelessWidget {
  const ResultStatTile({
    this.focus = 0,
    super.key,
    required this.progress,
    required this.title,
    required this.icon,
    required this.color,
    required this.value,
  });

  final double progress, focus;
  final String title;
  final Widget icon;
  final Color color;
  final String Function(double) value;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final frame =
        const Interval(.55, .88, curve: Curves.easeOutCubic).transform(p);
    final pop = math.sin(math.pi * const Interval(.55, 1).transform(p));
    final count = const Interval(0, .55, curve: Curves.easeOut).transform(p);

    final palette = context.palette;
    final ink = palette.brightness == Brightness.dark
        ? (color.computeLuminance() < 0.14
            ? Color.lerp(color, Colors.white, .52)!
            : color)
        : Color.lerp(color, Colors.black, .38)!;
    return Expanded(
      child: LayoutBuilder(
          builder: (_, box) => Transform.translate(
                offset: Offset((box.maxWidth + 10) * focus, 0),
                child: FractionallySizedBox(
                  widthFactor: 1 + .72 * focus,
                  child: RewardSlide(
                    progress: const Interval(0, .44).transform(p),
                    distance: 24,
                    child: CustomPaint(
                        foregroundPainter: RewardFlare(
                            const Interval(.48, 1).transform(p), color),
                        child: Transform.scale(
                            scale: 1 + .075 * pop,
                            child: Container(
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: frame),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.all(3),
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Opacity(
                                        opacity: frame,
                                        child: FittedBox(
                                          child: Text(
                                            title
                                                .replaceAll('i', 'İ')
                                                .toUpperCase(),
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: AppFontSize.xs,
                                              color: AppColors.onAccent(color),
                                            ),
                                          ),
                                        )),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: palette.surface
                                          .withValues(alpha: frame),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Transform.scale(
                                        scale: 1 + .16 * (1 - frame),
                                        child: Column(
                                          children: [
                                            SizedBox(
                                              height: 28,
                                              child: Center(
                                                child: IconTheme(
                                                  data: IconThemeData(
                                                      color: ink, size: 28),
                                                  child: icon,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                value(count),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: AppFontSize.lg,
                                                  color: ink,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )),
                                  ),
                                ],
                              ),
                            ))),
                  ),
                ),
              )),
    );
  }
}

class _StreakRecap extends StatelessWidget {
  const _StreakRecap(this.streak, this.t);

  final RewardState streak;
  final double t;

  @override
  Widget build(BuildContext context) {
    final fire = const Interval(.12, .48).transform(t);
    final pulse = math.sin(math.pi * fire);
    final days = streak.streak - (fire < .46 ? 1 : 0);
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(children: [
        RewardSlide(
          progress: const Interval(0, .3).transform(t),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.scale(
                scale: 1 + .42 * pulse,
                child: CustomPaint(
                  painter: RewardFlare(
                      const Interval(.21, .8).transform(t), palette.warning),
                  child: AppSvgIcon(AppIconAssets.streakFlame,
                      size: 30, color: fire < .35 ? palette.muted : null),
                )),
            const SizedBox(width: 8),
            Flexible(
                child: Transform.scale(
                    scale: 1 + .12 * pulse,
                    child: Text('$days günlük seriya',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Color.lerp(
                                    palette.muted, palette.ink, fire))))),
          ]),
        ),
        const SizedBox(height: 8),
        RewardSlide(
            progress: const Interval(.35, .72).transform(t),
            child: WeeklyStreakStrip(
              reveal: const Interval(.44, 1).transform(t),
              dates: streak.practiceDays,
              repairs: {...streak.repairs, ...streak.frozenDays},
            )),
      ]),
    );
  }
}

/// A finite burst kept on the result timeline, with no repeating ticker.
class _PerfectConfetti extends CustomPainter {
  const _PerfectConfetti(this.progress, this.gold, this.accent);
  final double progress;
  final Color gold, accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final paint = Paint();
    for (var i = 0; i < 18; i++) {
      final angle = math.pi * (1.05 + (i / 17) * .9);
      final distance = size.width * (.28 + (i % 4) * .07) * progress;
      final position = size.center(Offset.zero) +
          Offset.fromDirection(angle, distance) +
          Offset(0, size.height * .35 * progress * progress);
      paint.color = (i.isEven ? gold : accent)
          .withValues(alpha: (1 - progress).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(i.toDouble() + progress * 5);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-3, -5, 6, 10), const Radius.circular(2)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PerfectConfetti oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.gold != gold ||
      oldDelegate.accent != accent;
}
