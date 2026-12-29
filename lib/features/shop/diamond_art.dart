import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/mock/local_reward_repository.dart';

/// All pack art uses the same 120 × 96 stage, from a list thumbnail to the
/// checkout illustration. Gems and gold trim stay crisp at either size.
class Treasure extends StatelessWidget {
  const Treasure(this.pack, {super.key, required this.width});
  final DemoCredit pack;
  final double width;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: CustomPaint(
          size: Size(width, width * .8), painter: _TreasurePainter(pack)));
}

const _gold = Color(0xffffc62d);
const _honey = Color(0xffe9870b);
const _shine = Color(0xffffef87);
const _blue = Color(0xff0074da);

void _glint(Canvas canvas, Offset o, double r, Color color) {
  canvas.save();
  canvas.translate(o.dx, o.dy);
  final p = Path()..moveTo(0, -r);
  for (int i = 0; i < 4; i++) {
    p.quadraticBezierTo(r * .14, -r * .14, r, 0);
    canvas.drawPath(
        p
          ..lineTo(0, 0)
          ..close(),
        Paint()..color = color);
    canvas.rotate(math.pi / 2);
    p.reset();
    p.moveTo(0, -r);
  }
  canvas.restore();
}

void _gem(Canvas canvas, double x, double y, double r, double rotation) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(rotation);
  canvas.scale(r / 24);
  final brush = Paint();
  void face(Color color, List<Offset> corners) {
    canvas.drawPath(Path()..addPolygon(corners, true), brush..color = color);
  }

  final shape = Path()
    ..moveTo(-11, -20)
    ..lineTo(11, -20)
    ..quadraticBezierTo(14, -20, 16, -17)
    ..lineTo(23, -7)
    ..quadraticBezierTo(25, -4, 22, 0)
    ..lineTo(4, 20)
    ..quadraticBezierTo(0, 24, -4, 20)
    ..lineTo(-22, 0)
    ..quadraticBezierTo(-25, -4, -23, -7)
    ..lineTo(-16, -17)
    ..quadraticBezierTo(-14, -20, -11, -20)
    ..close();
  canvas.drawPath(
      shape,
      brush
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
  brush.style = PaintingStyle.fill;
  canvas.drawPath(shape, brush);
  canvas.clipPath(shape);
  face(const Color(0xff0ebeff),
      const [Offset(-25, -5), Offset(24, -5), Offset(0, 20)]);
  face(const Color(0xff008ff2),
      const [Offset(9, -5), Offset(24, -5), Offset(0, 20)]);
  face(const Color(0xff61eaff),
      const [Offset(-10, -5), Offset(10, -5), Offset(0, 20)]);
  canvas.drawRect(const Rect.fromLTRB(-24, -20, 24, -5),
      brush..color = const Color(0xff54dcff));
  face(const Color(0xffaeffff), const [
    Offset(-13, -20),
    Offset(13, -20),
    Offset(10, -5),
    Offset(-10, -5)
  ]);
  face(const Color(0xff28c8ff),
      const [Offset(0, -20), Offset(10, -5), Offset(-10, -5)]);
  face(Colors.white, const [
    Offset(-12, -17),
    Offset(-5, -17),
    Offset(-12, -9),
    Offset(-18, -9)
  ]);
  canvas.restore();
}

class _TreasurePainter extends CustomPainter {
  const _TreasurePainter(this.pack);
  final DemoCredit pack;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120);
    final fill = Paint();
    void box(
        double x, double y, double w, double h, double radius, Color color) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h), Radius.circular(radius)),
          fill..color = color);
    }

    canvas.drawOval(const Rect.fromLTWH(9, 74, 102, 16),
        fill..color = const Color(0x24034a96));
    final royal = pack == DemoCredit.royal;
    final big = pack == DemoCredit.sack;
    switch (pack) {
      case DemoCredit.pouch:
      case DemoCredit.sack:
        final base = big ? const Color(0xff8a49ef) : const Color(0xffff9c1b);
        final shade = big ? const Color(0xff5722b5) : const Color(0xffda5c13);
        final light = big ? const Color(0xffbb89ff) : const Color(0xffffd246);
        canvas.save();
        canvas.translate(60, 83);
        if (!big) canvas.scale(.85);
        canvas.rotate(big ? .1 : -.14);
        canvas.translate(-60, -83);
        final sack = Path()
          ..moveTo(35, 30)
          ..quadraticBezierTo(16, 7, 38, 12)
          ..quadraticBezierTo(63, 20, 82, 11)
          ..quadraticBezierTo(103, 6, 84, 30)
          ..cubicTo(112, 55, 108, 84, 76, 84)
          ..lineTo(44, 84)
          ..cubicTo(12, 84, 9, 55, 35, 30)
          ..close();
        canvas.drawPath(sack, fill..color = shade);
        canvas.save();
        canvas.clipPath(sack);
        canvas.drawOval(const Rect.fromLTWH(8, 15, 85, 62), fill..color = base);
        canvas.drawOval(
            const Rect.fromLTWH(25, 39, 16, 23), fill..color = light);
        canvas.restore();
        for (int i = 0; i < 3; i++) {
          _gem(canvas, 39 + i * 21, 19 - (i % 2) * 7, 14, i * .42 - .45);
        }
        box(29, 23, 62, 13, 6, _honey);
        box(29, 22, 62, 10, 5, _gold);
        box(34, 23, 34, 4, 2, _shine);
        _gem(canvas, 61, 55, 18, -.05);
        canvas.restore();
        _gem(canvas, 91, 74, 15, .3);
        if (big) _gem(canvas, 23, 71, 17, -.19);
      case DemoCredit.chest:
      case DemoCredit.royal:
        final base = royal ? const Color(0xfffa435f) : const Color(0xff9860ff);
        final shadow =
            royal ? const Color(0xffba2148) : const Color(0xff5921ad);
        box(13, 14, 94, 64, 16, _honey);
        box(13, 11, 94, 62, 16, _gold);
        box(20, 17, 80, 47, 11, shadow);
        box(24, 21, 72, 43, 9, const Color(0xff35216e));
        for (int i = 0; i < 5; i++) {
          _gem(canvas, 22 + i * 19, 40 - (i % 2) * 10, 15, (i % 3 - 1) * .46);
        }
        _gem(canvas, 61, 34, 20, .04);
        box(10, 44, 100, 40, 9, shadow);
        box(10, 41, 100, 36, 8, base);
        box(10, 60, 100, 4, 2, shadow);
        for (final x in [17.0, 91.0]) {
          box(x, 45, 12, 38, 3, _gold);
          box(x + 2, 51, 4, 21, 2, _shine);
        }
        box(7, 42, 106, 13, 5, _honey);
        box(7, 41, 106, 10, 4, _gold);
        box(11, 42, 97, 3, 2, _shine);
        box(44, 45, 32, 30, 9, _honey);
        box(44, 43, 32, 29, 9, _gold);
        _gem(canvas, 60, 58, 12, 0);
        if (royal) {
          canvas.save();
          canvas.translate(90, 18);
          canvas.rotate(.28);
          canvas.drawPath(
              Path()
                ..addPolygon(const [
                  Offset(-19, -12),
                  Offset(-8, -4),
                  Offset(0, -17),
                  Offset(8, -4),
                  Offset(19, -12),
                  Offset(15, 7),
                  Offset(-15, 7)
                ], true),
              fill..color = _gold);
          box(-16, 5, 32, 5, 2, _honey);
          for (final pos in const [
            Offset(-19, -12),
            Offset(0, -17),
            Offset(19, -12)
          ]) {
            canvas.drawCircle(pos, 3, fill..color = _shine);
          }
          _gem(canvas, 0, -1, 6, 0);
          canvas.restore();
          _gem(canvas, 24, 80, 14, .25);
        }
        _gem(canvas, 100, 76, 17, -.3);
      default:
        _gem(canvas, 39, 59, 23, -.4);
        _gem(canvas, 83, 58, 25, .35);
        _gem(canvas, 59, 37, 31, -.08);
        _gem(canvas, 64, 71, 15, .12);
    }
    _glint(canvas, const Offset(13, 32), 8, _gold);
    _glint(canvas, const Offset(106, 24), 10, _gold);
    _glint(canvas, const Offset(43, 20), 8, Colors.white);
  }

  @override
  bool shouldRepaint(_TreasurePainter oldDelegate) => pack != oldDelegate.pack;
}

/// Star field for the wallet, expanding into rays and ballistic confetti
/// for the reward. One normalized timeline keeps the burst frame-rate independent.
class DiamondSky extends CustomPainter {
  const DiamondSky(this.phase,
      {this.celebrating = false, this.focus = const Alignment(.44, .2)});
  final double phase;
  final bool celebrating;
  final Alignment focus;
  @override
  void paint(Canvas canvas, Size size) {
    final center = focus.alongSize(size);
    final w = size.width, h = size.height;
    final paint = Paint();
    final area = Offset.zero & size;
    canvas.drawRect(
        area,
        paint
          ..shader = RadialGradient(
              center: focus,
              radius: celebrating ? 1.45 : 1.2,
              colors: const [
                Color(0xff0868b8),
                Color(0xff0c4da2),
                Color(0xff143285)
              ]).createShader(area));
    paint.shader = null;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(phase * .42);
    final ray = Path()
      ..moveTo(0, 0)
      ..lineTo(-w * .23, -h - w)
      ..lineTo(w * .23, -h - w)
      ..close();
    for (int i = 0; i < 16; i++) {
      canvas.drawPath(
          ray, paint..color = Color(celebrating ? 0x14ffffff : 0x0cffffff));
      canvas.rotate(math.pi / 8);
    }
    canvas.restore();
    for (int i = 0; i < 42; i++) {
      final pt = Offset(w * ((i * .618 + .1) % 1), h * ((i * .347 + .27) % 1));
      final flicker = .7 + .3 * math.sin(phase * 10 + i);
      if (i % 3 == 0) {
        _glint(canvas, pt, (i % 7 + 3) * flicker,
            Colors.white.withValues(alpha: flicker * .85));
      } else {
        canvas.drawCircle(
            pt, 1 + i % 3 * .42, paint..color = const Color(0x55bcfaff));
      }
    }
    if (!celebrating) return;
    const colors = [
      Color(0xff89ff66),
      Color(0xffffe346),
      Color(0xffff80bc),
      Color(0xff77fcff),
      Colors.white
    ];
    final d = math.min(w, h);
    for (int i = 0; i < 62; i++) {
      final t = (phase * 1.34 - .08 - (i % 8) * .022).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final angle = i * 2.39996;
      final speed = d * (.54 + .1 * (i % 7));
      final pos = center +
          Offset.fromDirection(angle, speed * (1 - math.pow(1 - t, 3))) +
          Offset(0, h * (1.5 * t * t - .63 * t));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle + t * 7);
      final color = colors[i % 5].withValues(alpha: math.min(1.0, (1 - t) * 4));
      if (i % 4 == 0) {
        _glint(canvas, Offset.zero, 9, color);
      } else {
        canvas.scale(.25 + .75 * math.cos(11 * t + i).abs(), 1);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(-4, -7, 8, 14), const Radius.circular(3)),
            paint..color = color);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(DiamondSky oldDelegate) =>
      phase != oldDelegate.phase ||
      celebrating != oldDelegate.celebrating ||
      focus != oldDelegate.focus;
}

/// A single shower of gems, launched from behind the selected pack.
class TreasureReveal extends StatelessWidget {
  const TreasureReveal(this.pack, {super.key, required this.width});
  final DemoCredit pack;
  final double width;

  @override
  Widget build(BuildContext context) {
    final art = Treasure(pack, width: width);
    if (MediaQuery.disableAnimationsOf(context)) return art;
    return RepaintBoundary(
        child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1420),
            builder: (_, t, child) =>
                CustomPaint(painter: _GemSpray(t), child: child),
            child: art));
  }
}

class _GemSpray extends CustomPainter {
  const _GemSpray(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w == 0 || phase >= 1) return;
    final origin = size.center(Offset.zero);
    for (int i = 0; i < 10; i++) {
      final t = ((phase - .12 - .038 * i) / .52).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final side = i.isEven ? -1 : 1;
      final x = side * (.36 + (i % 5) * .09) * Curves.easeOut.transform(t);
      final y = (.62 + (i % 3) * .13) * 4 * t * (t - 1) + .32 * t;
      final pos = origin + Offset(x, y) * w;
      final r = w * .067 * math.sin(t * math.pi);
      if (i % 3 == 0) {
        _glint(canvas, pos, r, _shine);
      } else {
        _gem(canvas, pos.dx, pos.dy, r, side * (t * 3 - 1.4));
      }
    }
  }

  @override
  bool shouldRepaint(_GemSpray oldDelegate) => oldDelegate.phase != phase;
}
