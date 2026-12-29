import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../core/baku_clock.dart';

/// A single, stationary landscape behind the whole learning path.
class PathAtmosphere extends StatefulWidget {
  const PathAtmosphere({super.key});

  @override
  State<PathAtmosphere> createState() => _PathAtmosphereState();
}

class _PathAtmosphereState extends State<PathAtmosphere>
    with WidgetsBindingObserver {
  Timer? _timer;
  late _Sky _sky;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _update();
  }

  void _update() {
    final now = BakuClock.now();
    _sky = _Sky.at(now.hour);
    final next = DateTime.utc(now.year, now.month, now.day,
        [6, 11, 18, 21, 30].firstWhere((hour) => hour > now.hour));
    _timer?.cancel();
    _timer = Timer(next.difference(now), () => setState(_update));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_update);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _Landscape(_sky)),
        ),
      );
}

enum _Sky {
  dawn(0xff142739, 0xff294761, 0xff97594f, 0xffffb565),
  day(0xff102b40, 0xff144965, 0xff387e92, 0xffffce4a),
  sunset(0xff201e3e, 0xff443861, 0xffa84e54, 0xffff9952),
  night(0xff0e192e, 0xff1b2a50, 0xff51487c, 0xffbcb6ff);

  const _Sky(this.zenith, this.middle, this.horizon, this.light);
  final int zenith, middle, horizon, light;

  static _Sky at(int hour) => switch (hour) {
        >= 6 && < 11 => dawn,
        >= 11 && < 18 => day,
        >= 18 && < 21 => sunset,
        _ => night,
      };
}

class _Landscape extends CustomPainter {
  const _Landscape(this.sky);
  final _Sky sky;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final unit = math.min(w, h).clamp(260.0, 520.0);
    final night = sky == _Sky.night;
    final light = Color(sky.light);
    final bounds = Offset.zero & size;
    canvas.drawRect(
        bounds,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(sky.zenith),
              Color(sky.middle),
              Color(sky.horizon),
              const Color(0xff132432)
            ],
            stops: const [0, .55, .87, 1],
          ).createShader(bounds));

    // Keep the bright details out of the middle, where lesson labels pass.
    final orb = Offset(w - unit * .079, h * .51);
    final halo = Rect.fromCircle(center: orb, radius: unit * .32);
    canvas.drawRect(
        halo,
        Paint()
          ..shader = RadialGradient(colors: [
            light.withValues(alpha: night ? .29 : .34),
            light.withValues(alpha: .08),
            light.withValues(alpha: 0),
          ], stops: const [
            0,
            .5,
            1
          ]).createShader(halo));

    if (night || sky == _Sky.sunset) _stars(canvas, size);
    _orb(canvas, orb, unit * (night ? .049 : .041), night);
    final cloud = night ? const Color(0xff818cda) : const Color(0xffcbefff);
    _cloud(canvas, Offset(w - unit * .18, orb.dy + unit * .072), unit * .24,
        cloud.withValues(alpha: night ? .13 : .28));
    _cloud(canvas, Offset(-unit * .07, h * .58), unit * .31,
        cloud.withValues(alpha: night ? .09 : .20));
    _cloud(canvas, Offset(w - unit * .25, h * .70), unit * .31,
        light.withValues(alpha: .075));
    _hills(canvas, size, unit);

    canvas.drawRect(
        bounds,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Colors.transparent,
              Color(0x53102030),
              Color(0x53102030),
              Colors.transparent
            ],
            stops: [0, .27, .73, 1],
          ).createShader(bounds));
  }

  void _orb(Canvas c, Offset center, double radius, bool night) {
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(radius);
    const disc = Rect.fromLTWH(-1, -1, 2, 2);
    final paint = Paint();
    if (night) {
      final crescent = Path.combine(
          PathOperation.difference,
          Path()..addOval(disc),
          Path()..addOval(const Rect.fromLTWH(-.37, -1.35, 1.81, 1.81)));
      c.drawPath(
          crescent,
          paint
            ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xffe9ebff),
                  Color(0xffa29afa),
                  Color(0xff8e82db)
                ]).createShader(disc));
      paint.shader = null;
      paint.color = const Color(0x47716bcc);
      for (final (x, y, r) in [
        (-.68, .15, .12),
        (-.46, .47, .07),
        (.06, .69, .11)
      ]) {
        c.drawCircle(Offset(x, y), r, paint);
      }
      _spark(c, const Offset(.54, -.25), .23, const Color(0xffffdf95));
      _spark(c, const Offset(1.04, -.81), .12, const Color(0xffe1d9ff));
    } else {
      paint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = .14
        ..color = Color(sky.light).withValues(alpha: .7);
      for (var i = 0; i < 12; i++) {
        c.drawLine(
            const Offset(1.22, 0), Offset(i.isEven ? 1.52 : 1.38, 0), paint);
        c.rotate(math.pi / 6);
      }
      c.drawCircle(
          Offset.zero,
          1,
          Paint()
            ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [const Color(0xfffff1a1), Color(sky.light)])
                .createShader(disc));
      c.drawArc(
          const Rect.fromLTWH(-.76, -.76, 1.52, 1.52),
          3.58,
          .82,
          false,
          paint
            ..color = const Color(0x99ffffff)
            ..strokeWidth = .11);
    }
    c.restore();
  }

  void _spark(Canvas c, Offset center, double r, Color color) {
    c.save();
    c.translate(center.dx, center.dy);
    c.drawPath(
        Path()
          ..moveTo(0, -r)
          ..quadraticBezierTo(0, 0, .82 * r, 0)
          ..quadraticBezierTo(0, 0, 0, r)
          ..quadraticBezierTo(0, 0, -.82 * r, 0)
          ..quadraticBezierTo(0, 0, 0, -r),
        Paint()..color = color);
    c.restore();
  }

  void _stars(Canvas c, Size size) {
    final rng = math.Random(61);
    final paint = Paint();
    final opacity = sky == _Sky.night ? 1.0 : .38;
    for (int i = 0; i < 88; i++) {
      final x = rng.nextDouble(), y = rng.nextDouble() * .8;
      final pos = Offset(x * size.width, y * size.height);
      final edge = x < .22 || x > .78;
      final tint =
          i % 4 == 0 ? const Color(0xffffe6ac) : const Color(0xffd8e4ff);
      final color = tint.withValues(
          alpha: opacity * (edge ? .32 + .44 * rng.nextDouble() : .22));
      if (edge && i % 5 == 0) {
        _spark(c, pos, 2 + rng.nextDouble() * 2.8, color);
      } else {
        c.drawCircle(pos, .45 + .7 * rng.nextDouble(), paint..color = color);
      }
    }
  }

  void _cloud(Canvas c, Offset origin, double width, Color color) {
    c.save();
    c.translate(origin.dx, origin.dy);
    c.scale(width / 100);
    c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(0, -8, 14, -8)
          ..cubicTo(17, -21, 28, -24, 38, -19)
          ..cubicTo(46, -40, 74, -35, 76, -14)
          ..quadraticBezierTo(96, -16, 100, 0)
          ..close(),
        Paint()..color = color);
    c.drawRRect(RRect.fromLTRBR(28, 4, 77, 6.5, const Radius.circular(2)),
        Paint()..color = color);
    c.restore();
  }

  void _hills(Canvas c, Size size, double unit) {
    final w = size.width, h = size.height;
    final night = sky == _Sky.night;
    final far = night ? const Color(0xff30365f) : const Color(0xff29516b);
    final near = night ? const Color(0xff202b49) : const Color(0xff1b3948);
    final paint = Paint();
    c.drawPath(
        Path()
          ..moveTo(0, h * .73)
          ..cubicTo(w * .14, h * .7, w * .24, h * .88, w * .44, h * .84)
          ..cubicTo(w * .68, h * .8, w * .79, h * .69, w, h * .72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        paint..color = far);
    c.drawPath(
        Path()
          ..moveTo(0, h * .85)
          ..cubicTo(w * .18, h * .71, w * .45, h * .83, w * .64, h * .88)
          ..quadraticBezierTo(w * .81, h * .89, w, h * .79)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        paint..color = near);
    const base = Color(0xff131f23);
    c.drawPath(
        Path()
          ..moveTo(0, h * .855)
          ..cubicTo(w * .21, h * .86, w * .36, h * 1.02, w * .7, h * .92)
          ..quadraticBezierTo(w * .88, h * .84, w, h * .85)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        paint..color = base);
    final pine = Path()
      ..moveTo(0, -1)
      ..lineTo(.17, -.65)
      ..lineTo(.105, -.65)
      ..lineTo(.225, -.36)
      ..lineTo(.15, -.36)
      ..lineTo(.28, -.07)
      ..lineTo(.045, -.07)
      ..lineTo(.045, 0)
      ..lineTo(-.045, 0)
      ..lineTo(-.045, -.07)
      ..lineTo(-.28, -.07)
      ..lineTo(-.15, -.36)
      ..lineTo(-.225, -.36)
      ..lineTo(-.105, -.65)
      ..lineTo(-.17, -.65)
      ..close();
    for (final (x, y, scale) in [
      (.02, .884, .19),
      (.09, .89, .13),
      (.17, .904, .08),
      (.82, .905, .1),
      (.9, .885, .15),
      (.98, .88, .23)
    ]) {
      c.save();
      c.translate(x * w, y * h);
      c.scale(scale * unit);
      c.drawPath(pine, paint);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => oldDelegate.sky != sky;
}
