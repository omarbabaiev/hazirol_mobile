import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';

/// A single diagonal reflection. The caller owns the clock and rounded clip.
class SuccessGleam extends CustomPainter {
  const SuccessGleam(this.progress, {this.sparkles = false, this.rimRadius});
  final double? rimRadius;

  final double progress;
  final bool sparkles;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0 || progress >= 1) return;
    final sweep = const Interval(.12, .88).transform(progress);
    final skew = math.min(size.width * .24, size.height * .42);
    final width = size.width * .29;
    final x = -width + (size.width + width + skew) * sweep;
    final paint = Paint()..color = Colors.white.withValues(alpha: .21);
    canvas.drawPath(
      Path()
        ..addPolygon([
          Offset(x, 0),
          Offset(x + width, 0),
          Offset(x + width - skew, size.height),
          Offset(x - skew, size.height),
        ], true),
      paint,
    );
    if (rimRadius != null) {
      final border = RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(rimRadius!));
      final edge = Path()..addRRect(border);
      final metric = edge.computeMetrics().first;
      final start = progress * metric.length;
      canvas.drawPath(
        metric.extractPath(start, start + metric.length * .24),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = Colors.white
              .withValues(alpha: .84 * math.sin(math.pi * progress)),
      );
    }
    if (!sparkles) return;
    for (final first in [true, false]) {
      final t = (first ? const Interval(0, .81) : const Interval(.19, 1))
          .transform(progress);
      final pulse = math.sin(t * math.pi);
      final center = first
          ? const Offset(12, 10)
          : size.bottomRight(const Offset(-12, -10));
      canvas.drawPath(
        star(center, (first ? 7 : 5.5) * pulse, points: 4, inset: .36),
        paint..color = Colors.white.withValues(alpha: .9 * pulse),
      );
    }
  }

  @override
  bool shouldRepaint(SuccessGleam old) =>
      old.progress != progress ||
      old.sparkles != sparkles ||
      old.rimRadius != rimRadius;
}

/// Keeps the button or bar interactive throughout the sweep.
class SuccessSweep extends StatelessWidget {
  const SuccessSweep(
      {super.key,
      required this.child,
      required this.radius,
      this.delay = Duration.zero});
  final Widget child;
  final double radius;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const sweep = Duration(milliseconds: 640);
    final duration = delay + sweep;
    return Stack(children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: duration,
              builder: (_, t, __) => CustomPaint(
                painter: SuccessGleam(
                    Interval(delay.inMilliseconds / duration.inMilliseconds, 1)
                        .transform(t),
                    rimRadius: radius),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
