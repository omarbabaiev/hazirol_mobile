import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/rank_frame_asset.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';

/// Vector rank bezel drawn to match the metal / crystal frame art.
class RankMetalFrame extends StatelessWidget {
  const RankMetalFrame({
    super.key,
    required this.style,
    required this.size,
  });

  final RankFrameStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _RankFramePainter(
        palette: rankTierPalette(style.tier),
        division: style.division,
        roman: style.roman,
        crystal: style.crystal,
      ),
    );
  }
}

class _RankFramePainter extends CustomPainter {
  _RankFramePainter({
    required this.palette,
    required this.division,
    required this.roman,
    required this.crystal,
  });

  final RankTierPalette palette;
  final int division;
  final String roman;
  final bool crystal;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    final outer = s * 0.44;
    final inner = s * 0.368;

    if (crystal) {
      _crystalRing(canvas, c, outer, inner);
      _gem(canvas, c + Offset(0, -outer + s * 0.01), s * 0.055, palette);
      _diamondCrest(canvas, c, outer, s);
      _blade(canvas, c, outer * 0.98, 0.15, s * 0.045, s * 0.012, palette);
      _blade(canvas, c, outer * 0.98, math.pi - 0.15, s * 0.045, s * 0.012, palette);
      return;
    }

    _metalRing(canvas, c, outer, inner, s);
    if (division >= 2) {
      _blade(canvas, c, outer * 0.96, 0.72, s * 0.07, s * 0.016, palette);
      _blade(canvas, c, outer * 0.96, math.pi - 0.72, s * 0.07, s * 0.016, palette);
      _blade(canvas, c, outer * 0.98, 1.05, s * 0.045, s * 0.011, palette);
      _blade(canvas, c, outer * 0.98, math.pi - 1.05, s * 0.045, s * 0.011, palette);
    }
    if (division >= 3) {
      _gem(canvas, c + Offset(0, -outer + s * 0.012), s * 0.048, palette);
    }
    _plaque(canvas, c, outer, s);
  }

  void _metalRing(Canvas canvas, Offset c, double outer, double inner, double s) {
    final bounds = Rect.fromCircle(center: c, radius: outer);
    final donut = Path()
      ..addOval(bounds)
      ..addOval(Rect.fromCircle(center: c, radius: inner))
      ..fillType = PathFillType.evenOdd;

    canvas.drawCircle(
      c.translate(0, s * 0.012),
      outer,
      Paint()
        ..color = palette.deep.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025),
    );

    canvas.drawPath(
      donut,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi * 0.8,
          colors: [
            palette.light,
            palette.accent,
            palette.deep,
            palette.light,
            palette.mid,
            palette.deep,
            palette.light,
          ],
          stops: const [0.0, 0.16, 0.34, 0.5, 0.66, 0.84, 1.0],
        ).createShader(bounds),
    );

    final groove = inner + (outer - inner) * 0.34;
    canvas.drawCircle(
      c,
      (groove + inner) / 2 + (outer - inner) * 0.08,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (outer - inner) * 0.22
        ..color = palette.deep.withValues(alpha: 0.55),
    );

    canvas.drawCircle(
      c,
      outer - s * 0.004,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.1, s * 0.012)
        ..color = palette.light.withValues(alpha: 0.95),
    );
    canvas.drawCircle(
      c,
      inner + s * 0.006,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, s * 0.01)
        ..color = palette.light.withValues(alpha: 0.55),
    );

    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (outer - inner) * 0.28
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.38);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: (outer + inner) / 2),
      -2.35,
      1.15,
      false,
      highlight,
    );
  }

  void _crystalRing(Canvas canvas, Offset c, double outer, double inner) {
    const steps = 16;
    final bounds = Rect.fromCircle(center: c, radius: outer);
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..color = palette.deep.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    for (var i = 0; i < steps; i++) {
      final a0 = -math.pi / 2 + i * math.pi * 2 / steps;
      final a1 = a0 + math.pi * 2 / steps;
      final bulge0 = i.isEven ? 1.05 : 0.94;
      final bulge1 = i.isEven ? 0.94 : 1.05;
      final path = Path()
        ..moveTo(c.dx + math.cos(a0) * inner, c.dy + math.sin(a0) * inner)
        ..lineTo(
          c.dx + math.cos(a0) * outer * bulge0,
          c.dy + math.sin(a0) * outer * bulge0,
        )
        ..lineTo(
          c.dx + math.cos(a1) * outer * bulge1,
          c.dy + math.sin(a1) * outer * bulge1,
        )
        ..lineTo(c.dx + math.cos(a1) * inner, c.dy + math.sin(a1) * inner)
        ..close();
      final fill = i.isEven ? palette.light : Color.lerp(palette.accent, palette.deep, 0.45)!;
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = Colors.white.withValues(alpha: 0.45),
      );
    }
    canvas.drawCircle(
      c,
      inner + 1.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.light, palette.deep],
        ).createShader(bounds),
    );
  }

  void _blade(
    Canvas canvas,
    Offset c,
    double ringR,
    double angle,
    double length,
    double width,
    RankTierPalette palette,
  ) {
    final dir = Offset(math.cos(angle), math.sin(angle));
    final n = Offset(-dir.dy, dir.dx);
    final base = c + dir * ringR;
    final tip = base + dir * length;
    final path = Path()
      ..moveTo((base + n * width).dx, (base + n * width).dy)
      ..quadraticBezierTo(
        (base + dir * length * 0.55 + n * width * 1.15).dx,
        (base + dir * length * 0.55 + n * width * 1.15).dy,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        (base + dir * length * 0.4 - n * width * 0.15).dx,
        (base + dir * length * 0.4 - n * width * 0.15).dy,
        (base - n * width * 0.2).dx,
        (base - n * width * 0.2).dy,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.light, palette.accent, palette.deep],
        ).createShader(path.getBounds()),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = palette.light.withValues(alpha: 0.9),
    );
  }

  void _gem(Canvas canvas, Offset c, double s, RankTierPalette palette) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..lineTo(c.dx + s * 0.7, c.dy)
      ..lineTo(c.dx, c.dy + s * 0.78)
      ..lineTo(c.dx - s * 0.7, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = palette.deep);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx, c.dy + s * 0.2)
        ..lineTo(c.dx - s * 0.7, c.dy)
        ..close(),
      Paint()..color = palette.light,
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s * 0.7, c.dy)
        ..lineTo(c.dx, c.dy + s * 0.2)
        ..close(),
      Paint()..color = Color.lerp(palette.light, Colors.white, 0.45)!,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  void _diamondCrest(Canvas canvas, Offset c, double outer, double s) {
    _gem(canvas, c + Offset(0, outer - s * 0.01), s * 0.07, palette);
    _blade(canvas, c, outer * 0.9, math.pi / 2 + 0.42, s * 0.06, s * 0.014, palette);
    _blade(canvas, c, outer * 0.9, math.pi / 2 - 0.42, s * 0.06, s * 0.014, palette);
  }

  void _plaque(Canvas canvas, Offset c, double outer, double s) {
    final w = s * (roman.length > 2 ? 0.40 : 0.34);
    final h = s * 0.18;
    final rect = Rect.fromCenter(
      center: Offset(c.dx, c.dy + outer - h * 0.12),
      width: w,
      height: h,
    );
    final cut = h * 0.38;
    final outerPath = _octagon(rect, cut);
    final inner = _octagon(rect.deflate(math.max(1.4, s * 0.012)), cut * 0.72);

    canvas.drawPath(
      outerPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.light, palette.accent, palette.deep],
        ).createShader(rect),
    );
    canvas.drawPath(inner, Paint()..color = palette.deep.withValues(alpha: 0.92));
    canvas.drawPath(
      outerPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = palette.light.withValues(alpha: 0.8),
    );

    final painter = TextPainter(
      text: TextSpan(
        text: roman,
        style: TextStyle(
          color: palette.light,
          fontSize: h * 0.62,
          fontWeight: FontWeight.w900,
          height: 1,
          letterSpacing: roman.length > 1 ? -0.6 : 0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        rect.center.dx - painter.width / 2,
        rect.center.dy - painter.height / 2,
      ),
    );
  }

  Path _octagon(Rect r, double cut) {
    return Path()
      ..moveTo(r.left + cut, r.top)
      ..lineTo(r.right - cut, r.top)
      ..lineTo(r.right, r.top + cut * 0.85)
      ..lineTo(r.right, r.bottom - cut * 0.85)
      ..lineTo(r.right - cut, r.bottom)
      ..lineTo(r.left + cut, r.bottom)
      ..lineTo(r.left, r.bottom - cut * 0.85)
      ..lineTo(r.left, r.top + cut * 0.85)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _RankFramePainter oldDelegate) {
    return oldDelegate.division != division ||
        oldDelegate.roman != roman ||
        oldDelegate.crystal != crystal ||
        oldDelegate.palette.light != palette.light ||
        oldDelegate.palette.deep != palette.deep;
  }
}
