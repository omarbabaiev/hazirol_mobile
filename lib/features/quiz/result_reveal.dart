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
    final palette = context.palette;
    final accent = palette.accentFor(widget.subject.accentKey);
    final ink = accent.inkFor(palette.brightness);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context).textTheme;
    final seconds = r.elapsed.inSeconds;
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final size =
        (MediaQuery.sizeOf(context).shortestSide * .52).clamp(140.0, 230.0);
    return Scaffold(
        body: SafeArea(
            top: widget.safeTop,
            child: TweenAnimationBuilder<double>(
                key: ValueKey(gain != null ? 'gain' : 'main'),
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 3400),
                tween: Tween(begin: reduced ? 3.4 : 0.0, end: 3.4),
                child: HazirolMascot(
                    size: size,
                    accent: accent,
                    mood: gain != null
                        ? MascotMood.highFive
                        : r.scorePercent == 100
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

                  final intro = gain == null && !_expanded
                      ? 1 - Curves.easeInOut.transform(phase(.22, .61))
                      : 0.0;
                  final jump = gain == null
                      ? 0.0
                      : math.sin(math.pi * phase(1.18, 1.05));

                  return AnimatedBuilder(
                    animation: _expandController,
                    builder: (context, _) {
                      final e = hasInlineSummary ? _expandController.value : 0.0;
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

                      final mascotStack = Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            if (intro > 0)
                              Transform.rotate(
                                  angle: -.18,
                                  child: Container(
                                      height: size,
                                      width: double.infinity,
                                      color: accent.primary
                                          .withValues(alpha: .28 * intro))),
                            for (int i = 0; i < 8; i++)
                              Transform.translate(
                                  offset: Offset.fromDirection(
                                      i * math.pi / 4 + .25,
                                      size *
                                          (.32 +
                                              .29 *
                                                  phase(
                                                      gain == null ? .45 : 1.44,
                                                      .95))),
                                  child: Transform.rotate(
                                      angle: phase(.5, 2) * math.pi,
                                      child: Icon(Icons.auto_awesome,
                                          size: (i.isEven ? 24 : 15) *
                                              math.sin(math.pi *
                                                  phase(
                                                      gain == null ? .45 : 1.44,
                                                      1.2)),
                                          color: palette.warning))),
                            Transform.translate(
                                offset: Offset(0, -34 * jump),
                                child: Transform.rotate(
                                    angle: -.16 * jump,
                                    child: Transform.scale(
                                        scale: 1 + .58 * intro + .09 * jump,
                                        child: fox))),
                          ]);

                      Widget buildMascotSection() {
                        final section = Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: mascotStack,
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
                          child: Text(
                            intro > .5
                                ? 'Test bitdi!'
                                : r.scorePercent == 100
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
                              return Row(children: [
                                ResultStatTile(
                                    progress: _expanded
                                        ? 1.0
                                        : ((t - 1.15) / .68).clamp(0.0, 1.0),
                                    title: xp != null ? 'XP' : 'Düzgün',
                                    icon: xp != null
                                        ? const AppSvgIcon(
                                            AppIconAssets.xpBolt,
                                            size: 28)
                                        : const Icon(
                                            Icons.check_circle_rounded),
                                    color: palette.warning,
                                    value: (p) => xp != null
                                        ? '+${(xp * p).round()}'
                                        : '${(r.correctCount * p).round()}/${r.totalCount}'),
                                const SizedBox(width: 10),
                                ResultStatTile(
                                    progress: _expanded
                                        ? 1.0
                                        : ((t - 1.86) / .68).clamp(0.0, 1.0),
                                    title: 'Dəqiqlik',
                                    icon: const Icon(
                                        Icons.track_changes_rounded),
                                    color: palette.success,
                                    value: (p) =>
                                        '${(r.scorePercent * p).round()}%'),
                                const SizedBox(width: 10),
                                ResultStatTile(
                                    progress: _expanded
                                        ? 1.0
                                        : ((t - 2.57) / .68).clamp(0.0, 1.0),
                                    title: 'Vaxt',
                                    icon: const Icon(Icons.timer_rounded),
                                    color: accent.primary,
                                    value: (_) => time),
                              ]);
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
                              progress: t / 3.4,
                              child: TactileButton(
                                label: 'NÖVBƏTİ',
                                fontSize: FeedbackBannerSheet.buttonFontSize,
                                fontWeight:
                                    FeedbackBannerSheet.buttonFontWeight,
                                letterSpacing:
                                    FeedbackBannerSheet.buttonLetterSpacing,
                                onPressed: _handleNext,
                              ),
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
                                          if (!_expanded &&
                                              streak != null &&
                                              streak.streak > 0 &&
                                              streak.practiceDays
                                                  .contains(streak.day))
                                            appear(
                                              2.8,
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 20),
                                                child: Column(children: [
                                                  Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        const AppSvgIcon(
                                                            AppIconAssets
                                                                .streakFlame),
                                                        const SizedBox(
                                                            width: 6),
                                                        Text(
                                                            '${streak.streak} günlük seriya',
                                                            style: theme
                                                                .titleMedium),
                                                      ]),
                                                  const SizedBox(height: 8),
                                                  WeeklyStreakStrip(
                                                      dates:
                                                          streak.practiceDays,
                                                      repairs: {
                                                        ...streak.repairs,
                                                        ...streak.frozenDays
                                                      }),
                                                ]),
                                              ),
                                            ),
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
                                                          fontWeight:
                                                              FontWeight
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
    super.key,
    required this.progress,
    required this.title,
    required this.icon,
    required this.color,
    required this.value,
  });

  final double progress;
  final String title;
  final Widget icon;
  final Color color;
  final String Function(double) value;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final pop = Curves.easeOutBack.transform(p);
    final palette = context.palette;
    final ink = palette.brightness == Brightness.dark
        ? (color.computeLuminance() < 0.14
            ? Color.lerp(color, Colors.white, .52)!
            : color)
        : Color.lerp(color, Colors.black, .38)!;
    return Expanded(
      child: Opacity(
        opacity: (p * 4).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: .55 + .45 * pop,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(3),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: FittedBox(
                    child: Text(
                      title.replaceAll('i', 'İ').toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: AppColors.onAccent(color),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 28,
                        child: Center(
                          child: IconTheme(
                            data: IconThemeData(color: ink, size: 28),
                            child: icon,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value(Curves.easeOut.transform(p)),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 21,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
