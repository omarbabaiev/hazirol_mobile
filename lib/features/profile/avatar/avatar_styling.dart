part of 'avatar_view.dart';

extension _Styling on _Illustration {
  static const gold = _Illustration.gold,
      navy = _Illustration.navy,
      ink = _Illustration.ink,
      ruby = _Illustration.ruby,
      white = Colors.white,
      mint = _Wardrobe.mint,
      violet = _Wardrobe.violet,
      pink = _Wardrobe.pink,
      sky = _Wardrobe.sky,
      coral = Color(0xffff506c);
  Color get sheen => Color.lerp(hair, white, .21)!;
  bool get covered => suit != 0 || const {1, 2}.contains(s[Feature.accessory]);

  void backLocks() {
    final low = dark(hair, .32);
    switch (cut) {
      case 14:
        if (!covered) {
          for (var i = 0; i < 11; i++) {
            final a = i * math.pi / 10;
            dot(120 + 81 * math.cos(a), 100 - 67 * math.sin(a), 29, low);
          }
        }
      case 16:
        box(32, 43, 176, 135, 45, low);
      case 17 || 25 || 26 || 27:
        box(34, 48, 172, 177, 52, low);
        both(() {
          if (cut == 17) {
            for (var i = 0; i < 5; i++) {
              dot(i.isEven ? 44 : 37, 92 + i * 29, 24, low);
            }
          }
          if (cut == 26) {
            box(32, 161, 35, 62, 17, violet);
            box(32, 168, 35, 31, 14, pink);
          }
        });
      case 18:
        both(() {
          shape(
              Path()
                ..moveTo(62, 71)
                ..cubicTo(3, 48, 33, 143, 6, 169)
                ..quadraticBezierTo(74, 166, 62, 71),
              low);
          line(38, 79, 50, 94, coral, 10);
        });
      case 19:
        shape(
            Path()
              ..moveTo(130, 50)
              ..cubicTo(206, -35, 213, 123, 230, 139)
              ..quadraticBezierTo(173, 128, 163, 68),
            low);
        line(151, 32, 176, 59, mint, 14);
      case 21:
        both(() {
          for (var i = 0; i < 3; i++) {
            final x = 33 + i * 12.0;
            final y = 184 + i * 12.0;
            line(x, 83, x, y, low, 14);
            box(x - 6, y - 21, 12, 9, 3, gold);
          }
        });
      case 24:
        if (!covered) {
          both(() {
            dot(54, 45, 30, low);
            for (var i = 0; i < 7; i++) {
              final a = i * math.pi * 2 / 7;
              dot(54 + 25 * math.cos(a), 45 + 24 * math.sin(a), 14, hair);
            }
            dot(54, 44, 21, hair);
          });
        }
    }
  }

  void frontLocks() {
    c.save();
    if (covered) {
      c.clipRRect(RRect.fromRectAndRadius(
          const Rect.fromLTWH(42, 35, 156, 210), const Radius.circular(51)));
    }
    final low = dark(hair, .33);
    // The base meets the skin underneath every fringe.
    shape(
        Path()
          ..moveTo(50, 109)
          ..cubicTo(22, 1, 218, 1, 190, 109)
          ..lineTo(174, 79)
          ..quadraticBezierTo(120, 62, 66, 79),
        low);
    switch (cut) {
      case 10:
        shape(
            Path()
              ..moveTo(51, 106)
              ..lineTo(32, 41)
              ..lineTo(72, 61)
              ..lineTo(65, 16)
              ..lineTo(101, 42)
              ..lineTo(124, 6)
              ..lineTo(139, 39)
              ..lineTo(179, 13)
              ..lineTo(172, 48)
              ..lineTo(207, 35)
              ..lineTo(189, 105)
              ..lineTo(170, 75)
              ..lineTo(73, 76),
            hair);
        line(113, 57, 124, 39, sheen, 6);
      case 11:
        box(86, 9, 68, 72, 32, hair);
        both(() {
          line(56, 78, 74, 68, sheen, 5);
          line(58, 88, 75, 78, sheen, 4);
        });
        shape(
            Path()
              ..moveTo(103, 51)
              ..quadraticBezierTo(99, 28, 122, 24),
            sheen,
            7);
      case 12 || 13 || 19 || 20 || 23:
        final end = switch (cut) { 13 => 98.0, 23 => 111.0, _ => 81.0 };
        shape(
            Path()
              ..moveTo(54, 78)
              ..cubicTo(23, 4, 138, 48, 166, 13)
              ..quadraticBezierTo(212, 73, 142, 80)
              ..quadraticBezierTo(99, end + 5, 65, 69),
            hair);
        shape(
            Path()
              ..moveTo(78, 54)
              ..quadraticBezierTo(98, 42, 142, 46),
            sheen,
            7);
        if (cut == 12) {
          line(55, 80, 75, 70, skin, 4);
          line(57, 88, 70, 81, skin, 3);
        }
        if (cut == 13) {
          for (var i = 0; i < 4; i++) {
            dot(79 + i * 28, 64 + i % 2 * 7, 21, hair);
          }
        }
        if (cut == 23) {
          shape(
              Path()
                ..moveTo(165, 32)
                ..quadraticBezierTo(129, 91, 51, 112)
                ..quadraticBezierTo(47, 58, 102, 52),
              hair);
          shape(
              Path()
                ..moveTo(70, 88)
                ..quadraticBezierTo(112, 74, 135, 50),
              sheen,
              6);
        }
        if (cut == 20) {
          for (var i = 0; i < 7; i++) {
            final x = 188.0 + i % 2 * 6;
            final y = 98.0 + i * 17;
            dot(x, y, 16, low);
            dot(x - 4, y, 12, hair);
          }
          box(177, 204, 29, 9, 4, gold);
          dot(191, 223, 11, hair);
        }
      case 14 || 24:
        for (var i = 0; i < 7; i++) {
          final dy = (i - 3).abs().toDouble();
          dot(48 + i * 24, 46 + dy * dy * 3, cut == 14 ? 26 : 21, hair);
          dot(48 + i * 24, 60 + dy * dy * 2, 19, hair);
        }
        for (var i = 0; i < 3; i++) {
          dot(73 + i * 23, 49 - i * 6, 6, sheen);
        }
      case 15 || 17 || 18 || 27:
        both(() {
          shape(
              Path()
                ..moveTo(120, 45)
                ..cubicTo(102, 9, 23, 42, 46, 112)
                ..quadraticBezierTo(110, 80, 120, 59),
              hair);
          shape(
              Path()
                ..moveTo(66, 71)
                ..quadraticBezierTo(75, 53, 98, 52),
              sheen,
              6);
          if (cut == 17) {
            shape(
                Path()
                  ..moveTo(60, 78)
                  ..cubicTo(24, 112, 83, 147, 43, 185)
                  ..quadraticBezierTo(27, 178, 30, 156)
                  ..quadraticBezierTo(10, 88, 60, 78),
                hair);
          }
          if (cut == 27) {
            for (var i = 0; i < 5; i++) {
              final x = 52.0 + i * 15;
              final y = 70.0 - i * 15 + i * i * 1.5;
              dot(x, y, 13, low);
              dot(x + 3, y - 3, 10, hair);
              line(x, y - 6, x + 5, y - 2, sheen, 3);
            }
          }
        });
      case 16 || 25 || 26:
        box(42, 34, 156, 51, 24, hair);
        both(() {
          final end = cut == 16 ? 163.0 : 199.0;
          shape(
              Path()
                ..moveTo(43, 68)
                ..lineTo(64, 74)
                ..lineTo(61, end)
                ..lineTo(36, end - 10)
                ..close(),
              hair);
          if (cut == 25) {
            for (var i = 0; i < 3; i++) {
              shape(
                  Path()
                    ..moveTo(42, 71 + i * 31)
                    ..quadraticBezierTo(58, 117 + i * 31, 25, 131 + i * 31)
                    ..lineTo(42, 78 + i * 31),
                  hair);
            }
          }
          if (cut == 26) box(36, 163, 25, 36, 10, pink);
          box(65, 55, 34, 7, 3, sheen);
        });
        if (cut == 16) {
          for (var i = 0; i < 5; i++) {
            box(70 + i * 21, 61, 18, 27, 7, hair);
          }
        }
      case 21:
        for (var i = 0; i < 8; i++) {
          final x = 50.0 + i * 20;
          final y = 32.0 + (i - 3.5).abs() * 6;
          line(x, y, x, 80 + i % 2 * 8, hair, 17);
          box(x - 4, y + 6, 5, 17, 2, sheen);
        }
      case 22:
        shape(
            Path()
              ..moveTo(47, 107)
              ..cubicTo(19, 37, 133, 2, 175, 38)
              ..lineTo(200, 69)
              ..lineTo(169, 61)
              ..lineTo(174, 81)
              ..lineTo(135, 65)
              ..lineTo(112, 88)
              ..lineTo(114, 67)
              ..lineTo(62, 99)
              ..lineTo(67, 80),
            hair);
        line(83, 58, 110, 44, sheen, 6);
    }
    c.restore();
  }

  Path heart(double x, double y, double r) => Path()
    ..moveTo(x, y + r)
    ..cubicTo(
        x - r * 1.75, y - r * .2, x - r * .65, y - r * 1.6, x, y - r * .72)
    ..cubicTo(x + r * .65, y - r * 1.6, x + r * 1.75, y - r * .2, x, y + r)
    ..close();

  void eyewear(int id) {
    final rim = switch (id) {
      6 || 9 || 13 => gold,
      7 => coral,
      8 => navy,
      10 => ruby,
      11 => sky,
      14 => mint,
      16 => violet,
      17 => gold,
      18 => white,
      19 => pink,
      _ => ink
    };
    if (id == 13) {
      shape(
          Path()
            ..moveTo(164, 133)
            ..quadraticBezierTo(193, 174, 151, 194),
          gold,
          3);
      shape(
          Path()
            ..addOval(
                Rect.fromCircle(center: const Offset(144, 117), radius: 25)),
          gold,
          5);
      line(129, 110, 136, 102, white, 4);
      return;
    }
    if (id == 15) {
      final visor = Path()
        ..moveTo(56, 97)
        ..quadraticBezierTo(120, 87, 184, 97)
        ..lineTo(175, 134)
        ..quadraticBezierTo(154, 149, 120, 132)
        ..quadraticBezierTo(86, 149, 65, 134)
        ..close();
      shape(visor, navy);
      shape(visor, mint, 5);
      line(75, 111, 161, 107, sky, 7);
      line(78, 123, 108, 122, white, 4);
      return;
    }
    if (id == 12) {
      box(53, 98, 134, 10, 1, ink);
      both(() {
        for (var i = 0; i < 4; i++) {
          box(62 + i * 5, 106 + i * 8, 53 - i * 6, 9, 0, ink);
        }
        for (var i = 0; i < 3; i++) {
          box(74 + i * 7, 105 + i * 7, 7, 7, 0, white);
        }
        box(89, 105, 7, 7, 0, white);
      });
      return;
    }
    box(114, 112, 12, 6, 3, rim);
    if (id == 6) box(100, 95, 40, 4, 2, gold);
    both(() {
      line(56, 106, 74, 109, rim, 5);
      final path = Path();
      switch (id) {
        case 6 || 19:
          path
            ..moveTo(117, 105)
            ..cubicTo(113, 92, 68, 86, 68, 109)
            ..cubicTo(65, 162, 120, 150, 117, 105)
            ..close();
        case 7:
          path.addPath(heart(94, 118, 24), Offset.zero);
        case 8:
          path
            ..moveTo(69, 107)
            ..lineTo(91, 89)
            ..lineTo(117, 101)
            ..lineTo(117, 132)
            ..lineTo(94, 145)
            ..lineTo(69, 132)
            ..close();
        case 10:
          path
            ..moveTo(117, 109)
            ..quadraticBezierTo(106, 98, 58, 90)
            ..quadraticBezierTo(65, 153, 104, 140)
            ..quadraticBezierTo(120, 136, 117, 109)
            ..close();
          dot(69, 100, 4, white);
        case 17:
          for (var i = 0; i < 10; i++) {
            final angle = i * math.pi / 5 - math.pi / 2;
            final r = i.isEven ? 30 : 19;
            final x = 91 + r * math.cos(angle), y = 117 + r * math.sin(angle);
            if (i == 0) {
              path.moveTo(x, y);
            } else {
              path.lineTo(x, y);
            }
          }
          path.close();
        default:
          path.addRRect(RRect.fromRectAndRadius(
              const Rect.fromLTWH(68, 93, 49, 49),
              Radius.circular(
                  switch (id) { 9 || 11 => 25, 16 => 17, _ => 9 })));
      }
      if (id == 11 || id == 19) {
        c.drawPath(
            path,
            Paint()
              ..shader = ui.Gradient.linear(
                  const Offset(90, 93),
                  const Offset(90, 144),
                  id == 11 ? [navy, sky, mint] : [violet, coral, gold],
                  const [0, .5, 1]));
      } else {
        shape(path, rim.withValues(alpha: id == 18 ? .24 : .12));
      }
      shape(path, rim, id == 9 ? 3 : 5);
      if (id == 14) shape(path, ink, 2);
      if (id != 17) line(77, 112, 86, 103, white.withValues(alpha: .8), 4);
    });
  }

  void accessory() {
    final id = s[Feature.accessory];
    if (id == 0 || (suit != 0 && isHeadAccessory(id))) return;
    switch (id) {
      case 1:
        dome(navy);
        dot(120, 10, 7, ruby);
        box(85, 60, 132, 19, 10, ruby);
        star(119, 41, 15, white);
      case 2:
        dome(violet);
        dot(120, 15, 14, pink);
        box(38, 48, 164, 31, 11, pink);
        for (var i = 0; i < 12; i++) {
          box(48 + i * 13, 52, 5, 23, 2, coral);
        }
        star(120, 63, 13, white);
      case 3:
        final band = Path()
          ..moveTo(36, 126)
          ..cubicTo(24, -11, 216, -11, 204, 126);
        shape(band, navy, 14);
        shape(band, sky, 5);
        both(() {
          box(19, 101, 34, 55, 14, navy);
          box(21, 108, 20, 39, 9, sky);
          box(25, 115, 7, 22, 3, white);
        });
      case 4:
        both(() {
          shape(
              Path()
                ..moveTo(61, 61)
                ..lineTo(48, 27)
                ..lineTo(87, 43)
                ..lineTo(96, 22)
                ..lineTo(120, 43)
                ..lineTo(120, 62),
              gold);
          dot(49, 26, 6, white);
          dot(96, 23, 6, white);
          dot(79, 52, 5, ruby);
        });
        box(58, 57, 124, 8, 4, gold);
        dot(120, 43, 15, gold);
        dot(120, 43, 10, mint);
      case 5:
        for (var i = -3; i <= 3; i++) {
          flower(120 + i * 24, 38.0 + 4 * i * i, 10, i.isEven ? white : coral);
        }
      case 6:
        shape(
            Path()
              ..moveTo(45, 71)
              ..quadraticBezierTo(120, 43, 195, 71),
            ruby,
            23);
        for (var i = -3; i <= 3; i++) {
          dot(120 + i * 21, 56.0 + i * i, 4, white);
        }
        shape(
            Path()
              ..moveTo(184, 69)
              ..lineTo(221, 44)
              ..lineTo(208, 73)
              ..lineTo(222, 92),
            coral);
        dot(192, 69, 12, ruby);
      case 7 || 10:
        if (id == 10) {
          both(() {
            shape(
                Path()
                  ..moveTo(42, 69)
                  ..lineTo(43, 7)
                  ..lineTo(93, 40),
                navy);
            shape(
                Path()
                  ..moveTo(53, 51)
                  ..lineTo(53, 29)
                  ..lineTo(75, 43),
                pink);
          });
        }
        final band = Path()
          ..moveTo(42, 93)
          ..cubicTo(56, 6, 184, 6, 198, 93);
        shape(band, id == 10 ? navy : mint, 12);
        if (id == 7) both(() => dot(64, 50, 8, white));
      case 8:
        c.save();
        c.translate(164, 52);
        c.rotate(.43);
        c.translate(-120, -223);
        bow(coral);
        c.restore();
      case 9:
        line(152, 54, 181, 67, gold, 7);
        line(150, 66, 175, 78, mint, 7);
      case 11:
        c.save();
        c.translate(170, 61);
        c.rotate(.44);
        c.translate(-120, 0);
        both(() {
          dot(108, -6, 12, violet);
          dot(110, 9, 9, pink);
          dot(105, -8, 4, white);
        });
        box(117, -12, 6, 24, 3, gold);
        c.restore();
      case 12:
        star(167, 58, 21, gold);
        star(145, 44, 10, white);
      default:
        both(() {
          dot(48, 143, 6, gold);
          line(48, 144, 48, 155, gold, 4);
          switch (id) {
            case 13:
              shape(
                  Path()
                    ..addOval(Rect.fromCircle(
                        center: const Offset(48, 161), radius: 13)),
                  gold,
                  5);
            case 14:
              dot(48, 160, 11, _Illustration.silver);
              dot(46, 157, 7, white);
            case 15:
              shape(
                  Path()
                    ..moveTo(45, 150)
                    ..lineTo(57, 150)
                    ..lineTo(49, 161)
                    ..lineTo(59, 161)
                    ..lineTo(40, 183)
                    ..lineTo(45, 167)
                    ..lineTo(36, 167),
                  gold);
            case 16:
              shape(heart(48, 163, 12), coral);
            case 17:
              star(48, 162, 15, gold);
            case 18:
              final gem = Path()
                ..moveTo(48, 149)
                ..lineTo(59, 163)
                ..lineTo(48, 179)
                ..lineTo(37, 163)
                ..close();
              shape(gem, _Illustration.leaf);
              shape(gem, gold, 3);
              line(45, 162, 48, 158, mint, 4);
          }
        });
    }
  }
}
