part of 'avatar_view.dart';

// Garments are clipped to the torso. Hats follow the animated head.
extension _Wardrobe on _Illustration {
  static const white = Colors.white,
      gold = _Illustration.gold,
      navy = _Illustration.navy,
      ink = _Illustration.ink,
      silk = _Illustration.silk,
      ruby = _Illustration.ruby,
      leaf = _Illustration.leaf,
      charcoal = _Illustration.charcoal,
      silver = _Illustration.silver,
      orange = _Illustration.orange,
      pink = Color(0xffff94ae),
      mint = Color(0xff46d5be),
      violet = Color(0xff6345be),
      cocoa = Color(0xffa46240),
      red = Color(0xffe53547),
      sky = Color(0xff4dc6f6);

  void line(double x, double y, double endX, double endY, Color color,
          double width) =>
      shape(
          Path()
            ..moveTo(x, y)
            ..lineTo(endX, endY),
          color,
          width);

  void bow(Color color) {
    both(() {
      shape(
          Path()
            ..moveTo(120, 222)
            ..quadraticBezierTo(84, 195, 91, 224)
            ..quadraticBezierTo(85, 249, 120, 226),
          color);
      line(105, 222, 115, 224, dark(color, .3), 4);
    });
    dot(120, 224, 8, dark(color));
  }

  void flower(double x, double y, double r, Color color) {
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5;
      dot(x + r * math.sin(angle), y - r * math.cos(angle), r * .72, color);
    }
    dot(x, y, r * .65, gold);
  }

  void vNeck(Color color, double depth, double width) {
    shape(
        Path()
          ..moveTo(89, 196)
          ..lineTo(120, depth)
          ..lineTo(151, 196),
        color,
        width);
  }

  void garment(int top, Color base) {
    final trim = dark(base, .45);
    final light = Color.lerp(base, white, .55)!;
    switch (top) {
      case 6: // Tuxedo
        shape(
            Path()
              ..moveTo(84, 194)
              ..lineTo(120, 267)
              ..lineTo(156, 194),
            white);
        both(() => shape(
            Path()
              ..moveTo(90, 194)
              ..lineTo(72, 214)
              ..lineTo(89, 218)
              ..lineTo(81, 226)
              ..lineTo(120, 264),
            trim));
        bow(charcoal);
        dot(120, 244, 3, charcoal);
      case 7: // Denim
        box(98, 211, 44, 55, 5, white);
        both(() {
          box(92, 200, 11, 60, 2, trim);
          shape(
              Path()
                ..moveTo(77, 201)
                ..lineTo(94, 194)
                ..lineTo(108, 211)
                ..lineTo(83, 226),
              light);
          box(57, 230, 31, 22, 6, trim);
          box(57, 230, 31, 8, 2, light);
          dot(73, 236, 3, gold);
        });
      case 8:
        both(() => line(53, 194, 62, 265, white, 37));
        vNeck(trim, 232, 15);
        vNeck(white, 232, 5);
        star(153, 233, 11, white);
      case 9:
        for (var i = 0; i < 5; i++) {
          box(50 + i * 33, 197, 13, 65, 0, trim);
          box(38, 199 + i * 20, 165, 8, 0, white.withValues(alpha: .45));
        }
        box(115, 216, 10, 44, 2, trim);
        for (var i = 0; i < 3; i++) {
          dot(120, 225 + i * 15, 3, white);
        }
      case 10:
        for (var x = 51.0; x < 198; x += 10) {
          box(x, 214, 3, 50, 1, dark(base));
        }
        box(78, 196, 84, 29, 12, trim);
        box(83, 198, 74, 16, 8, base);
      case 11:
        shape(
            Path()
              ..moveTo(88, 196)
              ..lineTo(120, 244)
              ..lineTo(152, 196),
            silk);
        vNeck(trim, 243, 10);
        box(115, 241, 10, 24, 3, trim);
        dot(120, 250, 4, gold);
        both(() => box(64, 240, 31, 7, 3, trim));
      case 12:
        both(() => box(75, 196, 19, 48, 6, navy));
        box(73, 225, 94, 49, 10, navy);
        both(() => dot(85, 234, 5, gold));
        box(100, 237, 40, 19, 6, sky);
        box(100, 237, 40, 5, 2, white);
      case 13:
        both(() => shape(
            Path()
              ..moveTo(120, 217)
              ..lineTo(92, 194)
              ..lineTo(73, 201)
              ..lineTo(97, 228),
            white));
        box(115, 217, 10, 31, 3, trim);
        dot(120, 225, 3, white);
        dot(120, 238, 3, white);
        star(154, 230, 9, white);
      case 14:
        both(() {
          line(41, 232, 83, 199, white, 7);
          line(43, 246, 89, 208, white, 5);
        });
        box(117, 217, 6, 48, 2, white);
        box(114, 218, 12, 14, 4, trim);
        box(79, 198, 82, 20, 8, trim);
      case 15:
        both(() => line(74, 197, 58, 265, navy, 12));
        vNeck(navy, 220, 10);
        vNeck(white, 220, 4);
        line(98, 233, 107, 229, white, 6);
        line(107, 229, 107, 253, white, 6);
        shape(
            Path()
              ..moveTo(122, 230)
              ..lineTo(140, 230)
              ..lineTo(128, 253),
            white,
            6);
      case 16:
        box(35, 194, 170, 70, 0, charcoal);
        box(94, 202, 52, 58, 5, base);
        both(() {
          shape(
              Path()
                ..moveTo(88, 193)
                ..lineTo(66, 217)
                ..lineTo(85, 219)
                ..lineTo(76, 229)
                ..lineTo(120, 263),
              navy);
          dot(85, 210, 4, silver);
        });
        line(149, 205, 115, 262, silver, 5);
      case 17:
        for (var y = 201.0; y < 260; y += 21) {
          box(40, y, 160, 24, 10, trim);
          box(40, y, 160, 19, 9, base);
          box(60, y + 2, 42, 4, 2, light);
        }
        box(116, 198, 8, 67, 2, trim);
        box(113, 216, 14, 17, 5, white);
      case 18:
        for (var i = -6; i <= 6; i++) {
          final a = i * .22;
          dot(120 + 43 * math.sin(a), 198 + 35 * math.cos(a), 5, white);
        }
        dot(120, 245, 10, gold);
        dot(120, 244, 6, ruby);
      case 19:
        for (var i = 0; i < 4; i++) {
          flower(59 + i * 39, 218, 8, white);
          flower(80 + i * 39, 246, 9, silk);
        }
      case 20:
        both(() {
          dot(92, 198, 24, white);
          line(118, 225, 102, 257, ruby, 12);
        });
        bow(ruby);
      case 21:
        for (var y in [216.0, 250.0]) {
          box(37, y, 166, 5, 1, light);
        }
        for (var i = -3; i <= 3; i++) {
          final x = 120 + i * 26.0;
          shape(
              Path()
                ..moveTo(x, 223)
                ..relativeLineTo(11, 12)
                ..relativeLineTo(-11, 12)
                ..relativeLineTo(-11, -12),
              white);
          dot(x, 235, 4, trim);
        }
      case 22:
        star(120, 238, 21, trim);
        star(120, 237, 16, white);
        both(() {
          star(79, 220, 10, white);
          star(65, 246, 7, light);
        });
      case 23:
        var radius = 46.0;
        for (final col in [red, gold, mint, sky, violet]) {
          c.drawArc(
              Rect.fromCircle(center: const Offset(120, 266), radius: radius),
              math.pi,
              math.pi,
              false,
              Paint()
                ..color = col
                ..style = PaintingStyle.stroke
                ..strokeWidth = 8);
          radius -= 7;
        }
        both(() {
          dot(72, 253, 12, white);
          box(50, 252, 44, 16, 8, white);
        });
    }
  }

  Color get costumeColor => switch (suit) {
        chef || doctor || panda => white,
        firefighter || racer || strawberry => red,
        builder => orange,
        artist => sky,
        sailor => navy,
        wizard => violet,
        pirate || cat => charcoal,
        knight || robot => silver,
        explorer => const Color(0xffbc8549),
        rabbit => pink,
        bear => cocoa,
        frog => const Color(0xff65bc42),
        bee || sunflower => gold,
        _ => s.color(Feature.shirt)
      };

  void uniform(Color color) {
    switch (suit) {
      case chef:
        box(92, 198, 56, 21, 8, ruby);
        shape(
            Path()
              ..moveTo(120, 213)
              ..lineTo(143, 224)
              ..lineTo(143, 262),
            silver,
            4);
        both(() {
          dot(103, 232, 5, navy);
          dot(103, 249, 5, navy);
        });
      case doctor:
        box(99, 216, 42, 48, 6, mint);
        shape(
            Path()
              ..moveTo(85, 193)
              ..cubicTo(60, 269, 148, 269, 132, 199),
            navy,
            6);
        line(118, 242, 151, 231, navy, 5);
        dot(155, 231, 13, navy);
        dot(155, 231, 8, silver);
      case firefighter:
        box(39, 227, 162, 21, 0, gold);
        box(39, 233, 162, 9, 0, silk);
        box(113, 215, 14, 48, 2, charcoal);
        box(104, 236, 32, 9, 4, navy);
      case builder:
        both(() {
          box(75, 194, 19, 73, 1, silk);
          box(81, 194, 7, 73, 1, gold);
        });
        box(39, 237, 162, 10, 0, silk);
      case artist:
        both(() => line(85, 199, 92, 230, silk, 15));
        box(72, 223, 96, 45, 9, silk);
        for (final (x, y, r, col) in const <(double, double, double, Color)>[
          (90, 235, 8, red),
          (105, 247, 4, red),
          (129, 245, 12, violet),
          (149, 232, 7, leaf)
        ]) {
          dot(x, y, r, col);
        }
      case sailor:
        vNeck(white, 240, 17);
        vNeck(navy, 240, 5);
        line(120, 228, 120, 260, red, 12);
        dot(120, 230, 10, ruby);
      case wizard:
        both(() {
          shape(
              Path()
                ..moveTo(120, 227)
                ..lineTo(70, 194)
                ..lineTo(90, 254),
              dark(violet, .4));
          star(67, 236, 12, gold);
        });
        dot(120, 229, 14, gold);
        dot(120, 229, 9, mint);
      case pirate:
        for (var i = 0; i < 3; i++) {
          box(82, 219 + i * 16, 76, 8, 0, red);
        }
        both(() {
          box(56, 205, 32, 60, 5, cocoa);
          dot(77, 222, 5, gold);
          dot(77, 240, 5, gold);
        });
        line(76, 202, 148, 262, silk, 13);
      case knight:
        both(() {
          dot(54, 211, 37, navy);
          dot(54, 206, 31, silver);
          dot(66, 217, 5, white);
        });
        shape(
            Path()
              ..moveTo(98, 219)
              ..lineTo(142, 219)
              ..quadraticBezierTo(142, 247, 120, 258)
              ..quadraticBezierTo(98, 247, 98, 219),
            ruby);
        star(120, 235, 12, gold);
      case explorer:
        both(() => line(78, 201, 70, 264, leaf, 19));
        vNeck(silk, 231, 15);
        box(88, 225, 64, 39, 8, charcoal);
        dot(120, 245, 17, silver);
        dot(120, 245, 12, navy);
        dot(116, 241, 5, sky);
        box(136, 229, 10, 5, 2, gold);
      case robot:
        box(77, 215, 86, 53, 11, navy);
        for (var i = 0; i < 3; i++) {
          dot(95 + i * 16, 228, 5, [red, gold, mint][i]);
        }
        for (var i = 0; i < 5; i++) {
          box(91 + i * 13, 241, 8, 11, 2, sky);
        }
      case racer:
        both(() {
          line(52, 198, 80, 267, white, 17);
          line(52, 198, 80, 267, navy, 7);
        });
        box(95, 223, 50, 34, 7, navy);
        shape(
            Path()
              ..moveTo(119, 225)
              ..lineTo(107, 243)
              ..lineTo(119, 243)
              ..lineTo(115, 255)
              ..lineTo(134, 235)
              ..lineTo(122, 235)
              ..lineTo(129, 225),
            gold);
      case cat:
        box(75, 203, 90, 20, 10, ruby);
        dot(120, 236, 17, gold);
        dot(120, 240, 5, cocoa);
        box(118, 240, 4, 14, 2, cocoa);
      case panda || rabbit || bear || frog:
        both(() => dot(55, 225, 30, dark(color, .25)));
        dot(120, 268, 48, suit == panda ? charcoal : silk);
        if (suit == frog) {
          flower(120, 235, 11, white);
        } else if (suit == rabbit) {
          bow(violet);
        } else {
          final paw = suit == panda ? white : cocoa;
          dot(120, 250, 11, paw);
          for (var i = -1; i <= 1; i++) {
            dot(120 + i * 13, 231 + i.abs() * 5, 5, paw);
          }
        }
      case bee:
        box(37, 222, 166, 16, 0, charcoal);
        box(37, 252, 166, 15, 0, charcoal);
        both(() => dot(51, 211, 28, white));
      case sunflower || strawberry:
        both(() => shape(
            Path()
              ..moveTo(120, 225)
              ..quadraticBezierTo(74, 233, 71, 194)
              ..quadraticBezierTo(109, 188, 120, 225),
            leaf));
        if (suit == strawberry) {
          for (var i = 0; i < 5; i++) {
            box(63 + i * 27, 231, 6, 10, 3, silk);
            box(76 + i * 27, 250, 6, 10, 3, silk);
          }
        } else {
          flower(120, 239, 13, white);
        }
    }
  }

  void dome(Color color) {
    shape(
        Path()
          ..moveTo(41, 69)
          ..cubicTo(38, -10, 202, -10, 199, 69),
        color);
    box(36, 57, 168, 20, 10, dark(color));
    shape(
        Path()
          ..moveTo(63, 44)
          ..quadraticBezierTo(70, 30, 88, 26),
        white.withValues(alpha: .45),
        7);
  }

  void costumeHat() {
    final color = costumeColor;
    switch (suit) {
      case chef:
        box(52, 30, 136, 48, 13, silver);
        box(55, 29, 130, 42, 12, white);
        for (var i = -1; i <= 1; i++) {
          dot(120 + i * 48, 32 + i.abs() * 7, 30, white);
          box(116 + i * 29, 43, 8, 17, 4, silver);
        }
      case doctor:
        box(43, 51, 154, 23, 9, mint);
        dot(120, 54, 31, navy);
        dot(120, 54, 25, silver);
        dot(120, 54, 9, navy);
        dot(109, 43, 6, white);
      case firefighter || builder:
        final shell = suit == builder ? gold : red;
        dome(shell);
        box(108, 6, 24, 55, 9, dark(shell));
        box(23, 62, 194, 15, 8, dark(shell, .33));
        if (suit == builder) {
          both(() => box(79, 22, 10, 34, 5, orange));
        } else {
          shape(
              Path()
                ..moveTo(96, 33)
                ..lineTo(144, 33)
                ..quadraticBezierTo(145, 69, 120, 74)
                ..quadraticBezierTo(95, 69, 96, 33),
              gold);
          star(120, 50, 15, ruby);
        }
      case artist:
        line(89, 29, 79, 10, ruby, 10);
        box(48, 48, 143, 23, 11, ruby);
        shape(
            Path()
              ..moveTo(48, 58)
              ..cubicTo(-26, 18, 144, -16, 200, 43)
              ..quadraticBezierTo(210, 65, 48, 58),
            red);
        dot(65, 35, 10, gold);
        dot(86, 43, 5, mint);
      case sailor:
        shape(
            Path()
              ..moveTo(52, 67)
              ..lineTo(31, 15)
              ..quadraticBezierTo(120, 39, 209, 15)
              ..lineTo(188, 67),
            white);
        box(48, 54, 144, 19, 8, navy);
        dot(120, 36, 7, gold);
        line(120, 36, 120, 63, gold, 6);
        shape(
            Path()
              ..moveTo(102, 49)
              ..quadraticBezierTo(120, 77, 138, 49),
            gold,
            6);
      case wizard:
        shape(
            Path()
              ..moveTo(42, 67)
              ..quadraticBezierTo(92, -19, 183, 17)
              ..lineTo(147, 28)
              ..lineTo(189, 69),
            violet);
        box(52, 50, 136, 20, 6, gold);
        box(16, 62, 208, 19, 10, dark(violet, .3));
        star(121, 31, 15, silk);
        star(75, 69, 8, white);
      case pirate:
        box(47, 49, 146, 32, 13, red);
        shape(
            Path()
              ..moveTo(48, 69)
              ..lineTo(17, 25)
              ..cubicTo(82, 56, 73, 6, 120, 6)
              ..cubicTo(167, 6, 158, 56, 223, 25)
              ..lineTo(192, 69),
            charcoal);
        box(43, 63, 154, 7, 3, gold);
        both(() => line(96, 31, 144, 55, white, 6));
        dot(120, 34, 18, white);
        box(109, 39, 22, 14, 4, white);
        both(() => dot(113, 35, 4, charcoal));
      case knight:
        dome(silver);
        both(() {
          box(34, 57, 19, 77, 9, navy);
          dot(44, 73, 7, gold);
          box(65, 42, 36, 8, 4, navy);
        });
        shape(
            Path()
              ..moveTo(117, 52)
              ..quadraticBezierTo(81, -8, 165, 7)
              ..quadraticBezierTo(144, 13, 117, 52),
            ruby);
        dot(120, 58, 14, gold);
      case explorer:
        dome(silk);
        box(44, 45, 152, 21, 8, cocoa);
        box(14, 58, 212, 22, 11, dark(silk));
        box(19, 58, 202, 12, 6, silk);
        box(107, 42, 26, 21, 4, gold);
        box(112, 47, 16, 11, 2, cocoa);
      case robot:
        both(() {
          line(61, 64, 41, 21, navy, 8);
          dot(41, 21, 13, red);
          dot(38, 18, 4, white);
          box(24, 88, 28, 58, 12, navy);
          box(28, 99, 9, 35, 4, mint);
        });
        box(44, 37, 152, 38, 15, silver);
        box(56, 45, 128, 22, 10, navy);
        for (var i = 0; i < 7; i++) {
          box(68 + i * 16, 50, 8, 12, 3, mint);
        }
      case racer:
        dome(red);
        box(102, 11, 36, 51, 9, white);
        box(112, 11, 16, 51, 7, navy);
        box(39, 54, 162, 27, 13, navy);
        both(() {
          box(29, 66, 22, 81, 11, red);
          dot(41, 83, 11, silver);
          line(70, 63, 93, 63, sky, 6);
        });
      case cat ||
            panda ||
            rabbit ||
            bear ||
            frog ||
            bee ||
            sunflower ||
            strawberry:
        natureHat(color);
    }
  }

  void natureHat(Color color) {
    both(() {
      switch (suit) {
        case cat:
          shape(
              Path()
                ..moveTo(39, 79)
                ..lineTo(39, 6)
                ..lineTo(97, 45),
              charcoal);
          shape(
              Path()
                ..moveTo(50, 58)
                ..lineTo(50, 26)
                ..lineTo(77, 46),
              pink);
        case panda || bear:
          dot(58, 38, 32, suit == panda ? charcoal : cocoa);
          dot(58, 38, 19, suit == panda ? navy : pink);
        case rabbit:
          box(65, 2, 36, 69, 18, pink);
          box(75, 10, 16, 47, 8, white);
        case bee:
          shape(
              Path()
                ..moveTo(92, 57)
                ..quadraticBezierTo(82, 14, 55, 18),
              charcoal,
              7);
          dot(55, 18, 13, charcoal);
          dot(52, 15, 4, white);
        case sunflower:
          for (var i = 0; i < 3; i++) {
            dot(34 + i * 34, 61 - i * 21, 18, orange);
            dot(34 + i * 34, 58 - i * 21, 16, gold);
          }
      }
    });
    if (suit == frog || suit == strawberry) {
      dome(color);
      if (suit == frog) {
        both(() {
          dot(78, 32, 28, color);
          dot(78, 32, 21, white);
          dot(81, 33, 12, charcoal);
          dot(77, 29, 4, white);
        });
        shape(
            Path()
              ..moveTo(101, 56)
              ..quadraticBezierTo(120, 77, 139, 56),
            ink,
            5);
      } else {
        both(() {
          shape(
              Path()
                ..moveTo(120, 8)
                ..quadraticBezierTo(66, 1, 63, 25)
                ..lineTo(98, 23)
                ..lineTo(94, 43)
                ..lineTo(120, 23),
              leaf);
          box(69, 39, 7, 11, 4, silk);
          box(96, 52, 7, 11, 4, silk);
        });
        box(116, 32, 8, 12, 4, silk);
      }
      return;
    }
    final band = suit == sunflower ? cocoa : color;
    shape(
        Path()
          ..moveTo(43, 81)
          ..cubicTo(53, 24, 187, 24, 197, 81),
        dark(band),
        23);
    shape(
        Path()
          ..moveTo(43, 78)
          ..cubicTo(53, 21, 187, 21, 197, 78),
        band,
        18);
    switch (suit) {
      case panda:
        dot(120, 45, 21, white);
        both(() => dot(105, 42, 8, charcoal));
        dot(120, 57, 6, charcoal);
      case bee:
        for (var i = -1; i <= 1; i++) {
          box(114 + i * 28, 27 + i.abs() * 5, 12, 21, 5, charcoal);
        }
      case sunflower:
        for (var i = -2; i <= 2; i++) {
          dot(120 + i * 18, 37 + i * i * 2, 4, silk);
        }
      case rabbit || bear || cat:
        flower(173, 54, 12, suit == rabbit ? violet : pink);
    }
  }
}
