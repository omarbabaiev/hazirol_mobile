import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

enum OnboardingIllustration { tests, progress, anywhere }

class OnboardingIllustrationView extends StatelessWidget {
  const OnboardingIllustrationView({
    super.key,
    required this.type,
  });

  final OnboardingIllustration type;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: switch (type) {
          OnboardingIllustration.tests => const _TestsPainter(),
          OnboardingIllustration.progress => const _ProgressPainter(),
          OnboardingIllustration.anywhere => const _AnywherePainter(),
        },
      ),
    );
  }
}

class _TestsPainter extends CustomPainter {
  const _TestsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;
    final cy = size.height / 2;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.primary;

    // Phone outline
    final phone = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + s * 0.04),
        width: s * 0.42,
        height: s * 0.72,
      ),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(
      phone,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    canvas.drawRRect(phone, stroke);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.022
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary.withValues(alpha: 0.7);

    for (var i = 0; i < 4; i++) {
      final y = cy - s * 0.12 + i * s * 0.09;
      final w = i.isEven ? s * 0.22 : s * 0.16;
      canvas.drawLine(Offset(cx - w / 2, y), Offset(cx + w / 2, y), linePaint);
    }

    final badgeCenter = Offset(cx + s * 0.22, cy - s * 0.22);
    canvas.drawCircle(
      badgeCenter,
      s * 0.11,
      Paint()..color = AppColors.secondary,
    );
    final check = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final path = Path()
      ..moveTo(badgeCenter.dx - s * 0.04, badgeCenter.dy)
      ..lineTo(badgeCenter.dx - s * 0.01, badgeCenter.dy + s * 0.035)
      ..lineTo(badgeCenter.dx + s * 0.045, badgeCenter.dy - s * 0.035);
    canvas.drawPath(path, check);

    canvas.drawCircle(
      Offset(cx - s * 0.32, cy - s * 0.18),
      s * 0.025,
      Paint()..color = AppColors.primaryLight,
    );
    canvas.drawCircle(
      Offset(cx - s * 0.28, cy + s * 0.28),
      s * 0.018,
      Paint()..color = AppColors.secondary,
    );
  }

  @override
  bool shouldRepaint(covariant _TestsPainter oldDelegate) => false;
}

class _ProgressPainter extends CustomPainter {
  const _ProgressPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.drawCircle(
      Offset(cx, cy),
      s * 0.28,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.055
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary.withValues(alpha: 0.16),
    );

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: s * 0.28),
      -math.pi * 0.85,
      math.pi * 1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.055
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary,
    );

    final heights = [0.18, 0.28, 0.22, 0.36];
    final barW = s * 0.055;
    final gap = s * 0.035;
    final totalW = heights.length * barW + (heights.length - 1) * gap;
    var x = cx - totalW / 2;
    for (var i = 0; i < heights.length; i++) {
      final h = s * heights[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, cy + s * 0.08 - h / 2, barW, h),
          Radius.circular(barW / 2),
        ),
        Paint()
          ..color = i == heights.length - 1
              ? AppColors.secondary
              : AppColors.primary.withValues(alpha: 0.55 + i * 0.1),
      );
      x += barW + gap;
    }

    final square = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..color = AppColors.primaryLight;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx - s * 0.34, cy - s * 0.26),
        width: s * 0.06,
        height: s * 0.06,
      ),
      square,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx + s * 0.36, cy + s * 0.2),
        width: s * 0.05,
        height: s * 0.05,
      ),
      square..color = AppColors.secondary,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressPainter oldDelegate) => false;
}

class _AnywherePainter extends CustomPainter {
  const _AnywherePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;
    final cy = size.height / 2;

    final card = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx - s * 0.04, cy + s * 0.02),
        width: s * 0.55,
        height: s * 0.68,
      ),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(
      card,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.drawRRect(
      card,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.028
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.primary,
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.022
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary.withValues(alpha: 0.65);
    for (var i = 0; i < 3; i++) {
      final y = cy - s * 0.08 + i * s * 0.1;
      canvas.drawLine(Offset(cx - s * 0.2, y), Offset(cx + s * 0.08, y), line);
    }

    final badge = Offset(cx + s * 0.22, cy - s * 0.18);
    canvas.drawCircle(badge, s * 0.13, Paint()..color = AppColors.primary);
    canvas.drawCircle(badge, s * 0.07, Paint()..color = Colors.white);

    final spark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02
      ..strokeCap = StrokeCap.round
      ..color = AppColors.secondary;
    canvas.drawLine(
      Offset(cx - s * 0.36, cy - s * 0.28),
      Offset(cx - s * 0.28, cy - s * 0.2),
      spark,
    );
    canvas.drawLine(
      Offset(cx + s * 0.32, cy + s * 0.28),
      Offset(cx + s * 0.4, cy + s * 0.2),
      spark,
    );
  }

  @override
  bool shouldRepaint(covariant _AnywherePainter oldDelegate) => false;
}
