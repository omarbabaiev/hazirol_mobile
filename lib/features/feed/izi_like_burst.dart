import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

/// Tactile Duo / İzi style double-tap heart burst animation.
///
/// Renders a plump 3D-rimmed heart with a glossy highlight, expanding ring,
/// radial rays, and playful brand-colored sparkles bursting from [position].
class IziLikeBurst extends StatelessWidget {
  const IziLikeBurst({
    super.key,
    required this.burstId,
    required this.position,
    this.size = 148,
  });

  final int burstId;
  final Offset position;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final half = size / 2;
    return Positioned(
      left: position.dx - half,
      top: position.dy - half,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(burstId),
          tween: Tween(begin: 0, end: 1),
          duration: reduced
              ? Duration.zero
              : const Duration(milliseconds: 720),
          builder: (_, t, __) {
            return SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _IziLikeBurstPainter(t),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IziLikeBurstPainter extends CustomPainter {
  _IziLikeBurstPainter(this.t);
  final double t;

  static const _heartTop = Color(0xFFFF6B8A);
  static const _heartFace = Color(0xFFFF3E66);
  static const _heartEdge = Color(0xFFC81E49);
  static const _sparkleColors = [
    AppColors.primary,
    AppColors.iziOrange,
    Color(0xFF4FE8CF),
    Color(0xFFFF6B8A),
  ];

  double _seg(double start, double end, [Curve curve = Curves.linear]) {
    if (end <= start) return t >= end ? 1 : 0;
    return curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
  }

  Path _heartPath(double s) {
    // Symmetrical, chunky Duo-style rounded heart centered at (0, 0).
    return Path()
      ..moveTo(0, s * 0.42)
      ..cubicTo(-s * 0.08, s * 0.34, -s * 0.56, s * 0.08, -s * 0.56, -s * 0.18)
      ..cubicTo(
          -s * 0.56, -s * 0.46, -s * 0.24, -s * 0.54, 0, -s * 0.28)
      ..cubicTo(
          s * 0.24, -s * 0.54, s * 0.56, -s * 0.46, s * 0.56, -s * 0.18)
      ..cubicTo(s * 0.56, s * 0.08, s * 0.08, s * 0.34, 0, s * 0.42)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final fade = 1 - _seg(0.58, 1.0, Curves.easeInCubic);

    // 1. Expanding playful ring wave behind the heart.
    final ringT = _seg(0.04, 0.52, Curves.easeOutCubic);
    final ringAlpha = (1 - ringT) * 0.65;
    if (ringT > 0 && ringAlpha > 0) {
      canvas.drawCircle(
        center,
        size.width * (0.14 + 0.34 * ringT),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1 - ringT) * 7.0
          ..color = _heartFace.withValues(alpha: ringAlpha),
      );
    }

    // 2. Radial burst rays & confetti dots in İzi brand colors.
    final burstT = _seg(0.06, 0.62, Curves.easeOutCubic);
    final burstFade = 1 - _seg(0.36, 0.72, Curves.easeIn);
    if (burstT > 0 && burstFade > 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      const count = 8;
      for (var i = 0; i < count; i++) {
        final angle = (i * (2 * math.pi / count)) - math.pi / 2 + 0.18;
        final color = _sparkleColors[i % _sparkleColors.length]
            .withValues(alpha: burstFade);
        final inner = size.width * (0.18 + 0.19 * burstT);
        final rayLen = size.width * (0.12 * (1 - 0.55 * burstT));
        final p1 = Offset(math.cos(angle) * inner, math.sin(angle) * inner);
        final p2 = Offset(
          math.cos(angle) * (inner + rayLen),
          math.sin(angle) * (inner + rayLen),
        );
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = color
            ..strokeCap = StrokeCap.round
            ..strokeWidth = i.isEven ? 5.0 : 3.8,
        );

        // Little companion dot slightly offset between rays.
        final dotAngle = angle + math.pi / count;
        final dotR = size.width * (0.17 + 0.27 * burstT);
        final dotPos =
            Offset(math.cos(dotAngle) * dotR, math.sin(dotAngle) * dotR);
        canvas.drawCircle(
          dotPos,
          (i.isEven ? 4.5 : 3.2) * (1 - 0.45 * burstT),
          Paint()..color = color,
        );
      }
      canvas.restore();
    }

    // 3. Chunky 3D tactile heart with bounce & tilt.
    final popIn = _seg(0.0, 0.30, Curves.easeOutBack);
    final shrinkOut = _seg(0.60, 1.0, Curves.easeInCubic);
    final scale = (0.35 + 0.85 * popIn) * (1 + 0.14 * shrinkOut);
    final rise = -22.0 * _seg(0.45, 1.0, Curves.easeOutCubic);
    final tilt = math.sin(_seg(0.0, 0.48) * math.pi * 1.5) * -0.16;

    canvas.save();
    canvas.translate(center.dx, center.dy + rise);
    canvas.rotate(tilt);
    canvas.scale(scale);

    final heartSize = size.width * 0.48;
    final path = _heartPath(heartSize);

    // Soft drop shadow.
    canvas.save();
    canvas.translate(0, 7);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();

    // Tactile 3D bottom lip (Duolingo button style).
    canvas.save();
    canvas.translate(0, 5.5);
    canvas.drawPath(path, Paint()..color = _heartEdge.withValues(alpha: fade));
    canvas.restore();

    // Main gradient face.
    final bounds = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _heartTop.withValues(alpha: fade),
            _heartFace.withValues(alpha: fade),
          ],
        ).createShader(bounds),
    );

    // Glossy white highlight on the left lobe.
    canvas.save();
    canvas.translate(-heartSize * 0.22, -heartSize * 0.20);
    canvas.rotate(-0.48);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: heartSize * 0.22,
          height: heartSize * 0.10,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.62 * fade),
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(_IziLikeBurstPainter oldDelegate) => oldDelegate.t != t;
}
