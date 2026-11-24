import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/milli_ornament.dart';

/// Legacy alias for [MilliShebekePainter] ensuring authentic Azerbaijani
/// architectural Shebeke micro-patterns across existing score cards & headers.
class DotPatternPainter extends CustomPainter {
  final Color dotColor;
  final MilliShebekePainter _shebekePainter;

  DotPatternPainter({required this.dotColor})
      : _shebekePainter = MilliShebekePainter(
          color: dotColor,
          cellSize: 44.0,
          strokeWidth: 0.85,
        );

  @override
  void paint(Canvas canvas, Size size) {
    _shebekePainter.paint(canvas, size);
  }

  @override
  bool shouldRepaint(covariant DotPatternPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}
