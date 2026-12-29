import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'reward_art.dart';

/// A short entrance for items outside a parent animation timeline.
class RewardEntrance extends StatelessWidget {
  const RewardEntrance({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = order * 95;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 440 + delay),
      tween: Tween(begin: 0, end: 1),
      builder: (_, t, child) => RewardSlide(
          progress: Interval(delay / (440 + delay), 1).transform(t),
          child: child!),
      child: child,
    );
  }
}

class RewardSlide extends StatelessWidget {
  const RewardSlide(
      {super.key,
      required this.progress,
      required this.child,
      this.distance = 24});

  final double progress, distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Curves.easeOutBack.transform(progress);
    return Opacity(
      opacity: (progress * 3).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, distance * (1 - p)),
        child: Transform.scale(scale: .84 + .16 * p, child: child),
      ),
    );
  }
}

/// Swap faces edge-on, without ever showing mirrored artwork.
class AwardTurn extends StatelessWidget {
  const AwardTurn(
      {super.key,
      required this.progress,
      required this.before,
      required this.after});

  final double progress;
  final Widget before, after;

  @override
  Widget build(BuildContext context) {
    final turn = Curves.easeInOutCubic.transform(progress);
    final old = turn < .5;
    final angle = math.pi * (old ? turn : turn - 1);
    final settle =
        const Interval(.5, 1, curve: Curves.easeOutBack).transform(progress);
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, -.0016)
        ..scale(.74 + .26 * settle)
        ..rotateY(angle),
      child: old ? before : after,
    );
  }
}

/// One expanding ring, followed by staggered four-point glints.
class RewardFlare extends CustomPainter {
  const RewardFlare(this.progress, this.color, {this.ice = false});
  final double progress;
  final Color color;
  final bool ice;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final r = size.shortestSide / 2;
    final center = size.center(Offset.zero);
    final wave = (progress * 1.9).clamp(0.0, 1.0);
    final paint = Paint();
    if (wave < 1) {
      canvas.drawCircle(
          center,
          r * (.5 + .67 * Curves.easeOutCubic.transform(wave)),
          paint
            ..color = color.withValues(alpha: .56 * (1 - wave))
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * .08 * (1 - wave));
    }
    paint.style = PaintingStyle.fill;
    for (int i = 0; i < 14; i++) {
      final u = ((progress - (i % 4) * .049) / .84).clamp(0.0, 1.0);
      if (u == 0 || u == 1) continue;
      final a = i * 2.4;
      final pos = center +
          Offset.fromDirection(
              a + .16 * u,
              r *
                  (.53 +
                      (.62 + .1 * (i % 3)) *
                          Curves.easeOutCubic.transform(u))) +
          Offset(0, ice ? r * u * u * .65 : 0);
      if (!ice && pos.dy > size.height + 2) continue;
      final length = r * (.06 + .025 * (i % 3)) * math.sin(u * math.pi);
      paint.color = Color.lerp(color, Colors.white, (i % 3) * .36)!;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(a + u * (ice ? 4 : 1.2));
      if (ice) {
        canvas.drawPath(
            Path()
              ..moveTo(0, -length * 1.6)
              ..lineTo(length, length)
              ..lineTo(-length * .6, length * .5)
              ..close(),
            paint);
      } else {
        canvas.drawPath(
            star(Offset.zero, length, points: 4, inset: .32), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(RewardFlare oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.ice != ice;
}
