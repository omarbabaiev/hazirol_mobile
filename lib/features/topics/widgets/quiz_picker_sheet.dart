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
import 'package:hazirol_mobile/data/models/topic.dart';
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
                                      fontSize: 20,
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
                                fontSize: 15,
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
  late int _selectedIndex = () {
    final next = widget.topic.nextQuiz;
    if (next != null) return widget.topic.quizzes.indexOf(next);
    final idx = widget.topic.quizzes.indexWhere((q) => q.isAccessible);
    return idx >= 0 ? idx : 0;
  }();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = widget.accent;
    final accentInk = accent.inkFor(palette.brightness);
    final isDark = palette.brightness == Brightness.dark;
    final topic = widget.topic;
    final quizzes = topic.quizzes;
    final safeIndex =
        quizzes.isEmpty ? 0 : _selectedIndex.clamp(0, quizzes.length - 1);
    final selectedQuiz = quizzes.isEmpty ? null : quizzes[safeIndex];
    final canStart = selectedQuiz != null && selectedQuiz.isAccessible;
    final passedCount = topic.passedCount;
    final progressValue =
        quizzes.isEmpty ? 0.0 : (passedCount / quizzes.length).clamp(0.0, 1.0);
    final earnedStarsTotal =
        quizzes.fold<int>(0, (sum, q) => sum + q.earnedStars);
    final maxStarsTotal = quizzes.length * 3;
    final allDone = quizzes.isNotEmpty && passedCount >= quizzes.length;
    final textTheme = Theme.of(context).textTheme;
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm + 2,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.borderStrong,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MÖVZU ${topic.ordinal}',
                            style: textTheme.labelLarge?.copyWith(
                              color: accentInk,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            topic.title,
                            style: textTheme.headlineSmall?.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      width: narrow ? 48 : 54,
                      height: narrow ? 48 : 54,
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(
                          accent.primary.withValues(alpha: isDark ? 0.14 : 0.1),
                          palette.canvas,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.primary.withValues(alpha: 0.25),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: HazirolMascot(
                        size: narrow ? 40 : 46,
                        mood: topic.isCompleted || allDone
                            ? MascotMood.proud
                            : MascotMood.reading,
                        accent: accent,
                        showShadowPad: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: palette.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            topic.progressLabel,
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: palette.ink,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppSvgIcon(
                                AppIconAssets.starFilled,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$earnedStarsTotal/$maxStarsTotal',
                                style: textTheme.labelMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.xp
                                      : const Color(0xFF8A5A00),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ChunkyProgressBar(
                        value: progressValue,
                        height: 8,
                        color: allDone ? palette.success : accent.primary,
                        trackColor: palette.border,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: const [
                          _RuleNote(
                            svgAsset: AppIconAssets.xpBolt,
                            label: 'İlk düzgün +10 XP/gün',
                          ),
                          _RuleNote(
                            svgAsset: AppIconAssets.starFilled,
                            label: '50 · 70 · 90%',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'DƏRSLƏR',
                  style: textTheme.labelLarge?.copyWith(
                    color: palette.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < quizzes.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _QuizOptionTile(
                    index: i,
                    quiz: quizzes[i],
                    accent: accent,
                    selected: i == safeIndex,
                    stackTrailing: narrow && largeText,
                    onTap: () {
                      AppHaptics.select();
                      setState(() => _selectedIndex = i);
                    },
                  ),
                ],
                if (quizzes.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: palette.canvas,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: Text(
                      'Bu mövzu üçün hələ dərs əlavə edilməyib.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                if (!canStart &&
                    selectedQuiz?.denyReason != null &&
                    selectedQuiz!.denyReason!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.errorTint,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: palette.error.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const AppSvgIcon(AppIconAssets.nodeLock, size: 16),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            selectedQuiz.denyReason!,
                            style: textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? const Color(0xFFFFB4B4)
                                  : const Color(0xFF9F1D1D),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(
              top: BorderSide(color: palette.border, width: 1.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm + 2,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: TactileButton(
                height: 50,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                label: !canStart && selectedQuiz != null
                    ? 'Hazırkı plana daxil deyil'
                    : (selectedQuiz?.isAttempted == true
                        ? 'Yenidən başla'
                        : 'Testə başla'),
                icon: !canStart && selectedQuiz != null
                    ? null
                    : PhosphorIconsFill.play,
                svgAsset: !canStart && selectedQuiz != null
                    ? AppIconAssets.nodeLock
                    : null,
                backgroundColor: accent.primary,
                shadowColor: accent.shadow,
                onPressed: !canStart
                    ? null
                    : () => Navigator.of(context).pop(selectedQuiz),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RuleNote extends StatelessWidget {
  const _RuleNote({
    required this.svgAsset,
    required this.label,
  });

  final String svgAsset;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(svgAsset, size: 13),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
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
    this.stackTrailing = false,
  });

  final int index;
  final QuizSummary quiz;
  final SubjectAccent accent;
  final bool selected;
  final VoidCallback onTap;
  final bool stackTrailing;

  @override
  State<_QuizOptionTile> createState() => _QuizOptionTileState();
}

class _QuizOptionTileState extends State<_QuizOptionTile> {
  static const double _lip = 4;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final quiz = widget.quiz;
    final selected = widget.selected;
    final locked = !quiz.isAccessible;
    final passed = quiz.earnedStars > 0;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pressOffset = _pressed && !reduce ? _lip : 0.0;
    final bottomLip = _lip - pressOffset;

    final Color bg;
    final Color border;
    final Color lipColor;
    if (locked) {
      bg = palette.surface;
      border = selected ? palette.borderStrong : palette.border;
      lipColor = palette.border;
    } else if (selected) {
      bg = Color.alphaBlend(
        widget.accent.primary.withValues(alpha: isDark ? 0.16 : 0.12),
        palette.surfaceElevated,
      );
      border = widget.accent.primary;
      lipColor = widget.accent.shadow;
    } else if (passed) {
      bg = Color.alphaBlend(
        palette.success.withValues(alpha: isDark ? 0.08 : 0.07),
        palette.canvas,
      );
      border = palette.success.withValues(alpha: 0.55);
      lipColor = palette.successShadow.withValues(alpha: 0.72);
    } else {
      bg = palette.canvas;
      border = palette.borderStrong;
      lipColor = palette.borderStrong;
    }

    final Color badgeBg;
    final Color badgeLip;
    final Widget badgeChild;
    if (locked) {
      badgeBg = palette.border;
      badgeLip = palette.canvas;
      badgeChild = const AppSvgIcon(AppIconAssets.nodeLock, size: 18);
    } else if (passed) {
      badgeBg = palette.success;
      badgeLip = palette.successShadow;
      badgeChild = const Icon(
        Icons.check_rounded,
        size: 24,
        color: Color(0xFF123400),
      );
    } else if (selected) {
      badgeBg = widget.accent.primary;
      badgeLip = widget.accent.shadow;
      badgeChild = Text(
        '${widget.index + 1}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.onAccent(widget.accent.primary),
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
      );
    } else {
      badgeBg = palette.surfaceElevated;
      badgeLip = palette.borderStrong;
      badgeChild = Text(
        '${widget.index + 1}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: palette.ink,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
      );
    }

    final score = quiz.bestScorePercent;
    final (Color scoreBg, Color scoreInk) = switch (quiz.earnedStars) {
      >= 3 => (
          palette.primaryTint,
          isDark ? AppColors.xp : const Color(0xFF8A5A00),
        ),
      >= 1 => (
          palette.successTint,
          isDark ? const Color(0xFF9DF25D) : const Color(0xFF255D03),
        ),
      _ => (
          palette.warningTint,
          isDark ? const Color(0xFFFFB966) : const Color(0xFF843700),
        ),
    };

    final radius = BorderRadius.circular(18);
    final textTheme = Theme.of(context).textTheme;
    final trailing = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StarRatingRow(
          earned: quiz.earnedStars,
          size: 15,
          spacing: 2,
        ),
        if (locked)
          const AppSvgIcon(AppIconAssets.nodeLock, size: 14)
        else if (score != null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: scoreBg,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              '$score%',
              style: textTheme.labelMedium?.copyWith(
                color: scoreInk,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      enabled: !locked,
      selected: selected,
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 75),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(top: pressOffset, bottom: bottomLip),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: Border.all(color: border, width: 2),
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
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: badgeLip,
                      offset: const Offset(0, 2.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: badgeChild,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: locked ? palette.muted : palette.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${quiz.questionCount} sual · ~${quiz.estimatedMinutes} dəq',
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.stackTrailing) ...[
                      const SizedBox(height: 6),
                      trailing,
                    ],
                  ],
                ),
              ),
              if (!widget.stackTrailing) ...[
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarRatingRow(
                      earned: quiz.earnedStars,
                      size: 15,
                      spacing: 2,
                    ),
                    if (locked) ...[
                      const SizedBox(height: 4),
                      const AppSvgIcon(AppIconAssets.nodeLock, size: 14),
                    ] else if (score != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scoreBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '$score%',
                          style: textTheme.labelMedium?.copyWith(
                            color: scoreInk,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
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
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next) return;
    setState(() => _pressed = next);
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
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
          onTapUp: widget.enabled ? (_) => _setPressed(false) : null,
          onTapCancel: widget.enabled ? () => _setPressed(false) : null,
          onTap: widget.enabled
              ? () {
                  AppHaptics.tap();
                  widget.onPressed();
                }
              : null,
        child: SizedBox(
          width: double.infinity,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 65),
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
                        fontSize: 16.5,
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
