import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Duolingo-style circular pie-wedge countdown badge (e.g. `1:45`).
class GameTimerBadge extends StatelessWidget {
  const GameTimerBadge({
    super.key,
    required this.remaining,
    required this.total,
    this.accentColor = const Color(0xFFBC63FF),
    this.textColor = Colors.white,
    this.compact = false,
  });

  final Duration remaining;
  final Duration total;
  final Color accentColor;
  final Color textColor;
  final bool compact;

  static String format(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final secs = (safe.inMilliseconds / 1000).ceil();
    final m = secs ~/ 60;
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final fraction = total.inMilliseconds <= 0
        ? 0.0
        : (remaining.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final isDanger = remaining <= const Duration(seconds: 15);
    final isWarning = !isDanger && fraction <= 0.30;
    final ringColor = isDanger
        ? AppColors.error
        : isWarning
            ? AppColors.primary
            : accentColor;
    final pieSize = compact ? 18.0 : 22.0;

    return Semantics(
      label: 'Qalan vaxt: ${format(remaining)}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: pieSize,
            height: pieSize,
            child: CustomPaint(
              painter: _PieTimerPainter(
                fraction: fraction,
                color: ringColor,
                trackColor: ringColor.withValues(alpha: 0.28),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            format(remaining),
            style: TextStyle(
              color: isDanger ? AppColors.error : textColor,
              fontSize: compact ? AppFontSize.sm : AppFontSize.md,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PieTimerPainter extends CustomPainter {
  const _PieTimerPainter({
    required this.fraction,
    required this.color,
    required this.trackColor,
  });

  final double fraction;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius - 1, track);

    if (fraction > 0) {
      final fill = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        rect.deflate(3),
        -math.pi / 2,
        2 * math.pi * fraction,
        true,
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_PieTimerPainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.trackColor != trackColor;
}
