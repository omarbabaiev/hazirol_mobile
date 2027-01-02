import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/features/topics/widgets/duo_path_decor.dart';

/// Duolingo-inspired 3D tactile oval path node with specular sheen,
/// in-progress arc, active halo ring, bouncing "BAŞLA" callout, optional
/// side İzi mascot, and inline locked tooltip popover.
class TopicPathNode extends StatefulWidget {
  const TopicPathNode({
    super.key,
    required this.topic,
    required this.index,
    required this.accent,
    required this.isActive,
    required this.isLocked,
    required this.showLockedTooltip,
    this.lockedMessage,
    this.showConnectorAbove = false,
    this.showSideMascot = false,
    this.showStartCallout,
    this.curveStep,
    this.puckAnchorKey,
    this.guideOrigin,
    this.mascotMood,
    this.muteSideMascot,
    required this.onTap,
  });

  final Topic topic;
  final int index;
  final SubjectAccent accent;
  final bool isActive;
  final bool isLocked;
  final String? lockedMessage;
  final bool showLockedTooltip;
  final bool showConnectorAbove;
  final bool showSideMascot;

  /// Overrides whether the floating "BAŞLA" callout is shown above [isActive].
  /// Useful on the multi-unit home path where multiple units may have an open
  /// entry topic, while only the primary recommended topic displays "BAŞLA".
  final bool? showStartCallout;

  /// Step index along the unit's S-curve (counts chests too for continuous wave).
  final int? curveStep;

  /// Optional key placed on the 3D puck container for scroll-visibility tracking.
  final Key? puckAnchorKey;
  final GlobalKey? guideOrigin;

  /// Optional mood override for the side İzi mascot.
  final MascotMood? mascotMood;

  /// Optional override to mute/desaturate the side mascot. Defaults to [isLocked].
  final bool? muteSideMascot;

  final ValueChanged<Rect> onTap;

  @override
  State<TopicPathNode> createState() => _TopicPathNodeState();
}

class _TopicPathNodeState extends State<TopicPathNode> {
  static const double _lip = 7;
  late final TactilePressController _press;
  bool _pressed = false;
  final _puck = GlobalKey();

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

  double get _horizontalAlignment =>
      duoCurveAlignment(widget.curveStep ?? widget.index);

  bool get _hasActiveCallout =>
      !widget.topic.isCompleted &&
      !widget.isLocked &&
      (widget.showStartCallout ?? widget.isActive);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final topic = widget.topic;
    final isCompleted = topic.isCompleted;
    final isHighlighted = isCompleted || widget.isActive;
    final showRing = !widget.isLocked &&
        topic.quizzes.isNotEmpty &&
        (widget.isActive || isCompleted || topic.passedCount > 0);
    final passedCount = isCompleted && topic.passedCount == 0
        ? topic.quizzes.length
        : topic.passedCount;
    final ringLitColor = isDark
        ? Color.lerp(
            widget.accent.primary,
            widget.accent.darkInk ?? Colors.white,
            0.35,
          )!
        : widget.accent.primary;
    final ringGlowColor = (isDark
            ? (widget.accent.darkInk ?? widget.accent.primary)
            : widget.accent.primary)
        .withValues(alpha: isDark ? 0.55 : 0.30);

    final nodeColor = isHighlighted
        ? widget.accent.primary
        : (widget.isLocked
            ? (isDark ? const Color(0xFF33434B) : const Color(0xFFE5E7EB))
            : palette.surfaceElevated);
    final lipColor = isHighlighted
        ? widget.accent.shadow
        : (widget.isLocked
            ? (isDark ? const Color(0xFF222E35) : const Color(0xFFCBD5E1))
            : palette.borderStrong);
    final iconColor = isHighlighted
        ? AppColors.onAccent(widget.accent.primary)
        : (widget.isLocked
            ? (isDark ? const Color(0xFF8AA0AC) : const Color(0xFF64748B))
            : palette.muted);

    final topOffset = _pressed ? 5.0 : 0.0;
    final bottomLip = _pressed ? 2.0 : _lip;

    return Column(
      children: [
        if (widget.showConnectorAbove) const SizedBox(height: AppSpacing.md),
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if ((widget.showSideMascot || _hasActiveCallout) &&
                MediaQuery.textScalerOf(context).scale(16) <= 20)
              DuoSideMascot(
                guide: _hasActiveCallout,
                guideOrigin: widget.guideOrigin,
                earnedStars: topic.earnedStars,
                mood: widget.mascotMood ??
                    (widget.isLocked
                        ? MascotMood.sleeping
                        : isCompleted
                            ? MascotMood.proud
                            : widget.index % 4 == 1
                                ? MascotMood.happy
                                : MascotMood.reading),
                accent: widget.accent,
                pathAlignment: _horizontalAlignment,
                muted: widget.muteSideMascot ?? widget.isLocked,
              ),
            Align(
              alignment: Alignment(_horizontalAlignment, 0),
              child: Semantics(
                button: true,
                label: widget.isLocked ? 'Kilidli' : null,
                child: FocusableActionDetector(
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        AppHaptics.light();
                        final box = _puck.currentContext?.findRenderObject()
                            as RenderBox?;
                        if (box == null) return null;
                        final overlay = Overlay.of(context, rootOverlay: true)
                            .context
                            .findRenderObject();
                        widget.onTap(MatrixUtils.transformRect(
                            box.getTransformTo(overlay),
                            Offset.zero & box.size));
                        return null;
                      },
                    ),
                  },
                  child: TactilePressListener(
                    controller: _press,
                    enabled: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) {
                        if (!widget.isLocked) {
                          Sfx.lessonButtonDown.play();
                        }
                      },
                      onTapCancel: _press.cancel,
                      onTap: () {
                        AppHaptics.light();
                        final box = _puck.currentContext!.findRenderObject()!
                            as RenderBox;
                        // The dialog and the path share the root overlay's coordinates.
                        final overlay = Overlay.of(context, rootOverlay: true)
                            .context
                            .findRenderObject();
                        widget.onTap(MatrixUtils.transformRect(
                            box.getTransformTo(overlay), Offset.zero & box.size));
                      },
                    child: SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(16) > 20
                          ? double.infinity
                          : DuoSideMascot.topicLabelWidth,
                      child: Column(
                        children: [
                          if (_hasActiveCallout)
                            Visibility(
                              visible: ModalRoute.isCurrentOf(context) ?? true,
                              maintainSize: true,
                              maintainAnimation: true,
                              maintainState: true,
                              child: _StartCallout(accent: widget.accent),
                            ),
                          Container(
                            key: widget.puckAnchorKey,
                            padding: EdgeInsets.all(showRing ? 9 : 0),
                            child: CustomPaint(
                              key: _puck,
                              painter: showRing
                                  ? TopicProgressRingPainter(
                                      passed: passedCount,
                                      total: topic.quizzes.length,
                                      color: ringLitColor,
                                      glowColor: ringGlowColor,
                                      trackColor: palette.borderStrong,
                                    )
                                  : null,
                              child: AnimatedContainer(
                                duration:
                                    TactilePressController.animationDuration(
                                  pressed: _pressed,
                                  reduceMotion:
                                      MediaQuery.disableAnimationsOf(context),
                                ),
                                curve: Curves.easeOut,
                                width: 78,
                                height: 64,
                                margin: EdgeInsets.only(
                                  top: topOffset,
                                  bottom: bottomLip,
                                ),
                                decoration: BoxDecoration(
                                  color: nodeColor,
                                  borderRadius: BorderRadius.circular(36),
                                  border: !isHighlighted && !widget.isLocked
                                      ? Border.all(
                                          color: palette.borderStrong,
                                          width: 2,
                                        )
                                      : null,
                                  boxShadow: [
                                    BoxShadow(
                                      color: lipColor,
                                      offset: Offset(0, bottomLip),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(36),
                                  child: CustomPaint(
                                    painter: isHighlighted
                                        ? const PathNodeGlossPainter()
                                        : null,
                                    child: Center(
                                      child: _buildNodeIcon(
                                        isCompleted: isCompleted,
                                        isHighlighted: isHighlighted,
                                        iconColor: iconColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (!widget.isLocked &&
                              (topic.earnedStars > 0 ||
                                  topic.isCompleted ||
                                  topic.bestScorePercent != null)) ...[
                            StarRatingRow(
                              earned: topic.earnedStars,
                              size: 13,
                              spacing: 3,
                            ),
                            const SizedBox(height: 3),
                          ],
                          Text(
                            topic.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: AppFontSize.sm,
                                  height: 1.2,
                                  fontWeight: isHighlighted
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: widget.isLocked
                                      ? palette.muted
                                      : palette.ink,
                                ),
                          ),
                          if (topic.bestScorePercent != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              topic.quizzes.length > 1
                                  ? topic.progressLabel
                                  : 'Ən yaxşı: ${topic.bestScorePercent}%',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: widget.accent
                                        .inkFor(palette.brightness),
                                    fontSize: AppFontSize.xs,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          child: widget.showLockedTooltip
              ? _LockedTooltipPopover(
                  key: ValueKey('locked_${topic.id}'),
                  title: topic.title,
                  message: widget.lockedMessage,
                  alignmentX: _horizontalAlignment,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildNodeIcon({
    required bool isCompleted,
    required bool isHighlighted,
    required Color iconColor,
  }) {
    if (isCompleted) {
      return const AppSvgIcon(AppIconAssets.nodeCheck, size: 30);
    }

    if (widget.isLocked) {
      return AppSvgIcon(AppIconAssets.nodeLock, size: 28, color: iconColor);
    }
    final slot = widget.index % 3;
    if (!widget.isActive && slot == 1) {
      return _DumbbellGlyph(
        color: isHighlighted ? Colors.white : iconColor,
      );
    }
    if (!widget.isActive && slot == 2) {
      return AppSvgIcon(
        AppIconAssets.nodeBook,
        size: 27,
        color: isHighlighted ? Colors.white : iconColor,
      );
    }
    return AppSvgIcon(
      AppIconAssets.nodeStar,
      size: 30,
      color: isHighlighted ? null : iconColor,
    );
  }
}

class _DumbbellGlyph extends StatelessWidget {
  const _DumbbellGlyph({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(
        painter: _DumbbellPainter(color),
      ),
    );
  }
}

class _DumbbellPainter extends CustomPainter {
  const _DumbbellPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 4);

    // Center bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 18, height: 5.2),
        const Radius.circular(2.6),
      ),
      paint,
    );

    // Inner and outer rounded plates on both ends
    for (final dir in [-1.0, 1.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(dir * 7.8, 0), width: 5.4, height: 16.5),
          const Radius.circular(2.7),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(dir * 12.2, 0), width: 4.0, height: 10.5),
          const Radius.circular(2.0),
        ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DumbbellPainter oldDelegate) =>
      oldDelegate.color != color;
}

class TopicProgressRingPainter extends CustomPainter {
  const TopicProgressRingPainter({
    required this.passed,
    required this.total,
    required this.color,
    required this.glowColor,
    required this.trackColor,
  });

  final int passed;
  final int total;
  final Color color;
  final Color glowColor;
  final Color trackColor;

  int get segmentCount => total < 0 ? 0 : total;
  int get litCount => passed.clamp(0, segmentCount);

  void _drawSegment(
    Canvas canvas,
    Rect rect,
    int index,
    int count,
    double step,
    double gap,
    double sweep,
    Paint paint,
  ) {
    if (count == 1) {
      canvas.drawOval(rect, paint);
      return;
    }
    final start = -math.pi / 2 + step * index + gap / 2;
    canvas.drawArc(rect, start, sweep, false, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = segmentCount;
    if (count == 0) return;

    final rect = (Offset.zero & size).inflate(5);
    final lit = litCount;
    final step = 2 * math.pi / count;
    final gap = count == 1 ? 0.0 : math.min(0.24, step * 0.48);
    final averageRadius = (rect.width + rect.height) / 4;
    final strokeWidth = count == 1
        ? 7.0
        : math.min(7.0, math.max(2.5, averageRadius * gap - 2.2));
    final sweep = step - gap;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3
      ..strokeCap = StrokeCap.round
      ..color = glowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);

    final litPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;

    for (var i = lit; i < count; i++) {
      _drawSegment(canvas, rect, i, count, step, gap, sweep, trackPaint);
    }
    for (var i = 0; i < lit; i++) {
      _drawSegment(canvas, rect, i, count, step, gap, sweep, glowPaint);
      _drawSegment(canvas, rect, i, count, step, gap, sweep, litPaint);
    }
  }

  @override
  bool shouldRepaint(TopicProgressRingPainter oldDelegate) =>
      oldDelegate.passed != passed ||
      oldDelegate.total != total ||
      oldDelegate.color != color ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.trackColor != trackColor;
}

class _StartCallout extends StatefulWidget {
  const _StartCallout({required this.accent});

  final SubjectAccent accent;

  @override
  State<_StartCallout> createState() => _StartCalloutState();
}

class _StartCalloutState extends State<_StartCallout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;
  late final Animation<double> _offsetY;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _offsetY = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -4), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -4, end: 0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0, end: -3), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -3, end: 0), weight: 25),
    ]).animate(CurvedAnimation(parent: _bounce, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) &&
        !_bounce.isAnimating &&
        _bounce.status == AnimationStatus.dismissed) {
      _bounce.forward();
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedBuilder(
      animation: _offsetY,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _offsetY.value),
        child: child,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: palette.borderStrong,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.border,
                  offset: const Offset(0, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              'BAŞLA',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppFontSize.xs,
                    fontWeight: FontWeight.w700,
                    color: widget.accent.inkFor(palette.brightness),
                    letterSpacing: 0.7,
                  ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: Transform.rotate(
              angle: 0.785,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(
                    right: BorderSide(color: palette.borderStrong, width: 1.5),
                    bottom: BorderSide(color: palette.borderStrong, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 1),
        ],
      ),
    );
  }
}

class _LockedTooltipPopover extends StatelessWidget {
  const _LockedTooltipPopover({
    super.key,
    required this.title,
    this.message,
    required this.alignmentX,
  });

  final String title;
  final String? message;
  final double alignmentX;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        children: [
          Align(
            alignment: Alignment(alignmentX, 0),
            child: Transform.translate(
              offset: const Offset(0, 5),
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    border: Border(
                      top: BorderSide(color: palette.borderStrong, width: 1.5),
                      left: BorderSide(color: palette.borderStrong, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: palette.borderStrong, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: palette.border,
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: palette.muted,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  message ??
                      'Yuxarıdakı bütün səviyyələri tamamla ki, giriş açılsın!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.muted,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                const TactileButton(
                  label: 'ƏLÇATAN DEYİL',
                  height: 46,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
