import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// The in-app steps and the iOS picture-in-picture clip share this timeline.
/// [seconds] is the position within one eight-second demonstration.
class WidgetPhone extends StatelessWidget {
  const WidgetPhone(
      {super.key,
      required this.seconds,
      this.android = false,
      this.offer = false,
      this.bonus = 0});
  final double seconds;
  final bool android;
  final bool offer;
  final int bonus;

  @override
  Widget build(BuildContext context) {
    final progress = offer
        ? 1.0
        : Curves.easeOutBack.transform(((seconds - 5.7) / .55).clamp(0.0, 1.0));
    final bounce = math.sin(seconds * math.pi);
    return ExcludeSemantics(
        child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
                width: 264,
                height: offer ? 328 : 496,
                child: Stack(children: [
                  Positioned.fill(
                      child: CustomPaint(
                          painter: _PhoneArt(seconds, android, offer))),
                  if (progress > 0)
                    Positioned(
                        left: 28,
                        top: offer ? 54 : 78,
                        child: Transform.scale(
                            scale: progress,
                            child: Container(
                              width: 132,
                              height: 132,
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xff720f56),
                                        Color(0xffed398b),
                                        Color(0xffffab66)
                                      ]),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Color(0x55362650),
                                        offset: Offset(0, 5),
                                        blurRadius: 8)
                                  ]),
                              child: Stack(
                                  alignment: Alignment.topCenter,
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned(
                                        top: 8,
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                  offer
                                                      ? Icons.bolt_rounded
                                                      : Icons
                                                          .local_fire_department_rounded,
                                                  color: AppColors.primary,
                                                  size: 26),
                                              Text(
                                                  offer ? '+$bonus' : 'HazırOl',
                                                  style: const TextStyle(
                                                      fontFamily: 'IziRounded',
                                                      fontSize: AppFontSize.lg,
                                                      height: 1.1,
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                            ])),
                                    Positioned(
                                        top: 34 + bounce * 2,
                                        child: Image.asset(
                                            'assets/images/izi_energy.png',
                                            width: 100,
                                            height: 100)),
                                    for (final x in [9.0, 104.0])
                                      Positioned(
                                          left: x,
                                          top: 61 + bounce * 5,
                                          child: Transform.scale(
                                              scale: 1 + .2 * bounce,
                                              child: const Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 19,
                                                  color: Color(0xffffedaf)))),
                                  ]),
                            ))),
                  if (offer)
                    const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 144,
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                              Color(0x00131f23),
                              AppColors.darkBackground
                            ])))),
                ]))));
  }
}

class _PhoneArt extends CustomPainter {
  const _PhoneArt(this.t, this.android, this.offer);
  final double t;
  final bool android, offer;

  @override
  void paint(Canvas canvas, Size size) {
    const slate = Color(0xff35505e),
        blue = Color(0xff49bcff),
        ink = Color(0xff15262e);
    final paint = Paint();
    void box(double x, double y, double w, double h, double r, Color color) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
          paint..color = color);
    }

    void label(String value, double x, double y, double font, Color color) {
      final painter = TextPainter(
          text: TextSpan(
              text: value,
              style: TextStyle(
                  color: color,
                  fontSize: font,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'IziRounded')),
          textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(
          canvas, Offset(x - painter.width / 2, y - painter.height / 2));
      painter.dispose();
    }

    void finger(double x, double y, double p) {
      final pulse = math.sin(p * math.pi);
      canvas.drawCircle(Offset(x, y), 23 + 9 * pulse,
          paint..color = blue.withValues(alpha: .3));
      canvas.drawCircle(Offset(x, y), 22 - 4 * pulse, paint..color = blue);
      canvas.drawCircle(Offset(x - 4, y - 4), 8, paint..color = Colors.white38);
    }

    canvas.clipRect(Offset.zero & size);
    box(6, 6, 252, 484, 44, offer ? const Color(0xff7791c6) : slate);
    box(14, 14, 236, 468, 36, offer ? const Color(0xffb6ccf4) : ink);
    final editing = !offer && t >= 1.35 && t < 5.8;
    final added = offer || t >= 5.8;
    for (var i = 0; i < 9; i++) {
      if (added && i % 3 < 2 && i < 6) continue;
      final x = 57.0 + 75 * (i % 3), y = (offer ? 82.0 : 106.0) + 75 * (i ~/ 3);
      canvas.save();
      canvas.translate(x, y);
      if (editing) canvas.rotate(.05 * math.sin(27 * t + i * 2));
      box(-28, -28, 56, 56, 13, offer ? const Color(0x32748cc3) : slate);
      if (editing && !android) {
        box(-32, -32, 15, 15, 9, const Color(0xff7292a4));
        box(-29, -25.5, 9, 2, 1, ink);
      }
      canvas.restore();
    }
    box(32, 408, 200, 54, 28, offer ? const Color(0xff8dacdb) : slate);
    if (offer) {
      canvas.drawPath(
          Path()
            ..moveTo(58, 14)
            ..lineTo(116, 14)
            ..lineTo(250, 148)
            ..lineTo(250, 206)
            ..close(),
          paint..color = Colors.white24);
      final length = 12 + 4 * math.sin(t * math.pi);
      for (var i = 0; i < 4; i++) {
        canvas.save();
        canvas.translate(221, 22);
        canvas.rotate(i * math.pi / 2);
        canvas.drawPath(
            Path()
              ..moveTo(-4, 0)
              ..lineTo(0, length)
              ..lineTo(4, 0)
              ..close(),
            paint..color = Colors.white);
        canvas.restore();
      }
      return;
    }
    if (t >= .24 && t < 1.5) finger(187, 359, (t - .24) / 1.26);
    if (editing) {
      final y = android ? 373.0 : 43.0;
      box(25, y - 14, 86, 28, 14, blue);
      label(android ? 'Vidcetlər' : 'Düzəliş', 68, y, AppFontSize.md, ink);
      if (!android) box(179, 30, 56, 26, 13, slate);
      if (t >= 2.48 && t < 3.12) finger(76, y + 6, (t - 2.48) / .64);
      if (t >= 3.08) {
        box(14, 14, 236, 468, 36, const Color(0xb0081118));
        final menu = t < 4.45 && !android;
        final top = menu
            ? 66.0
            : 200 +
                (1 - ((t - (android ? 3.08 : 4.45)) / .36).clamp(0.0, 1.0)) *
                    100;
        box(24, top, 216, 163, 20, slate);
        for (var i = 0; i < 3; i++) {
          box(31, top + 7 + 51 * i, 202, 46, 12,
              i == 0 ? blue : const Color(0xff4b697a));
          if (i > 0) {
            box(50, top + 26 + 51 * i, 118 - i * 19, 8, 4,
                const Color(0xff668496));
          }
        }
        label(menu ? '+ Vidcet əlavə et' : '+ HazırOl', 132, top + 30, AppFontSize.lg, ink);
        final start = menu ? 3.67 : 5.02;
        if (t >= start && t < start + .7) {
          finger(157, top + 36, (t - start) / .7);
        }
      }
    }
    if (t >= 6.4) {
      box(74, 323, 116, 46, 23, AppColors.primary);
      label('Hazırdır!', 132, 346, AppFontSize.lg, ink);
    }
  }

  @override
  bool shouldRepaint(_PhoneArt old) =>
      t != old.t || android != old.android || offer != old.offer;
}
