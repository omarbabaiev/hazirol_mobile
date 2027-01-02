import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

Route<T> lessonFadeRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, _, __) => builder(context),
      transitionsBuilder: (context, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    );

Future<QuizSummary?> showQuizPickerSheet({
  required BuildContext context,
  required Topic topic,
  required SubjectAccent accent,
  Rect? anchor,
  Future<void> Function(BuildContext dialogContext, QuizSummary quiz)? onLaunch,
}) async {
  final quiz =
      topic.nextQuiz ?? topic.quizzes.where((q) => q.isAccessible).firstOrNull;
  if (anchor != null && quiz != null) {
    final progress = AppScope.maybeOf(context)?.progressRepository;
    final int? xp;
    if (progress is LocalProgressRepository) {
      xp = progress.remainingXp(quiz.id, quiz.questionCount);
    } else {
      xp = quiz.questionCount * 10;
    }
    final media = MediaQuery.of(context);
    final disableAnim = media.disableAnimations;

    final start = await Navigator.of(context, rootNavigator: true).push<bool>(
      PageRouteBuilder<bool>(
        opaque: false,
        barrierDismissible: false,
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        barrierColor: Colors.transparent,
        transitionDuration: Duration(milliseconds: disableAnim ? 0 : 220),
        reverseTransitionDuration:
            Duration(milliseconds: disableAnim ? 0 : 145),
        pageBuilder: (dialogContext, animation, _) => _LessonPreviewDialog(
          topic: topic,
          quiz: quiz,
          accent: accent,
          anchor: anchor,
          xp: xp,
          routeAnimation: animation,
          onLaunch: onLaunch,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
    if (start == true) return quiz;
    if (start == null || !context.mounted) return null;
  }
  return showModalBottomSheet<QuizSummary>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _QuizPickerSheet(
      topic: topic,
      accent: accent,
    ),
  );
}

class _LessonPreviewDialog extends StatefulWidget {
  const _LessonPreviewDialog({
    required this.topic,
    required this.quiz,
    required this.accent,
    required this.anchor,
    required this.xp,
    required this.routeAnimation,
    this.onLaunch,
  });

  final Topic topic;
  final QuizSummary quiz;
  final SubjectAccent accent;
  final Rect anchor;
  final int? xp;
  final Animation<double> routeAnimation;
  final Future<void> Function(BuildContext dialogContext, QuizSummary quiz)?
      onLaunch;

  @override
  State<_LessonPreviewDialog> createState() => _LessonPreviewDialogState();
}

class _LessonPreviewDialogState extends State<_LessonPreviewDialog>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _launch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  bool _buttonPressed = false;
  bool _launching = false;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Sfx.preload(const [
      Sfx.lessonPopoverClose,
      Sfx.lessonButtonDown,
      Sfx.lessonLaunch,
    ]);
    Sfx.lessonPopoverOpen.play();
    Sfx.lessonPopoverLoop.playLoop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_launching && !_dismissing && mounted) {
        Sfx.lessonPopoverLoop.playLoop();
      }
    } else {
      Sfx.lessonPopoverLoop.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Sfx.lessonPopoverLoop.stop();
    _launch.dispose();
    super.dispose();
  }

  void _dismiss(bool? result, {bool playCloseSound = false}) {
    if (_launching || _dismissing) return;
    _dismissing = true;
    Sfx.lessonPopoverLoop.stop();
    if (playCloseSound) Sfx.lessonPopoverClose.play();
    Navigator.of(context).pop(result);
  }

  Future<void> _handleStart() async {
    if (_launching || _dismissing) return;
    Sfx.lessonPopoverLoop.stop();

    final energy = AppScope.maybeOf(context)?.energy;
    if (energy != null) {
      energy.sync();
      if (!energy.state.hasEnergy) {
        _dismissing = true;
        Sfx.uiButtonTap.play();
        Navigator.of(context).pop(true);
        return;
      }
    }

    setState(() {
      _launching = true;
      _buttonPressed = false;
    });
    AppHaptics.success();
    Sfx.lessonLaunch.play();

    if (MediaQuery.disableAnimationsOf(context)) {
      _launch.value = 1.0;
    } else {
      try {
        await _launch.forward().orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (!mounted) return;
    final launcher = widget.onLaunch;
    if (launcher != null) {
      await launcher(context, widget.quiz);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final anchor = widget.anchor;
    final accent = widget.accent;
    final topic = widget.topic;
    final quiz = widget.quiz;
    final xp = widget.xp;

    final above = anchor.top - media.padding.top;
    final below = media.size.height - media.padding.bottom - anchor.bottom;
    final flip = below < 220 && above > below;
    final width = math.min(media.size.width - 48, 480.0);
    final x = (anchor.center.dx - media.size.width / 2)
        .clamp(20 - width / 2, width / 2 - 20);
    final popoverFg = AppColors.onAccent(accent.primary);
    const gap = 15.0;
    final room = (flip ? above : below) - gap - 12;
    final centered = media.textScaler.scale(16) > 20 || room < 170;
    final pivotX = (x / (width / 2)).clamp(-0.92, 0.92);
    final pivot = centered
        ? Alignment.center
        : Alignment(pivotX, flip ? 1.0 : -1.0);

    final actionBase = quiz.isAttempted ? 'YENİDƏN BAŞLA' : 'BAŞLA';
    final startLabel =
        xp != null && xp > 0 ? '$actionBase: +$xp XP' : actionBase;

    Widget buildCard(double launchProgress) {
      final headerOpacity = (1.0 - launchProgress / 0.24).clamp(0.0, 1.0);
      final radius = 18.0 * (1.0 - launchProgress).clamp(0.0, 1.0);
      return Material(
        key: const Key('lesson_preview'),
        color: accent.primary,
        borderRadius: BorderRadius.circular(radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: Opacity(
                  opacity: headerOpacity,
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                topic.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: popoverFg,
                                      fontWeight: FontWeight.w800,
                                      fontSize: AppFontSize.lg,
                                      height: 1.2,
                                      letterSpacing: -0.2,
                                    ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Bütün testlər',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              icon: Icon(
                                Icons.format_list_bulleted_rounded,
                                color: popoverFg,
                                size: 22,
                              ),
                              onPressed:
                                  _launching ? null : () => _dismiss(false),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Test ${topic.quizzes.indexOf(quiz) + 1}/${topic.quizzes.length}  ·  ${quiz.title}',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: popoverFg.withValues(alpha: 0.92),
                                fontSize: AppFontSize.md,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _LessonShine(
                pressed: _buttonPressed,
                lipHeight: 5,
                child: _DuoPreviewButton(
                  label: startLabel,
                  accent: accent,
                  enabled: !_launching,
                  onPressDown: () {
                    AppHaptics.light();
                    Sfx.lessonButtonDown.play();
                  },
                  onPressChanged: (pressed) {
                    if (_launching) return;
                    if (_buttonPressed != pressed) {
                      setState(() => _buttonPressed = pressed);
                    }
                  },
                  onPressed: _handleStart,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_launching) {
          _dismiss(null, playCloseSound: true);
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.routeAnimation, _launch]),
        builder: (context, _) {
          final p = _launch.value;
          final routeValue = widget.routeAnimation.value;
          final isReverse =
              widget.routeAnimation.status == AnimationStatus.reverse;

          final double popScale;
          final double popOpacity;
          if (_launching) {
            popScale = 1.0;
            popOpacity = 1.0;
          } else if (isReverse) {
            final t = Curves.easeInCubic.transform(routeValue);
            popScale = 0.36 + 0.64 * t;
            popOpacity = (routeValue / 0.75).clamp(0.0, 1.0);
          } else {
            final t = Curves.easeOutBack.transform(routeValue);
            popScale = 0.42 + 0.58 * t;
            popOpacity = (routeValue / 0.32).clamp(0.0, 1.0);
          }

          final zoomT = Curves.easeInQuad
              .transform(((p - 0.02) / 0.80).clamp(0.0, 1.0));
          final targetScale = math.max(4.6, media.size.height / 150.0);
          final launchScale = 1.0 + (targetScale - 1.0) * zoomT;
          final estimatedCenterY =
              flip ? anchor.top - gap - 105.0 : anchor.bottom + gap + 105.0;
          final centerShiftY =
              centered ? 0.0 : (media.size.height / 2 - estimatedCenterY);
          final cardFade = 1.0 -
              Curves.easeIn.transform(((p - 0.44) / 0.48).clamp(0.0, 1.0));
          final backdropOpacity = Curves.easeInOut
              .transform(((p - 0.14) / 0.56).clamp(0.0, 1.0));
          final arrowOpacity = (1.0 - p / 0.20).clamp(0.0, 1.0);

          final cardWithArrow = Stack(
            clipBehavior: Clip.none,
            children: [
              if (!centered)
                Positioned(
                  left: width / 2 + x - 9,
                  top: flip ? null : -6,
                  bottom: flip ? -6 : null,
                  child: Opacity(
                    opacity: arrowOpacity,
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        color: accent.primary,
                      ),
                    ),
                  ),
                ),
              buildCard(p),
              if (p > 0 && p < 0.88)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _LaunchSparklesPainter(p),
                    ),
                  ),
                ),
            ],
          );

          final animatedPopover = Opacity(
            opacity: (popOpacity * cardFade).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, centerShiftY * zoomT),
              child: Transform.scale(
                alignment: _launching ? Alignment.center : pivot,
                scale: popScale * launchScale,
                child: cardWithArrow,
              ),
            ),
          );

          final barrierScrim = centered
              ? Colors.black54.withValues(alpha: 0.54 * routeValue)
              : Colors.transparent;

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _launching
                      ? null
                      : () => _dismiss(null, playCloseSound: true),
                  child: ColoredBox(color: barrierScrim),
                ),
              ),
              if (backdropOpacity > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: palette.canvas.withValues(alpha: backdropOpacity),
                    ),
                  ),
                ),
              if (centered)
                SafeArea(
                  minimum: const EdgeInsets.all(AppSpacing.lg),
                  child: Center(
                    child: SizedBox(width: width, child: animatedPopover),
                  ),
                )
              else
                Positioned(
                  left: (media.size.width - width) / 2,
                  width: width,
                  top: flip ? null : anchor.bottom + gap,
                  bottom: flip ? media.size.height - anchor.top + gap : null,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: room),
                    child: animatedPopover,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LaunchSparklesPainter extends CustomPainter {
  const _LaunchSparklesPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final fade =
        math.sin(math.pi * (progress / 0.85).clamp(0.0, 1.0)).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.92 * fade);
    const specs = [
      (0.14, 0.82, -16.0, 14.0, 7.5),
      (0.28, 0.56, -12.0, -18.0, 6.0),
      (0.46, 0.94, 4.0, 18.0, 8.5),
      (0.64, 0.44, 10.0, -22.0, 9.0),
      (0.76, 0.84, 16.0, 12.0, 7.0),
      (0.88, 0.62, 20.0, -12.0, 8.0),
      (0.36, 0.34, -8.0, -26.0, 5.5),
      (0.82, 0.32, 14.0, -24.0, 6.5),
    ];
    final drift = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    for (final (fx, fy, dx, dy, maxR) in specs) {
      final center = Offset(
        size.width * fx + dx * drift,
        size.height * fy + dy * drift,
      );
      final r = maxR * (0.45 + 0.55 * fade);
      final star = Path()..moveTo(0, -r);
      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2;
        star.quadraticBezierTo(0, 0, r * math.cos(angle), r * math.sin(angle));
      }
      canvas.drawPath(star.shift(center), paint);
    }
  }

  @override
  bool shouldRepaint(_LaunchSparklesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _QuizPickerSheet extends StatefulWidget {
  const _QuizPickerSheet({
    required this.topic,
    required this.accent,
  });

  final Topic topic;
  final SubjectAccent accent;

  @override
  State<_QuizPickerSheet> createState() => _QuizPickerSheetState();
}

class _QuizPickerSheetState extends State<_QuizPickerSheet> {
  late QuizSummary? _selected = widget.topic.nextQuiz ??
      widget.topic.quizzes.where((quiz) => quiz.isAccessible).firstOrNull ??
      widget.topic.quizzes.firstOrNull;
  bool _showRules = false;

  void _select(QuizSummary quiz) {
    if (quiz == _selected) return;
    AppHaptics.select();
    Sfx.uiOptionSelect.play();
    setState(() => _selected = quiz);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topic = widget.topic;
    final accent = widget.accent;
    final selected = _selected;
    final locked = selected != null && !selected.isAccessible;
    final retry = selected?.isAttempted ?? false;
    final text = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopicHeader(topic: topic, accent: accent),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (selected == null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.md),
                          child: Text(
                            'Bu mövzu üçün hələ dərs əlavə edilməyib.',
                            textAlign: TextAlign.center,
                            style:
                                text.bodyLarge?.copyWith(color: palette.muted),
                          ),
                        )
                      else ...[
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          children: [
                            Text('Dərslər',
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                )),
                            Semantics(
                              expanded: _showRules,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor:
                                      accent.inkFor(palette.brightness),
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: () {
                                  AppHaptics.select();
                                  setState(() => _showRules = !_showRules);
                                },
                                icon: PhosphorIcon(
                                  _showRules
                                      ? PhosphorIconsBold.caretUp
                                      : PhosphorIconsBold.info,
                                  size: 18,
                                  color: accent.inkFor(palette.brightness),
                                ),
                                label: const Text('XP və ulduzlar'),
                              ),
                            ),
                          ],
                        ),
                        AnimatedSize(
                          alignment: Alignment.topCenter,
                          curve: Curves.easeOutCubic,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          child: _showRules
                              ? const _LessonRules()
                              : const SizedBox.shrink(),
                        ),
                        for (final (index, quiz) in topic.quizzes.indexed) ...[
                          SizedBox(
                              height:
                                  index == 0 ? AppSpacing.xs : AppSpacing.md),
                          _QuizOptionTile(
                            index: index,
                            quiz: quiz,
                            accent: accent,
                            selected: selected == quiz,
                            onTap: () => _select(quiz),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Divider(color: palette.border, thickness: 2, height: 2),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: TactileButton(
            label: selected == null
                ? 'Bağla'
                : locked
                    ? 'Hazırkı plana daxil deyil'
                    : retry
                        ? 'Yenidən başla'
                        : 'Testə başla',
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
            icon: selected == null || locked
                ? null
                : retry
                    ? PhosphorIconsBold.arrowCounterClockwise
                    : PhosphorIconsFill.play,
            svgAsset: locked ? AppIconAssets.nodeLock : null,
            backgroundColor: accent.primary,
            shadowColor: accent.shadow,
            onPressed: locked
                ? null
                : () {
                    if (ModalRoute.isCurrentOf(context) == true) {
                      Navigator.of(context).pop(selected);
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _TopicHeader extends StatelessWidget {
  const _TopicHeader({required this.topic, required this.accent});

  MascotMood _greeting(BuildContext context) {
    final deps = AppScope.maybeOf(context);
    final user = deps?.authRepository.currentUser;
    if (deps == null || user == null) return MascotMood.reading;
    final wallet = deps.rewards.state;
    final recent = wallet.practiceDays;
    final mood = MascotMood.studyGreeting(
      hour: BakuClock.now().hour,
      returningAfterBreak: recent.isNotEmpty &&
          !recent.contains(wallet.day) &&
          !recent.contains(wallet.day - 1),
      goalReached: deps.progressRepository.getDailySolvedCount() >=
          wallet.goalFor(user.dailyGoalQuestions),
    );
    return mood == MascotMood.happy ? MascotMood.reading : mood;
  }

  final Topic topic;
  final SubjectAccent accent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ink = AppColors.onAccent(accent.primary);
    final count = topic.quizzes.length;
    final passed = topic.passedCount;
    final complete = count > 0 && passed == count;
    final mood = complete ? MascotMood.proud : _greeting(context);
    final stars = topic.quizzes.fold<int>(0, (sum, q) => sum + q.earnedStars);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    final size = largeText
        ? 52.0
        : MediaQuery.sizeOf(context).width < 360
            ? 68.0
            : 92.0;
    final title = Semantics(
      header: true,
      child: Text(
        topic.title,
        style: text.headlineSmall?.copyWith(
          color: ink,
          fontSize: AppFontSize.xl,
          height: 1.12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: accent.primary,
        border: Border(bottom: BorderSide(color: accent.shadow, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MÖVZU ${topic.ordinal}',
                      style: text.labelLarge?.copyWith(
                        color: ink,
                        fontSize: AppFontSize.sm,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    if (!largeText) ...[
                      const SizedBox(height: AppSpacing.xs),
                      title,
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox.square(
                    dimension: size,
                    child: HazirolMascot(
                      size: size,
                      showShadowPad: false,
                      mood: mood,
                    ),
                  ),
                  const Positioned(
                    top: 0,
                    left: -6,
                    child: PhosphorIcon(PhosphorIconsFill.starFour,
                        size: 16, color: Colors.white),
                  ),
                  const Positioned(
                    right: -3,
                    top: 24,
                    child: PhosphorIcon(PhosphorIconsFill.starFour,
                        size: 11, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
          if (largeText) title,
          if (count > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  topic.progressLabel,
                  style: text.labelLarge
                      ?.copyWith(color: ink, fontWeight: FontWeight.w600),
                ),
                Semantics(
                  label: '$stars/${count * 3} ulduz',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppSvgIcon(AppIconAssets.starFilled, size: 20),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          '$stars/${count * 3}',
                          style: text.titleMedium?.copyWith(
                              color: ink, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ChunkyProgressBar(
              value: passed / count,
              height: 13,
              color: ink,
              trackColor: ink == Colors.white
                  ? accent.shadow
                  : Colors.white.withValues(alpha: 0.42),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonRules extends StatelessWidget {
  const _LessonRules();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.palette.canvas,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppSvgIcon(AppIconAssets.xpBolt, size: 24),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Hər sualı gün ərzində ilk dəfə düzgün cavablandıranda 10 XP qazanırsan.',
                  style: text.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (index, score) in [50, 70, 90].indexed)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarRatingRow(earned: index + 1, size: 16, spacing: 1),
                    const SizedBox(height: AppSpacing.xs),
                    Text('$score%', style: text.labelLarge),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuizOptionTile extends StatefulWidget {
  const _QuizOptionTile({
    required this.index,
    required this.quiz,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final QuizSummary quiz;
  final SubjectAccent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_QuizOptionTile> createState() => _QuizOptionTileState();
}

class _QuizOptionTileState extends State<_QuizOptionTile> {
  static const _lip = 4.0;
  late final TactilePressController _press;
  bool _pressed = false;
  bool _focused = false;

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
    final text = Theme.of(context).textTheme;
    final quiz = widget.quiz;
    final locked = !quiz.isAccessible;
    final passed = quiz.earnedStars > 0;
    final active = widget.selected && !locked;
    final accent = widget.accent;
    final highlight = accent.inkFor(palette.brightness);
    final edge = active
        ? Color.lerp(accent.primary, highlight, .4)!
        : widget.selected
            ? palette.muted
            : palette.borderStrong;
    final face = active
        ? Color.alphaBlend(
            accent.primary.withValues(alpha: .16), palette.surface)
        : palette.surface;
    final muted =
        active ? Color.lerp(palette.muted, palette.ink, .30)! : palette.muted;
    final lip = _pressed ? 0.0 : _lip;
    final score = quiz.bestScorePercent;
    final result = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StarRatingRow(
          earned: quiz.earnedStars,
          size: 19,
          spacing: 1,
          emptyColor:
              active ? Color.lerp(face, highlight, .38) : palette.borderStrong,
        ),
        if (score != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$score%',
            style: text.labelLarge?.copyWith(
              color: passed ? palette.success : palette.questionInk,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ],
    );

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: widget.selected,
      hint: locked ? 'Kilidlidir. Səbəbini göstər' : null,
      child: FocusableActionDetector(
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: TactilePressListener(
          controller: _press,
          enabled: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: _press.cancel,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: TactilePressController.animationDuration(
                pressed: _pressed,
                reduceMotion: MediaQuery.disableAnimationsOf(context),
              ),
              curve: Curves.easeOut,
            margin: EdgeInsets.only(top: _lip - lip, bottom: lip),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border:
                  Border.all(color: _focused ? palette.ink : edge, width: 2),
              boxShadow: [
                BoxShadow(
                    color: active ? accent.shadow : edge,
                    offset: Offset(0, lip)),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stack = constraints.maxWidth < 290 ||
                    MediaQuery.textScalerOf(context).scale(16) > 20;
                return Row(
                  children: [
                    _LessonNode(
                      number: widget.index + 1,
                      locked: locked,
                      passed: passed,
                      accent: active ? accent : null,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quiz.title,
                            style: text.titleMedium?.copyWith(
                              color: locked ? muted : palette.ink,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${quiz.questionCount} sual · ~${quiz.estimatedMinutes}\u00a0dəq',
                            style: text.bodyMedium?.copyWith(
                              color: muted,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                          ),
                          if (stack) ...[
                            const SizedBox(height: AppSpacing.sm),
                            result,
                          ],
                          if (locked &&
                              widget.selected &&
                              (quiz.denyReason?.trim().isNotEmpty ??
                                  false)) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Semantics(
                              liveRegion: true,
                              child: Text(quiz.denyReason!,
                                  style: text.bodyMedium),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!stack) ...[
                      const SizedBox(width: AppSpacing.sm),
                      result,
                    ],
                  ],
                );
              },
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _LessonNode extends StatelessWidget {
  const _LessonNode({
    required this.number,
    required this.locked,
    required this.passed,
    required this.accent,
  });

  final int number;
  final bool locked;
  final bool passed;
  final SubjectAccent? accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final done = passed && !locked;
    final face =
        done ? palette.success : accent?.primary ?? palette.borderStrong;
    final lip = done ? palette.successShadow : accent?.shadow ?? palette.border;

    return Container(
      width: 48,
      height: 40,
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: [BoxShadow(color: lip, offset: const Offset(0, 5))],
      ),
      child: CustomPaint(
        painter: const PathNodeGlossPainter(),
        child: Center(
          child: locked
              ? const AppSvgIcon(AppIconAssets.nodeLock, size: 22)
              : done
                  ? const AppSvgIcon(AppIconAssets.nodeCheck, size: 22)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$number',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.onAccent(face),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
        ),
      ),
    );
  }
}

class _DuoPreviewButton extends StatefulWidget {
  const _DuoPreviewButton({
    required this.label,
    required this.accent,
    required this.enabled,
    required this.onPressDown,
    required this.onPressChanged,
    required this.onPressed,
  });

  final String label;
  final SubjectAccent accent;
  final bool enabled;
  final VoidCallback onPressDown;
  final ValueChanged<bool> onPressChanged;
  final VoidCallback onPressed;

  @override
  State<_DuoPreviewButton> createState() => _DuoPreviewButtonState();
}

class _DuoPreviewButtonState extends State<_DuoPreviewButton> {
  static const double _lip = 5;
  late final TactilePressController _press;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant _DuoPreviewButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _press.cancel();
    }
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
    widget.onPressChanged(next);
    if (next) widget.onPressDown();
  }

  @override
  Widget build(BuildContext context) {
    final depressed = _pressed || !widget.enabled;
    final topOffset = depressed ? _lip : 0.0;
    final bottomLip = depressed ? 0.0 : _lip;
    final faceColor = depressed
        ? Color.lerp(widget.accent.primary, Colors.white, 0.30)!
        : Color.lerp(Colors.white, widget.accent.primary, 0.13)!;
    final lipColor = Color.lerp(Colors.white, widget.accent.primary, 0.36)!;
    final inkColor = widget.accent.inkFor(Brightness.light);

    return Semantics(
      button: true,
      enabled: widget.enabled,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (widget.enabled) {
                AppHaptics.tap();
                widget.onPressed();
              }
              return null;
            },
          ),
        },
        child: TactilePressListener(
          controller: _press,
          enabled: widget.enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: widget.enabled ? _press.cancel : null,
            onTap: widget.enabled
                ? () {
                    AppHaptics.tap();
                    widget.onPressed();
                  }
                : null,
          child: SizedBox(
            width: double.infinity,
            child: AnimatedContainer(
              duration: TactilePressController.animationDuration(
                pressed: _pressed,
                reduceMotion: MediaQuery.disableAnimationsOf(context),
              ),
              curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 52),
            margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: faceColor,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: bottomLip > 0
                  ? [
                      BoxShadow(
                        color: lipColor,
                        offset: Offset(0, bottomLip),
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: inkColor,
                        fontSize: AppFontSize.md,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.85,
                      ),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
      ),
    );
  }
}

class _LessonShine extends StatefulWidget {
  const _LessonShine({
    required this.child,
    this.pressed = false,
    this.lipHeight = 4,
  });
  final Widget child;
  final bool pressed;
  final double lipHeight;

  @override
  State<_LessonShine> createState() => _LessonShineState();
}

class _LessonShineState extends State<_LessonShine>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 680));
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _sweep.reset();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _sweep.forward();
      _timer = Timer.periodic(
          const Duration(seconds: 2), (_) => _sweep.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        Positioned.fill(
            top: widget.pressed ? widget.lipHeight : 0,
            bottom: widget.pressed ? 0 : widget.lipHeight,
            child: IgnorePointer(
                child: CustomPaint(painter: _ShinePainter(_sweep)))),
      ]);
}

class _ShinePainter extends CustomPainter {
  _ShinePainter(this.sweep) : super(repaint: sweep);
  final Animation<double> sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final face = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(AppRadius.md));
    canvas.save();
    canvas.clipRRect(face);
    canvas.translate((size.width + 150) * sweep.value - 100, 0);
    canvas.skew(-0.55, 0);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.50);
    canvas.drawRect(Rect.fromLTWH(0, 0, 64, size.height), paint);
    canvas.drawRect(Rect.fromLTWH(80, 0, 16, size.height), paint);
    canvas.restore();
    paint
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(face.deflate(1), paint);
    paint.style = PaintingStyle.fill;
    final radius = 5 + 4 * math.sin(math.pi * sweep.value);
    for (final center in [
      Offset(size.width * .22, 0),
      Offset(size.width * .77, size.height)
    ]) {
      final star = Path()..moveTo(0, -radius);
      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2;
        star.quadraticBezierTo(
            0, 0, radius * math.cos(angle), radius * math.sin(angle));
      }
      canvas.drawPath(star.shift(center), paint);
    }
  }

  @override
  bool shouldRepaint(_ShinePainter oldDelegate) => sweep != oldDelegate.sweep;
}
