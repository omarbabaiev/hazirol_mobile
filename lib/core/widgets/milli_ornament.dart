import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

/// Authentic Azerbaijani 8-pointed star path (Səkkizguşəli ulduz).
Path createMilliStar8Path(Offset center, double radius, [double innerRatio = 0.5412]) {
  final path = Path();
  final innerRadius = radius * innerRatio;
  const numPoints = 16;
  const step = math.pi / 8;

  for (var i = 0; i < numPoints; i++) {
    final r = i.isEven ? radius : innerRadius;
    final angle = i * step - math.pi / 2;
    final x = center.dx + r * math.cos(angle);
    final y = center.dy + r * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

/// Authentic Azerbaijani Buta flame path (Zərif Buta motivi).
Path createButaPath(Size size) {
  final w = size.width;
  final h = size.height;
  final path = Path();

  path.moveTo(w * 0.50, h * 0.95);
  // Bottom left bulbous base
  path.cubicTo(w * 0.20, h * 0.95, w * 0.06, h * 0.76, w * 0.10, h * 0.54);
  // Left waist ascending
  path.cubicTo(w * 0.13, h * 0.38, w * 0.28, h * 0.20, w * 0.50, h * 0.06);
  // Apex tip hooking to the right
  path.cubicTo(w * 0.64, -h * 0.01, w * 0.86, h * 0.03, w * 0.82, h * 0.18);
  // Inner curl of the tip
  path.cubicTo(w * 0.80, h * 0.26, w * 0.70, h * 0.28, w * 0.65, h * 0.22);
  path.cubicTo(w * 0.60, h * 0.16, w * 0.65, h * 0.10, w * 0.55, h * 0.12);
  // Right descent S-curve back to base
  path.cubicTo(w * 0.44, h * 0.26, w * 0.58, h * 0.44, w * 0.72, h * 0.62);
  path.cubicTo(w * 0.86, h * 0.80, w * 0.75, h * 0.95, w * 0.50, h * 0.95);
  path.close();

  return path;
}

/// Custom painter for an elegant Buta watermark.
class ButaPainter extends CustomPainter {
  final Color color;
  final bool outlineOnly;
  final double strokeWidth;

  const ButaPainter({
    required this.color,
    this.outlineOnly = true,
    this.strokeWidth = 1.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outerPath = createButaPath(size);

    if (!outlineOnly) {
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      canvas.drawPath(outerPath, fillPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(outerPath, strokePaint);

    // Inner delicate mini-buta seed
    final innerW = size.width * 0.45;
    final innerH = size.height * 0.45;
    final innerOffset = Offset(size.width * 0.26, size.height * 0.46);

    canvas.save();
    canvas.translate(innerOffset.dx, innerOffset.dy);
    final innerPath = createButaPath(Size(innerW, innerH));
    canvas.drawPath(innerPath, strokePaint..strokeWidth = strokeWidth * 0.8);

    // 2 micro-pearl dots along the inner spine
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(innerW * 0.48, innerH * 0.42), 2.0, dotPaint);
    canvas.drawCircle(Offset(innerW * 0.48, innerH * 0.70), 2.2, dotPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ButaPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.outlineOnly != outlineOnly ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Custom painter for authentic Azerbaijani Shebeke (Şəbəkə) lattice.
class MilliShebekePainter extends CustomPainter {
  final Color color;
  final double cellSize;
  final double strokeWidth;

  const MilliShebekePainter({
    required this.color,
    this.cellSize = 48.0,
    this.strokeWidth = 0.9,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 1.1;

    final starRadius = cellSize * 0.24;

    for (var x = 0.0; x < size.width + cellSize; x += cellSize) {
      for (var y = 0.0; y < size.height + cellSize; y += cellSize) {
        final center = Offset(x, y);

        // 8-pointed star at intersection
        final starPath = createMilliStar8Path(center, starRadius);
        canvas.drawPath(starPath, starPaint);

        // Shebeke diagonal lattice lines linking stars
        final nextX = x + cellSize;
        final nextY = y + cellSize;
        if (nextX <= size.width + cellSize && nextY <= size.height + cellSize) {
          canvas.drawLine(
            Offset(x + starRadius * 0.9, y + starRadius * 0.9),
            Offset(nextX - starRadius * 0.9, nextY - starRadius * 0.9),
            linePaint,
          );
          canvas.drawLine(
            Offset(nextX - starRadius * 0.9, y + starRadius * 0.9),
            Offset(x + starRadius * 0.9, nextY - starRadius * 0.9),
            linePaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant MilliShebekePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Subtle Buta watermark for certificates, result cards, and streaks.
class ButaWatermark extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;
  final Alignment alignment;

  const ButaWatermark({
    super.key,
    this.size = 120,
    required this.color,
    this.opacity = 0.08,
    this.alignment = Alignment.topRight,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Opacity(
            opacity: opacity,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CustomPaint(
                size: Size(size * 0.72, size),
                painter: ButaPainter(
                  color: color,
                  outlineOnly: true,
                  strokeWidth: 1.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Elegant national divider with a centered 8-pointed star emblem.
class MilliDivider extends StatelessWidget {
  final Color? color;
  final double height;
  final double starSize;

  const MilliDivider({
    super.key,
    this.color,
    this.height = 24,
    this.starSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = color ?? (isDark ? AppColors.darkBorder : AppColors.lightBorder);

    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.withValues(alpha: 0.0), c],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(starSize, starSize),
                painter: _SingleMilliStarPainter(color: c),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c, c.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleMilliStarPainter extends CustomPainter {
  final Color color;

  const _SingleMilliStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final path = createMilliStar8Path(center, radius);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _SingleMilliStarPainter oldDelegate) =>
      oldDelegate.color != color;
}
