import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Shared play control with border progress ring (fənn / mövzu / quiz tiles).
///
/// When [completed] (or progress ≥ 1): green fill + check icon + full ring.
class SubjectsProgressPlayButton extends StatelessWidget {
  const SubjectsProgressPlayButton({
    super.key,
    required this.accent,
    required this.progress,
    required this.onTap,
    this.completed = false,
    this.size = 46,
    this.iconSize = 28,
  });

  /// Incomplete accent (subject/topic/quiz brand color).
  final Color accent;

  /// 0–1 ring fill. Clamped; ignored visually when [completed].
  final double progress;

  final VoidCallback onTap;
  final bool completed;
  final double size;
  final double iconSize;

  static const _ringPad = 4.0;
  static const _stroke = 2.5;

  /// Success green — matches streak / claim reward tone.
  static const success = Color(0xFF1FAE45);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final done = completed || progress >= 1;
    final fill = done ? success : accent;
    final ringProgress = done ? 1.0 : progress.clamp(0.0, 1.0);
    final outer = size + (_ringPad * 2);

    return ScalePress(
      onTap: onTap,
      child: SizedBox(
        width: outer,
        height: outer,
        child: CustomPaint(
          painter: _ProgressRingPainter(
            progress: ringProgress,
            trackColor: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : fill.withValues(alpha: 0.22),
            progressColor: fill,
          ),
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                done ? Icons.check_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: done ? iconSize * 0.9 : iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = SubjectsProgressPlayButton._stroke;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);

    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * p,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
