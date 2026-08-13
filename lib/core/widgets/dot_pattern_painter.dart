import 'package:flutter/material.dart';

class DotPatternPainter extends CustomPainter {
  final Color dotColor;

  DotPatternPainter({required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor;
    const positions = [
      Offset(0.15, 0.2),
      Offset(0.35, 0.1),
      Offset(0.55, 0.25),
      Offset(0.75, 0.15),
      Offset(0.9, 0.35),
      Offset(0.2, 0.55),
      Offset(0.45, 0.5),
      Offset(0.65, 0.6),
      Offset(0.85, 0.55),
      Offset(0.1, 0.8),
      Offset(0.3, 0.85),
      Offset(0.6, 0.8),
      Offset(0.8, 0.75),
    ];

    for (final pos in positions) {
      final radius = 4.0 + (pos.dx * 6);
      canvas.drawCircle(
        Offset(pos.dx * size.width, pos.dy * size.height),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DotPatternPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}
