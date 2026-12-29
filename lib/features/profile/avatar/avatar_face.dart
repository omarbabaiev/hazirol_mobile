part of 'avatar_view.dart';

extension _FaceStyles on _Illustration {
  static const ink = _Illustration.ink,
      white = Colors.white,
      gold = _Illustration.gold,
      rose = Color(0xffdf355f),
      pink = Color(0xffff829a),
      blue = Color(0xff328ee8),
      mint = Color(0xff24ae88),
      hazel = Color(0xffb46a29);

  void expressiveEye(int id, double x, double brow) {
    c.save();
    c.translate(x, 117);
    final side = x < 120 ? -1.0 : 1.0;
    final closed = pose.blink > .88;
    if (id == 14 && !closed) {
      shape(
          Path()
            ..moveTo(side * 12, -10)
            ..lineTo(-side * 9, 0)
            ..lineTo(side * 12, 9),
          ink,
          6);
    } else if (id == 15 || closed) {
      shape(
          Path()
            ..moveTo(-14, 1)
            ..quadraticBezierTo(0, 15, 14, 1),
          ink,
          5);
      if (id == 15) line(side * 10, 5, side * 14, 11, ink, 3);
    } else {
      c.save();
      c.scale(1, 1 - pose.blink);
      final outline = Path();
      switch (id) {
        case 9:
          outline
            ..moveTo(-19, 0)
            ..quadraticBezierTo(0, -32, 19, 0)
            ..quadraticBezierTo(0, 31, -19, 0)
            ..close();
        case 11:
          outline
            ..moveTo(-18, -2)
            ..lineTo(18, -2)
            ..cubicTo(18, 23, -18, 23, -18, -2);
        case 12:
          outline
            ..moveTo(-side * 17, -4)
            ..lineTo(side * 18, -17)
            ..cubicTo(side * 21, 24, -side * 21, 24, -side * 17, -4);
        default:
          outline.addRRect(RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero,
                  width: id == 13 ? 41 : 36,
                  height: id == 16 ? 29 : 40),
              const Radius.circular(19)));
      }
      shape(outline, white);
      c.save();
      c.clipPath(outline);
      final dx = pose.gaze.dx.clamp(-1.0, 1.0);
      final dy = pose.gaze.dy.clamp(-1.0, 1.0);
      c.translate((id == 16 ? 9 : -side * 2) * (1 - dx.abs()) + dx * 7, dy * 3);
      switch (id) {
        case 6:
          shape(heart(0, 1, 14), rose);
          dot(-6, -7, 3, pink);
        case 7:
          dot(0, 0, 16, ink);
          dot(-6, -6, 6, white);
          star(6, 4, 7, gold);
          dot(-6, 8, 2, white);
        case 8 || 9 || 10:
          final iris = switch (id) { 8 => blue, 9 => mint, _ => hazel };
          dot(0, 0, 15, dark(iris, .52));
          dot(0, 1, 13, iris);
          dot(0, 0, 8, ink);
          dot(-5, -6, 4, white);
          dot(6, 4, 2, white);
        case 13:
          dot(0, 0, 7, ink);
          dot(-2, -2, 2, white);
        case 17:
          dot(0, 1, 16, ink);
          dot(0, 8, 10, blue);
          dot(0, 3, 9, ink);
          dot(-5, -6, 6, white);
          dot(7, -4, 3, white);
          box(-20, 12, 40, 9, 4, const Color(0xff93e1ff));
        default:
          box(-8, -11, 16, 24, 8, ink);
          dot(-3, 4, 3, white);
      }
      c.restore();
      if (id == 9 || id == 11 || id == 12) {
        final lid = Path()
          ..moveTo(
              -side * 18,
              id == 9
                  ? 0
                  : id == 11
                      ? -2
                      : -4);
        if (id == 9) {
          lid
            ..quadraticBezierTo(0, -32, side * 19, 0)
            ..relativeLineTo(side * 5, -5);
        } else {
          lid.lineTo(side * 18, id == 11 ? -2 : -17);
        }
        shape(lid, ink, 4);
      } else if (s[Feature.look] == 1) {
        line(side * 12, -12, side * 20, -17, ink, 3);
      }
      c.restore();
    }
    c.translate(0, brow);
    final color = cut == 0 ? shade : hair;
    if (id == 12) {
      line(-side * 11, -13, side * 12, -24, color, 5);
    } else if (id == 17) {
      line(-side * 9, -29, side * 11, -23, color, 4);
    } else {
      final height = id == 13
          ? -29.0
          : id == 11
              ? -16.0
              : -23.0;
      shape(
          Path()
            ..moveTo(-11, height)
            ..quadraticBezierTo(0, height - 7, 11, height),
          color,
          4);
    }
    c.restore();
  }

  void expressiveMouth(int id, double y) {
    c.save();
    c.translate(120, y);
    switch (id) {
      case 6 || 17:
        final grin = Path()
          ..moveTo(-22, 1)
          ..quadraticBezierTo(0, 6, 22, 1)
          ..cubicTo(20, 23, -20, 23, -22, 1);
        shape(grin, white);
        shape(grin, ink, 3);
        if (id == 17) {
          shape(
              Path()
                ..moveTo(-19, 7)
                ..quadraticBezierTo(0, 12, 19, 7),
              _Illustration.navy,
              2);
          for (var i = -2; i <= 2; i++) {
            box(i * 7 - 2.5, 7 - i * i * .5, 5, 5, 1, blue);
          }
        }
      case 7:
        box(-16, 0, 32, 13, 6, ink);
        box(-10, 5, 20, 17, 9, rose);
        line(0, 7, 0, 14, pink, 3);
      case 8:
        shape(
            Path()
              ..moveTo(-6, 0)
              ..quadraticBezierTo(14, 0, 0, 7)
              ..quadraticBezierTo(14, 15, -6, 15),
            rose,
            5);
        shape(heart(24, 5, 7), rose);
      case 9:
        shape(
            Path()
              ..moveTo(-16, 13)
              ..quadraticBezierTo(0, -7, 16, 13),
            ink,
            5);
      case 10:
        final wave = Path()..moveTo(-20, 9);
        for (var i = 0; i < 4; i++) {
          wave.relativeQuadraticBezierTo(5, i.isEven ? -9 : 9, 10, 0);
        }
        shape(wave, ink, 4);
      case 11:
        shape(
            Path()
              ..moveTo(-15, 10)
              ..quadraticBezierTo(9, 14, 17, 1),
            ink,
            5);
        line(13, 0, 21, 4, ink, 3);
      case 12:
        shape(
            Path()
              ..moveTo(-22, 5)
              ..quadraticBezierTo(-8, -4, 0, 2)
              ..quadraticBezierTo(8, -4, 22, 5)
              ..quadraticBezierTo(0, 28, -22, 5),
            rose);
        shape(
            Path()
              ..moveTo(-17, 6)
              ..quadraticBezierTo(0, 10, 17, 6),
            _Illustration.ruby,
            3);
        line(-6, 12, 2, 12, pink, 2);
      case 13:
        dot(0, 7, 10, rose);
        dot(0, 7, 5, ink);
        line(16, 3, 22, 0, shade, 3);
        line(16, 10, 24, 12, shade, 3);
      case 14:
        box(-20, 0, 40, 15, 6, ink);
        box(-17, 3, 34, 9, 4, white);
        for (var i = -1; i <= 1; i++) {
          box(i * 9 - 1, 3, 2, 9, 1, ink);
        }
      case 15:
        shape(
            Path()
              ..moveTo(-17, 4)
              ..quadraticBezierTo(-8, 18, 0, 4)
              ..quadraticBezierTo(8, 18, 17, 4),
            ink,
            5);
      case 16:
        final laugh = Path()
          ..moveTo(-24, 0)
          ..quadraticBezierTo(0, 7, 24, 0)
          ..cubicTo(18, 29, -18, 29, -24, 0);
        shape(laugh, ink);
        c.save();
        c.clipPath(laugh);
        dot(0, 26, 14, rose);
        box(-18, 0, 36, 8, 4, white);
        c.restore();
    }
    c.restore();
  }

  void beard(int id) {
    final low = dark(hair, .28);
    final shine = Color.lerp(hair, white, .18)!;
    switch (id) {
      case 2:
        final jaw = Path()
          ..moveTo(52, 133)
          ..quadraticBezierTo(120, 207, 188, 133)
          ..lineTo(188, 146)
          ..quadraticBezierTo(185, 190, 142, 190)
          ..lineTo(98, 190)
          ..quadraticBezierTo(55, 190, 52, 146)
          ..close();
        shape(jaw, hair.withValues(alpha: .26));
        c.save();
        c.clipPath(jaw);
        for (var i = 0; i < 8; i++) {
          for (var j = 0; j < 17; j++) {
            dot(54 + j * 8.0 + i % 2 * 4, 140 + i * 7, 1.5,
                hair.withValues(alpha: .7));
          }
        }
        c.restore();
      case 3:
        box(98, 178, 44, 20, 10, hair);
        box(108, 175, 24, 10, 5, hair);
      case 4:
        shape(
            Path()
              ..moveTo(88, 167)
              ..quadraticBezierTo(120, 191, 152, 167)
              ..lineTo(144, 194)
              ..lineTo(120, 208)
              ..lineTo(96, 194),
            hair);
        line(120, 187, 120, 198, shine, 4);
      case 5:
        shape(
            Path()
              ..moveTo(57, 128)
              ..cubicTo(48, 212, 192, 212, 183, 128),
            hair,
            11);
      case 9:
        both(() => shape(
            Path()
              ..moveTo(52, 102)
              ..lineTo(65, 103)
              ..quadraticBezierTo(60, 140, 86, 158)
              ..lineTo(63, 169)
              ..quadraticBezierTo(47, 146, 52, 102),
            hair));
      case 13:
        shape(
            Path()
              ..moveTo(77, 158)
              ..quadraticBezierTo(120, 198, 163, 158)
              ..quadraticBezierTo(152, 187, 120, 197)
              ..quadraticBezierTo(88, 187, 77, 158),
            hair);
        box(113, 179, 14, 12, 5, hair);
      default:
        final path = Path()
          ..moveTo(52, 119)
          ..cubicTo(61, 163, 85, 133, 99, 172)
          ..quadraticBezierTo(120, 185, 141, 172)
          ..cubicTo(155, 133, 179, 163, 188, 119)
          ..lineTo(188, 153);
        switch (id) {
          case 7:
            path
              ..lineTo(174, 197)
              ..lineTo(66, 197);
          case 8:
            path
              ..lineTo(167, 186)
              ..lineTo(120, 218)
              ..lineTo(73, 186);
          case 10:
            path
              ..quadraticBezierTo(185, 213, 120, 235)
              ..quadraticBezierTo(55, 213, 52, 153);
          case 11:
            path
              ..quadraticBezierTo(175, 198, 120, 199)
              ..quadraticBezierTo(65, 198, 52, 153);
          case 12:
            path.cubicTo(187, 234, 53, 234, 52, 153);
          default:
            path.cubicTo(180, 206, 60, 206, 52, 153);
        }
        shape(path..close(), hair);
        both(() {
          if (id == 11) {
            for (var i = 0; i < 4; i++) {
              final x = 94.0 + i % 2 * 5;
              final y = 190.0 + i * 11;
              dot(x, y, 12, low);
              dot(x - 3, y, 9, hair);
            }
            box(87, 226, 23, 7, 3, gold);
            dot(98, 237, 7, hair);
          } else if (id == 10) {
            shape(
                Path()
                  ..moveTo(74, 168)
                  ..quadraticBezierTo(79, 192, 109, 216),
                shine,
                5);
            line(110, 191, 115, 208, low, 5);
          } else if (id == 12) {
            for (var i = 0; i < 4; i++) {
              dot(64 + i * 15, 177 + 13 * i - 2.5 * i * i, 13, hair);
            }
          } else {
            line(69, 164, 79, 176, shine, 4);
          }
        });
    }
  }

  void mustache(int id) {
    final color = s[Feature.beard] == 0 ? hair : dark(hair, .32);
    final highlight = Color.lerp(hair, white, .25)!;
    both(() {
      switch (id) {
        case 1:
          shape(
              Path()
                ..moveTo(120, 145)
                ..cubicTo(109, 137, 99, 151, 90, 146)
                ..quadraticBezierTo(97, 164, 120, 150),
              color);
        case 2:
          line(119, 146, 94, 151, color, 4);
        case 3:
          shape(
              Path()
                ..moveTo(120, 142)
                ..lineTo(96, 145)
                ..lineTo(87, 157)
                ..lineTo(120, 154),
              color);
        case 4 || 13:
          final end = id == 4 ? 88.0 : 76.0;
          shape(
              Path()
                ..moveTo(120, 149)
                ..cubicTo(112, 140, end + 6, 165, end, 145)
                ..quadraticBezierTo(end - 2, 135, end + 6, 138),
              color,
              6);
          shape(
              Path()
                ..moveTo(120, 145)
                ..quadraticBezierTo(106, 140, end + 4, 152)
                ..quadraticBezierTo(111, 161, 120, 151),
              color);
          if (id == 13) line(99, 151, 109, 148, highlight, 3);
        case 5:
          shape(
              Path()
                ..moveTo(120, 149)
                ..quadraticBezierTo(86, 139, 88, 176),
              color,
              10);
        case 6:
          shape(
              Path()
                ..moveTo(120, 145)
                ..quadraticBezierTo(109, 141, 81, 162)
                ..quadraticBezierTo(101, 154, 120, 151),
              color);
        case 7:
          box(89, 143, 32, 14, 6, color);
          for (var i = 0; i < 4; i++) {
            line(95 + i * 6, 150, 93 + i * 6, 156, highlight, 2);
          }
        case 8:
          shape(
              Path()
                ..moveTo(120, 145)
                ..cubicTo(108, 139, 90, 159, 74, 142)
                ..quadraticBezierTo(84, 162, 120, 151),
              color);
        case 9:
          shape(
              Path()
                ..moveTo(120, 144)
                ..quadraticBezierTo(78, 140, 80, 171)
                ..quadraticBezierTo(92, 152, 120, 153),
              color);
          line(96, 151, 108, 148, highlight, 3);
        case 10:
          for (var i = 0; i < 3; i++) {
            dot(114 - i * 11, 148 + i % 2 * 3, 7, color);
          }
        case 11:
          box(106, 143, 15, 12, 4, color);
        case 12:
          shape(
              Path()
                ..moveTo(116, 142)
                ..quadraticBezierTo(90, 142, 92, 155)
                ..lineTo(115, 151),
              color);
      }
    });
  }
}
