part of 'reward_art.dart';

double _phase(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0.0, 1.0);

/// The heavy haptic lands 170 ms into the 1650 ms reveal.
const _impact = .103;

class RevealChest extends ChestArt {
  RevealChest(super.kind, {required super.hold, required super.open});

  @override
  void paint(Canvas canvas, Size size) {
    final t = open;
    final charge = t == 0 ? hold : 1 - _phase(t, _impact, .19);
    final lift = Curves.easeOutBack.transform(_phase(t, _impact, .32));
    final bounce = math.sin(math.pi * _phase(t, _impact, .35));
    final shake = math.sin(hold * hold * 47) * charge;
    final gold = kind == Chest.gold;
    final teal = kind == Chest.epic;
    final dark = gold
        ? 0xffaf4614
        : teal
            ? 0xff006582
            : 0xff49339d;
    final body = gold
        ? 0xfff77a1c
        : teal
            ? 0xff03a3b1
            : 0xff7956e8;
    final cap = gold
        ? 0xffffad27
        : teal
            ? 0xff1ad4c1
            : 0xffa682ff;
    final gloss = gold
        ? 0xffffcf50
        : teal
            ? 0xff75f6d7
            : 0xffcebaff;
    final paint = Paint();
    void box(double x, double y, double w, double h, double r, int color) =>
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
            paint..color = Color(color));
    void sparkle(double x, double y, double r) => canvas.drawPath(
        star(Offset(x, y), r, points: 4, inset: .39), paint..color = _white);

    canvas.save();
    canvas.scale(size.width / 300);
    canvas.translate(150, 236 + 18 * lift);
    canvas.drawOval(
        Rect.fromCenter(
            center: const Offset(0, 4), width: 218 - 36 * bounce, height: 23),
        paint..color = Colors.black26);
    canvas.translate(4 * shake, -20 * bounce);
    canvas.rotate(.038 * shake);
    canvas.scale(1 + .065 * charge - .1 * lift,
        1 - .13 * charge + .13 * bounce - .1 * lift);
    // Hinged shell folds back, exposing the inset and bright rim.
    canvas.save();
    canvas.translate(0, -88 - 36 * lift);
    canvas.scale(1 - .09 * lift, 1 - .29 * lift);
    box(-107, -85, 214, 103, 42, cap);
    box(-93, -82, 186, 33, 17, gloss);
    box(-107, -45, 214, 48, 6, cap);
    for (final x in [-83.0, 53.0]) {
      box(x, -87, 30, 92, 15, 0xffffdf57);
      box(x + 4, -84, 20, 25, 10, 0xffffef91);
    }
    if (lift > 0) {
      final inset = lift.clamp(0.0, 1.0);
      box(-94, -69 * inset, 188, 71 * inset, 28, dark);
      box(-85, -58 * inset, 170, 60 * inset, 22, body);
    }
    canvas.restore();
    box(-102, -88, 204, 92, 25, dark);
    box(-102, -90, 204, 80, 23, body);
    for (final x in [-83.0, 53.0]) {
      box(x, -89, 30, 85, 13, 0xffffbb21);
      box(x, -88, 30, 78, 12, 0xffffdf57);
    }
    if (lift > 0) {
      box(-107, -91 - 42 * lift, 214, 48 * lift, 17, 0xffffcd37);
      box(-98, -89 - 36 * lift, 196, 40 * lift, 13, 0xfffffaaf);
      final rise = Curves.easeOutBack.transform(_phase(t, .13, .48));
      final radius = 48 * rise;
      final y = -104 - 146 * rise;
      // Side gems land on the rim, rebound, then merge into the wallet gem.
      for (int i = 0; i < 6; i++) {
        final u = _phase(t, .15 + (i ~/ 2) * .048, .82 + (i ~/ 2) * .05);
        if (u <= 0 || u >= 1) continue;
        final side = i.isEven ? -1 : 1;
        final arc = _phase(u, 0, .55);
        final rebound = _phase(u, .55, .8);
        final merge = Curves.easeIn.transform(_phase(u, .8, 1));
        final x = side *
            (52 + 15 * (i ~/ 2)) *
            Curves.easeOut.transform(arc) *
            (1 - merge);
        final height = 4 * arc * (1 - arc) * (65 + 8 * i) +
            4 * rebound * (1 - rebound) * 22;
        canvas.save();
        canvas.translate(x, (-130 - height) * (1 - merge) + y * merge);
        canvas.rotate(side * (.48 - .85 * arc + .54 * rebound));
        _diamond(canvas, Offset.zero,
            (13.0 + (i % 3) * 2) * math.min(1.0, u * 8) * (1 - merge));
        canvas.restore();
      }
      _diamond(canvas, Offset(0, y), radius);
      sparkle(-radius * .64, y - radius * .55, radius * .31);
      sparkle(radius * 1.24, y - radius * .28, radius * .18);
      sparkle(-radius * 1.32, y + radius * .34, radius * .14);
    }
    box(-113, -99, 226, 28, 10, 0xffd8710b);
    box(-114, -104, 228, 26, 10, 0xffffbc21);
    box(-114, -104, 228, 15, 8, 0xffffe779);
    if (charge > 0) {
      box(-110, -95, 220, 3 + 7 * charge, 5,
          ((255 * charge).round() << 24) | 0xffffff);
    }
    if (charge > .15) {
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, 1);
        final crack = Path()
          ..moveTo(60, -86)
          ..lineTo(72, -68)
          ..lineTo(63, -57)
          ..lineTo(83, -38)
          ..lineTo(79, -20);
        final line = crack.computeMetrics().first;
        canvas.drawPath(
            line.extractPath(0, line.length * charge),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2 + 3 * charge
              ..color = const Color(0xfffffbc3));
        canvas.restore();
      }
    }
    canvas.translate(0, -86);

    for (final (dy, r, color) in [
      (6.0, 39.0, 0xffc15c12),
      (0.0, 39.0, 0xffffed8e),
      (0.0, 28.0, 0xffffae19)
    ]) {
      canvas.drawCircle(Offset(0, dy), r, paint..color = Color(color));
    }
    canvas.rotate(math.pi * .5 * _phase(t, .02, .29));
    sparkle(0, 0, 22 + 4 * charge);
    canvas.restore();

    // A short bloom over the latch ties the shock wave to the lid.
    final light = _phase(t, .093, .13) * (1 - _phase(t, .13, .26));
    if (light == 0) return;
    canvas.save();
    final center = size.center(Offset.zero);
    final radius = size.width * (.12 + .49 * _phase(t, .093, .26));
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _white.withValues(alpha: light),
              _cream.withValues(alpha: light * .74),
              _cream.withValues(alpha: 0)
            ],
          ).createShader(bounds));
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, .34);
    canvas.drawPath(
        star(Offset.zero, size.width * .58 * light, points: 4, inset: .15),
        paint..color = _white.withValues(alpha: light));
    canvas.restore();
  }
}

class ChestBurst extends CustomPainter {
  ChestBurst(this.t, this.charge, this.origin, this.extent);
  final double t, charge, extent;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final u = _phase(t, _impact, .68);
    final wave = Curves.easeOutCubic.transform(u);
    final flash = (1 - _phase(t, _impact, .31)) * _phase(t, .08, .12);
    final radius = size.longestSide;
    final paint = Paint();
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final halo = Rect.fromCircle(
        center: Offset.zero,
        radius: extent * (.73 + .23 * charge + .45 * flash));
    canvas.drawCircle(
        Offset.zero,
        halo.width / 2,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xffffec83)
                .withValues(alpha: .24 + .38 * charge + .35 * flash),
            const Color(0xffffec83).withValues(alpha: 0)
          ]).createShader(halo));
    if (u > 0 && u < 1) {
      canvas.drawCircle(
          Offset.zero,
          radius * wave,
          paint
            ..color = const Color(0xffffba2c).withValues(alpha: .23 * (1 - u)));
    }
    for (int i = 0; i < 16; i++) {
      final a = i * math.pi / 8 + .18 * wave;
      final length = radius * (i.isEven ? 1 : .68);
      canvas.drawPath(
          Path()
            ..addPolygon([
              Offset.zero,
              Offset.fromDirection(a - .08, length),
              Offset.fromDirection(a + .08, length)
            ], true),
          paint..color = _white.withValues(alpha: .045 + .16 * flash));
    }
    if (u > 0 && u < 1) {
      canvas.drawCircle(
          Offset.zero,
          extent * (.14 + wave * .92),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 18 * (1 - u)
            ..color = _cream.withValues(alpha: .8 * (1 - u)));
    }
    for (int i = 0; i < 38; i++) {
      final v = _phase(t, _impact + (i % 4) * .018, .65 + (i % 8) * .046);
      if (v == 0 || v == 1) continue;
      final a = i * 2.4;
      final p = Offset.fromDirection(
          a,
          extent *
              (.31 +
                  (.23 + (i % 7) * .108) * Curves.easeOutCubic.transform(v)));
      canvas.save();
      canvas.translate(p.dx, p.dy + extent * (.84 * v * v - .52 * v));
      canvas.rotate(a + 5 * v);
      canvas.scale(math.min(1.0, (1 - v) * 3));
      paint.color = const [
        _cream,
        _white,
        Color(0xff46f4dd),
        Color(0xffffba2c),
        Color(0xffff8681)
      ][i % 5];
      if (i % 3 == 0) {
        canvas.drawPath(
            star(Offset.zero, 10 + i % 6, points: 4, inset: .36), paint);
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(-3, -8, 6, 16), const Radius.circular(3)),
            paint);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ChestBurst oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.charge != charge ||
      oldDelegate.origin != origin ||
      oldDelegate.extent != extent;
}

/// One clock drives the position, the wallet count and each chime.
class DiamondDelivery {
  DiamondDelivery(this.amount, this.balance, this.source);
  final int amount, balance;
  final Offset source;

  // Large packs travel in batches so the flight stays under two seconds.
  int get count => amount > 25 ? 15 : amount;
  int get spacing => count <= 10 ? 100 : 65;
  static const travel = 530;
  int get duration => travel + (count - 1) * spacing + 200;
  int landed(int ms) =>
      ms < travel ? 0 : math.min(count, 1 + (ms - travel) ~/ spacing);
  int valueAt(int ms) => count == 0
      ? balance
      : balance - amount + (amount * landed(ms) / count).round();
  double impact(int ms) {
    final n = landed(ms);
    if (n == 0) return 0;
    final age = ms - travel - (n - 1) * spacing;
    return math.sin(math.pi *
        _phase(age.toDouble(), 0, n == count ? 200 : spacing.toDouble()));
  }
}

class WalletDiamondFlight extends CustomPainter {
  WalletDiamondFlight(this.delivery, this.ms, this.target);
  final DiamondDelivery delivery;
  final int ms;
  final GlobalKey target;

  @override
  void paint(Canvas canvas, Size size) {
    final box = target.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final end = box.localToGlobal(box.size.center(Offset.zero));
    if (!end.isFinite) return;
    final start = delivery.source;
    final paint = Paint()..strokeCap = StrokeCap.round;
    final radius = math.min(size.width * .22, 95.0);
    final pulse = delivery.impact(ms);
    if (ms >= DiamondDelivery.travel) {
      final rise = _phase(ms.toDouble(), DiamondDelivery.travel.toDouble(),
          delivery.duration.toDouble());
      final opacity = _phase(rise, 0, .11) * (1 - _phase(rise, .68, 1));
      final label = TextPainter(
          text: TextSpan(
              text: '+${delivery.amount}',
              style: TextStyle(
                  fontFamily: 'IziRounded',
                  fontSize: AppFontSize.md,
                  fontWeight: FontWeight.w700,
                  color: _white.withValues(alpha: opacity))),
          textDirection: TextDirection.ltr)
        ..layout();
      final beside = end.dy < 150 && end.dx + 110 + label.width < size.width;
      final x = (beside ? end.dx + 92 : end.dx - label.width / 2)
          .clamp(10.0, math.max(10.0, size.width - label.width - 10))
          .toDouble();
      final y = beside
          ? math.max(6.0, end.dy - 6 - 14 * rise)
          : end.dy > 150
              ? end.dy - 46 - 18 * rise
              : end.dy + 40 - 14 * rise;
      final rect =
          Rect.fromLTWH(x - 8, y - 3, label.width + 16, label.height + 6);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)),
          paint..color = const Color(0xff00639d).withValues(alpha: opacity));
      label.paint(canvas, Offset(x, y));
      label.dispose();
    }
    if (pulse > 0) {
      for (var j = 0; j < 5; j++) {
        final p =
            end + Offset.fromDirection(j * 2 * math.pi / 5, 14 + 9 * pulse);
        canvas.drawPath(star(p, 4 * pulse, points: 4, inset: .35),
            paint..color = const Color(0xffffc32b));
      }
    }
    for (int i = delivery.landed(ms); i < delivery.count; i++) {
      final t = (ms - i * delivery.spacing) / DiamondDelivery.travel;
      if (t <= 0) break;
      final side = i.isEven ? 1.0 : -1.0;
      final spread = side * radius * (.55 + (i * 7 % 5) * .11);
      Offset at(double u) {
        final v = Curves.easeInQuad.transform(u);
        final arc = math.sin(math.pi * u);
        return Offset.lerp(start, end, v)! +
            Offset(spread * arc, arc * (26 + 12 * (i % 3)));
      }

      final pos = at(t);
      final r = (17 + 3 * math.sin(math.pi * t) - 7 * t) * math.min(1.0, t * 7);
      for (var j = 1; j <= 4; j++) {
        final tail = at(math.max(0.0, t - .024 * j));
        canvas.drawCircle(
            tail,
            r * (.63 - .115 * j),
            paint
              ..color =
                  const Color(0xff66e6ff).withValues(alpha: .64 - .12 * j));
      }
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(side * .32 * math.sin(math.pi * t));
      _diamond(canvas, Offset.zero, r);
      canvas.drawPath(
          star(Offset(-r * .46, -r * .47), r * .3, points: 4, inset: .32),
          paint..color = _white);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(WalletDiamondFlight oldDelegate) =>
      delivery != oldDelegate.delivery ||
      ms != oldDelegate.ms ||
      target != oldDelegate.target;
}
