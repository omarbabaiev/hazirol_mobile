import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

part 'chest_reveal_art.dart';

enum Chest {
  wood('Taxta', 10, Color(0xffdf7739), Color(0xff743523), Sfx.chestOpen),
  silver('Gümüş', 25, Color(0xffafdafa), Color(0xff385b92), Sfx.star2),
  gold('Qızıl', 50, Color(0xffffb712), Color(0xffb14a14), Sfx.diamondCollect),
  epic('Epik', 100, Color(0xffac69ff), Color(0xff4a1c96), Sfx.xpGain),
  legendary(
      'Əfsanəvi', 200, Color(0xff26c8ff), Color(0xff133a9c), Sfx.lessonPerfect);

  const Chest(this.label, this.diamonds, this.light, this.dark, this.sound);
  final String label;
  final int diamonds;
  final Color light, dark;
  final Sfx sound;
  bool get bonus => this == gold || this == epic || this == legendary;
}

const _white = Colors.white;
const _gold = Color(0xffffc023);
const _honey = Color(0xffdf7804);
const _cream = Color(0xfffff7a9);

Path star(Offset center, double size, {int points = 5, double inset = .5}) {
  return Path()
    ..addPolygon([
      for (int i = 0; i < points * 2; i++)
        center +
            Offset.fromDirection(i * math.pi / points - math.pi / 2,
                size * (i.isEven ? 1 : inset))
    ], true);
}

Paint _shade(Rect rect, Color top, Color bottom) => Paint()
  ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom]).createShader(rect);

void _diamond(Canvas canvas, Offset p, double r) {
  if (r <= 0) return;
  canvas.save();
  canvas.translate(p.dx, p.dy);
  canvas.scale(r / 16);
  void facet(int color, List<Offset> points) {
    canvas.drawPath(
        Path()..addPolygon(points, true), Paint()..color = Color(color));
  }

  const a = Offset(-15, -4),
      b = Offset(-9, -13),
      c = Offset(9, -13),
      d = Offset(15, -4),
      e = Offset(0, 14);
  const left = Offset(-6, -4), right = Offset(6, -4), top = Offset(0, -13);
  facet(0xff0069b4, [a, b, c, d, e]);
  facet(0xff15bfff, [a, b, c, d, left]);
  facet(0xff70e7ff, [left, right, e]);
  facet(0xff2199f6, [a, left, e]);
  facet(0xffe1fdff, [a, b, top, left]);
  facet(0xffa5f0ff, [left, top, right]);
  facet(0xff00a6ed, [top, c, d, right]);
  canvas.restore();
}

/// The lid pivots around the back rim. The reward travels between the
/// raised lid and the front panel, so it stays occluded until it clears it.
class ChestArt extends CustomPainter {
  ChestArt(this.kind, {this.open = 0, this.hold = 0, this.mascot = false});
  final bool mascot;
  final Chest kind;
  final double open, hold;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300, size.height / 300);
    final light = kind.light, dark = kind.dark;
    final trim = kind == Chest.silver ? const Color(0xffecfcff) : _cream;
    final metal = kind == Chest.silver ? const Color(0xff7bb1ed) : _gold;
    final rim = kind == Chest.silver ? const Color(0xff426aa6) : _honey;
    final lid = Curves.easeOutBack.transform((open * 2.6).clamp(0, 1));
    final rise =
        Curves.easeOutCubic.transform(((open - .12) * 1.65).clamp(0, 1));
    final glow = math.max(hold, rise);
    void box(double x, double y, double w, double h, double radius, Color a,
        Color b) {
      final rect = Rect.fromLTWH(x, y, w, h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)),
          _shade(rect, a, b));
    }

    void rivet(double x, double y) {
      canvas.drawCircle(Offset(x, y + 2), 4, Paint()..color = rim);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = trim);
    }

    canvas.drawOval(const Rect.fromLTWH(44, 244, 212, 22),
        Paint()..color = Colors.black.withValues(alpha: .15));
    canvas.save();
    canvas.translate(150, 249);
    canvas.rotate(.055 * hold * math.sin(hold * 48));
    canvas.scale(1 + .05 * hold, 1 - .06 * hold);
    canvas.translate(-150, -249);
    for (final x in [54.0, 202.0]) {
      box(x, 226, 44, 29, 10, dark, dark);
    }
    box(39, 134, 222, 112, 24, light, dark);
    box(44, 139, 212, 99, 19, trim, rim);
    box(52, 145, 196, 85, 12, dark, dark);
    if (kind == Chest.legendary || kind == Chest.epic) {
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(150, 155);
        canvas.scale(side, 1);
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
              Path()
                ..moveTo(90, i * 17.0)
                ..quadraticBezierTo(133, 8 + i * 14, 145 - i * 6, -39 + i * 34)
                ..lineTo(91, -20 + i * 20)
                ..close(),
              _shade(const Rect.fromLTWH(90, -40, 50, 86), trim,
                  kind == Chest.legendary ? _gold : light));
        }
        canvas.restore();
      }
    }
    canvas.save();
    canvas.translate(150, 136);
    canvas.scale(1 - .09 * lid, 1 + .35 * lid);
    canvas.translate(-150, -136 - 24 * lid);
    box(35, 65, 230, 100, 34, dark, dark);
    box(39, 66, 222, 92, 31, trim, rim);
    box(47, 73, 206, 79, 24, light, dark);
    box(50, 76, 200, 64, 22, Color.lerp(light, _white, .28)!, light);
    for (final x in [70.0, 204.0]) {
      box(x, 68, 26, 86, 8, rim, rim);
      box(x, 68, 23, 82, 7, trim, metal);
      rivet(x + 12, 130);
    }
    box(103, 82, 83, 6, 3, Colors.white54, Colors.white30);
    if (kind == Chest.wood) {
      for (final y in [100.0, 120.0]) {
        box(98, y, 104, 3, 2, dark, dark);
      }
    } else {
      canvas.drawPath(
          star(const Offset(150, 115), 21, points: kind == Chest.gold ? 5 : 4),
          Paint()..color = trim);
    }
    if (lid > 0) {
      box(45, 151 - 75 * lid, 210, 7 + 75 * lid, 18, dark,
          Color.lerp(dark, Colors.black, .32)!);
    }
    canvas.restore();
    if (glow > 0) {
      final rect = Rect.fromCenter(
          center: const Offset(150, 145), width: 265, height: 30 + 190 * glow);
      canvas.drawOval(
          rect,
          Paint()
            ..shader = RadialGradient(colors: [
              _white.withValues(alpha: glow),
              trim.withValues(alpha: glow * .78),
              trim.withValues(alpha: 0)
            ]).createShader(rect));
    }
    if (rise > 0) {
      for (final i in [-1, 1, if (!kind.bonus) 0]) {
        _diamond(
            canvas,
            Offset(150 + i * (mascot ? 122 : 59) * rise,
                175 - rise * (126 - i.abs() * 28)),
            (i == 0 ? 32 : 20) * rise);
      }
    }
    box(38, 154, 224, 86, 16, metal, rim);
    box(48, 164, 204, 66, 10, light, dark);
    for (final x in [70.0, 204.0]) {
      box(x, 159, 25, 76, 5, trim, metal);
      rivet(x + 12, 214);
    }
    box(35, 150, 230, 17, 7, trim, metal);
    box(35, 145, 230, 7, 3, dark, dark);
    if (hold > 0) {
      box(37, 145, 226, 7, 3, trim.withValues(alpha: hold),
          _white.withValues(alpha: hold));
    }
    box(118, 131, 64, 70, 17, rim, rim);
    box(118, 127, 64, 68, 17, trim, metal);
    box(125, 134, 50, 54, 13, metal, rim);
    if (kind.bonus) {
      canvas.drawPath(star(const Offset(150, 161), 23, points: 4, inset: .64),
          Paint()..color = trim);
      canvas.drawPath(
          star(const Offset(150, 161), 16, points: 4, inset: .64),
          Paint()
            ..color = kind == Chest.gold ? const Color(0xffed4274) : light);
    } else {
      canvas.drawCircle(const Offset(150, 156), 10, Paint()..color = dark);
      box(144, 156, 12, 20, 4, dark, dark);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ChestArt oldDelegate) =>
      oldDelegate.mascot != mascot ||
      oldDelegate.kind != kind ||
      oldDelegate.open != open ||
      oldDelegate.hold != hold;
}

class RewardSky extends CustomPainter {
  RewardSky(this.phase, this.progress,
      {this.active = true, this.chest, this.tint = _cream});
  final double phase, progress;
  final bool active;
  final Chest? chest;
  final Color tint;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .48;
    canvas.translate(center.dx, center.dy);
    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [
            tint.withValues(alpha: active ? .52 : .25),
            tint.withValues(alpha: 0)
          ]).createShader(rect));
    for (int i = 0; i < 14; i++) {
      final angle = i * math.pi / 7 + phase * math.pi * 2 / 14;
      canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineToOffset(Offset.fromDirection(angle, radius))
            ..lineToOffset(Offset.fromDirection(angle + .19, radius))
            ..close(),
          Paint()
            ..shader = RadialGradient(
                    colors: [_white.withValues(alpha: .21), Colors.transparent])
                .createShader(rect));
    }
    for (int i = 0; i < 20; i++) {
      final angle = i * 2.4;
      final drift = math.sin(math.pi * 2 * phase + i);
      final p = Offset.fromDirection(
          angle, radius * (.63 + .09 * (i % 4) + .06 * drift));
      canvas.drawPath(star(p, 4 + drift * 3, points: 4, inset: .3),
          Paint()..color = _white.withValues(alpha: .7));
    }
    if (!active) return;
    if (chest == Chest.legendary && progress < .55) {
      for (final sign in [-1, 1]) {
        canvas.save();
        canvas.scale(sign * radius / 180, radius / 180);
        canvas.drawPath(
            Path()
              ..moveTo(40, -55)
              ..lineTo(170, -210)
              ..lineTo(123, -125)
              ..lineTo(160, -134)
              ..lineTo(68, 0)
              ..lineTo(101, -72)
              ..close(),
            Paint()
              ..color =
                  _white.withValues(alpha: math.sin(math.pi * progress / .55)));
        canvas.restore();
      }
    }
    final particles = chest == null ? 32 : 12 + chest!.index * 9;
    for (int i = 0; i < particles; i++) {
      final t = ((progress - i % 5 * .05) * 1.25).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final p = Offset.fromDirection(i * 2.4,
              radius * (1.25 + i % 4 * .15) * Curves.easeOut.transform(t)) +
          Offset(0, radius * t * t * .75);
      // Keep the lower text area clear as the paper falls.
      final fade =
          (1 - t) * ((center.dy - p.dy) / (radius * .3)).clamp(0.0, 1.0);
      if (chest == null && fade == 0) continue;
      if (chest != null && i % 3 == 0) {
        _diamond(canvas, p, 14 * (1 - t));
      } else {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(i + t * 7);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: 6, height: 12),
                const Radius.circular(3)),
            Paint()
              ..color = [
                tint,
                _white,
                const Color(0xff68ffd8),
                const Color(0xffff8dcc)
              ][i % 4]
                  .withValues(alpha: chest == null ? fade : 1 - t));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(RewardSky oldDelegate) => true;
}

extension on Path {
  Path lineToOffset(Offset o) {
    lineTo(o.dx, o.dy);
    return this;
  }
}

/// Diamond streams converge on the balance below the central illustration.
class BalanceFlight extends CustomPainter {
  BalanceFlight(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 10; i++) {
      final t = ((progress - i * .045) / .58).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final arc = math.sin(math.pi * t);
      final p = Offset(
          size.width * (.5 + (i.isOdd ? 1 : -1) * arc * (.24 + .04 * (i % 4))),
          size.height * (.5 + .49 * t * t - .1 * arc));
      _diamond(canvas, p, 15 * math.min(1, arc * 4));
    }
  }

  @override
  bool shouldRepaint(BalanceFlight oldDelegate) =>
      progress != oldDelegate.progress;
}
