import 'dart:math' as math;
import 'package:hazirol_mobile/core/design_system/widgets/success_gleam.dart';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Thick, pill-shaped animated progress bar with a subtle top highlight sheen.
class ChunkyProgressBar extends StatefulWidget {
  const ChunkyProgressBar({
    super.key,
    required this.value,
    this.color,
    this.trackColor,
    this.fillGradient,
    this.sweep = false,
    this.height = 14,
    this.label,
    this.labelStyle,
    this.animate = true,
    this.burstTrigger = 0,
    this.streakLabel,
    this.fillBuilder,
  });

  final double value;
  final Color? color;
  final Color? trackColor;
  final Gradient? fillGradient;
  final bool sweep;
  final double height;
  final String? label;
  final TextStyle? labelStyle;
  final bool animate;

  /// Increment this counter to fire a short particle burst at the bar's tip.
  final int burstTrigger;

  /// Optional compact label floated above the progress fill (e.g. "2 ardıcıl").
  final String? streakLabel;

  /// Wraps just the filled pill, allowing it to move outside the track.
  final Widget Function(Widget fill)? fillBuilder;

  @override
  State<ChunkyProgressBar> createState() => _ChunkyProgressBarState();
}

class _ChunkyProgressBarState extends State<ChunkyProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burstController;
  int _lastBurstTrigger = 0;

  @override
  void initState() {
    super.initState();
    _lastBurstTrigger = widget.burstTrigger;
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(ChunkyProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.burstTrigger != _lastBurstTrigger) {
      final increased = widget.burstTrigger > _lastBurstTrigger;
      _lastBurstTrigger = widget.burstTrigger;
      if (increased &&
          widget.animate &&
          !MediaQuery.disableAnimationsOf(context)) {
        _burstController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fillColor = widget.color ?? palette.primary;
    final bgColor = widget.trackColor ?? palette.border;
    final target = widget.value.clamp(0.0, 1.0);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final trackInk = AppColors.onAccent(bgColor);

    final trackBox = Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      clipBehavior: widget.fillBuilder == null ? Clip.antiAlias : Clip.none,
      child: !widget.animate || disableMotion
          ? _buildTrackContent(context, target, fillColor, trackInk)
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(end: target),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) => _buildTrackContent(
                context,
                animatedValue,
                fillColor,
                trackInk,
              ),
            ),
    );
    final bar = widget.label == null
        ? Semantics(
            label: 'İrəliləyiş',
            value: '${(target * 100).round()}%',
            child: trackBox,
          )
        : trackBox;

    if (widget.streakLabel == null && widget.burstTrigger == 0) {
      return bar;
    }

    final tipFactor = target <= 0 ? 0.0 : target.clamp(0.06, 1.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        bar,
        if (widget.streakLabel != null)
          Positioned(
            left: 2,
            top: -(14 *
                MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0)),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedSwitcher(
                  duration: disableMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    widget.streakLabel!,
                    key: ValueKey(widget.streakLabel),
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: fillColor,
                          fontWeight: FontWeight.w700,
                          fontSize: AppFontSize.xs,
                          letterSpacing: 0.4,
                          height: 1.0,
                        ),
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _burstController,
              builder: (_, __) {
                if (_burstController.value == 0 ||
                    _burstController.value == 1) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _TipBurstPainter(
                    progress: _burstController.value,
                    tipFactor: tipFactor,
                    color: fillColor,
                    accentColor: palette.warning,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrackContent(
    BuildContext context,
    double animatedValue,
    Color fillColor,
    Color trackInk,
  ) {
    final fillFactor =
        animatedValue <= 0 ? 0.0 : animatedValue.clamp(0.06, 1.0);
    // The exit animation swings the fill away from the stationary label.
    final labelSplit =
        widget.fillBuilder != null && !MediaQuery.disableAnimationsOf(context)
            ? 0.0
            : fillFactor;
    final fill = Container(
      decoration: BoxDecoration(
        color: fillColor,
        gradient: widget.fillGradient,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      alignment: Alignment.topCenter,
      padding: EdgeInsets.fromLTRB(
        widget.height * 0.45,
        widget.height * 0.2,
        widget.height * 0.45,
        0,
      ),
      child: Container(
        height: (widget.height * 0.24).clamp(2.5, 4.5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        if (fillFactor > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fillFactor,
              heightFactor: 1,
              child: widget.fillBuilder?.call(fill) ??
                  (widget.sweep && widget.animate
                      ? SuccessSweep(
                          radius: AppRadius.pill,
                          delay: const Duration(milliseconds: 300),
                          child: fill,
                        )
                      : fill),
            ),
          ),
        if (widget.label != null)
          // Keep one centered label as the fill moves behind the text.
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: [AppColors.onAccent(fillColor), trackInk],
              stops: [labelSplit, labelSplit],
            ).createShader(bounds),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  style: widget.labelStyle ??
                      Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TipBurstPainter extends CustomPainter {
  const _TipBurstPainter({
    required this.progress,
    required this.tipFactor,
    required this.color,
    required this.accentColor,
  });

  final double progress;
  final double tipFactor;
  final Color color;
  final Color accentColor;

  static const _particles =
      <(double angle, double dist, double size, bool alt)>[
    (-2.2, 18, 4.5, false),
    (-1.4, 21, 3.8, true),
    (-0.7, 22, 4.2, false),
    (-0.15, 20, 3.5, true),
    (0.55, 21, 4.2, false),
    (1.25, 19, 3.6, false),
    (2.1, 17, 4.0, true),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * tipFactor, size.height * 0.5);
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    if (opacity <= 0) return;

    final paint = Paint()..style = PaintingStyle.fill;
    for (final (angle, dist, pSize, alt) in _particles) {
      final center = Offset(
        origin.dx + math.cos(angle) * dist * eased,
        origin.dy + math.sin(angle) * dist * eased,
      );
      final s = pSize * (1.0 - progress * 0.45);
      paint.color = (alt ? accentColor : color).withValues(alpha: opacity);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle + progress * 1.4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          const Radius.circular(1.2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TipBurstPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.tipFactor != tipFactor ||
      oldDelegate.color != color;
}
