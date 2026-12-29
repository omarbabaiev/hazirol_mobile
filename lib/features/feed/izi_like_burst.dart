import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/features/feed/feed_reaction.dart';

/// Tactile Duo / İzi style burst animation for double-tap likes and reactions.
///
/// Renders a plump 3D-rimmed heart (for [FeedReaction.love]) or chunky 3D
/// reaction medallion with a glossy highlight, expanding ring, radial rays,
/// and playful brand-colored sparkles bursting from [position].
class IziLikeBurst extends StatelessWidget {
  const IziLikeBurst({
    super.key,
    required this.burstId,
    required this.position,
    this.reaction = FeedReaction.love,
    this.size = 152,
  });

  final int burstId;
  final Offset position;
  final FeedReaction reaction;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final half = size / 2;
    return Positioned(
      left: position.dx - half,
      top: position.dy - half,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(burstId),
            tween: Tween(begin: 0, end: 1),
            duration:
                reduced ? Duration.zero : const Duration(milliseconds: 760),
            builder: (_, t, __) {
              if (t <= 0 || t >= 1) return SizedBox.square(dimension: size);
              final fade = 1 -
                  Curves.easeInCubic.transform(((t - 0.58) / 0.42).clamp(0, 1));
              final popIn =
                  Curves.easeOutBack.transform((t / 0.30).clamp(0, 1));
              final shrinkOut =
                  Curves.easeInCubic.transform(((t - 0.60) / 0.40).clamp(0, 1));
              final scale = (0.35 + 0.85 * popIn) * (1 + 0.14 * shrinkOut);
              final rise = -24.0 *
                  Curves.easeOutCubic.transform(((t - 0.45) / 0.55).clamp(0, 1));
              final tilt =
                  math.sin((t / 0.48).clamp(0, 1) * math.pi * 1.5) * -0.16;
              return SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: Size.square(size),
                      painter: _IziLikeBurstPainter(t, reaction),
                    ),
                    if (reaction != FeedReaction.love)
                      Transform.translate(
                        offset: Offset(0, rise - 2),
                        child: Transform.rotate(
                          angle: tilt,
                          child: Transform.scale(
                            scale: scale,
                            child: Opacity(
                              opacity: fade.clamp(0.0, 1.0),
                              child: Text(
                                reaction.emoji,
                                style: TextStyle(fontSize: size * 0.25),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _IziLikeBurstPainter extends CustomPainter {
  _IziLikeBurstPainter(this.t, this.reaction);
  final double t;
  final FeedReaction reaction;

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
    return Path()
      ..moveTo(0, s * 0.42)
      ..cubicTo(-s * 0.08, s * 0.34, -s * 0.56, s * 0.08, -s * 0.56, -s * 0.18)
      ..cubicTo(-s * 0.56, -s * 0.46, -s * 0.24, -s * 0.54, 0, -s * 0.28)
      ..cubicTo(s * 0.24, -s * 0.54, s * 0.56, -s * 0.46, s * 0.56, -s * 0.18)
      ..cubicTo(s * 0.56, s * 0.08, s * 0.08, s * 0.34, 0, s * 0.42)
      ..close();
  }

  Path _medallionPath(double s) {
    final r = s * 0.44;
    return Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final fade = 1 - _seg(0.58, 1.0, Curves.easeInCubic);

    // 1. Expanding playful ring wave behind the emblem.
    final ringT = _seg(0.04, 0.52, Curves.easeOutCubic);
    final ringAlpha = (1 - ringT) * 0.65;
    if (ringT > 0 && ringAlpha > 0) {
      canvas.drawCircle(
        center,
        size.width * (0.14 + 0.34 * ringT),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1 - ringT) * 7.0
          ..color = reaction.faceColor.withValues(alpha: ringAlpha),
      );
    }

    // 2. Radial burst rays & confetti dots in İzi brand colors.
    final burstT = _seg(0.06, 0.62, Curves.easeOutCubic);
    final burstFade = 1 - _seg(0.36, 0.72, Curves.easeIn);
    if (burstT > 0 && burstFade > 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      final palette = [
        reaction.faceColor,
        ..._sparkleColors.where((c) => c != reaction.faceColor),
      ];
      const count = 8;
      for (var i = 0; i < count; i++) {
        final angle = (i * (2 * math.pi / count)) - math.pi / 2 + 0.18;
        final color = palette[i % palette.length].withValues(alpha: burstFade);
        final inner = size.width * (0.18 + 0.20 * burstT);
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

        final dotAngle = angle + math.pi / count;
        final dotR = size.width * (0.17 + 0.28 * burstT);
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

    // 3. Chunky 3D tactile heart or reaction medallion with bounce & tilt.
    final popIn = _seg(0.0, 0.30, Curves.easeOutBack);
    final shrinkOut = _seg(0.60, 1.0, Curves.easeInCubic);
    final scale = (0.35 + 0.85 * popIn) * (1 + 0.14 * shrinkOut);
    final rise = -24.0 * _seg(0.45, 1.0, Curves.easeOutCubic);
    final tilt = math.sin(_seg(0.0, 0.48) * math.pi * 1.5) * -0.16;

    canvas.save();
    canvas.translate(center.dx, center.dy + rise);
    canvas.rotate(tilt);
    canvas.scale(scale);

    final emblemSize = size.width * 0.48;
    final path = reaction == FeedReaction.love
        ? _heartPath(emblemSize)
        : _medallionPath(emblemSize);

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
    canvas.drawPath(
      path,
      Paint()..color = reaction.edgeColor.withValues(alpha: fade),
    );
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
            reaction.topColor.withValues(alpha: fade),
            reaction.faceColor.withValues(alpha: fade),
          ],
        ).createShader(bounds),
    );

    // Glossy white highlight.
    if (reaction == FeedReaction.love) {
      canvas.save();
      canvas.translate(-emblemSize * 0.22, -emblemSize * 0.20);
      canvas.rotate(-0.48);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: emblemSize * 0.22,
            height: emblemSize * 0.10,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.62 * fade),
      );
      canvas.restore();
    } else {
      canvas.save();
      canvas.translate(-emblemSize * 0.15, -emblemSize * 0.24);
      canvas.rotate(-0.32);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: emblemSize * 0.28,
            height: emblemSize * 0.09,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.36 * fade),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_IziLikeBurstPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.reaction != reaction;
}
