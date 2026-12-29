import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'avatar_style.dart';

part 'avatar_wardrobe.dart';
part 'avatar_styling.dart';
part 'avatar_face.dart';

/// Renders [style] offscreen to a square PNG byte buffer (default 512x512).
Future<Uint8List> renderAvatarPng(
  AvatarStyle style, {
  int size = 512,
  bool portrait = false,
  bool includeBackdrop = true,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  if (includeBackdrop) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()..color = style.color(Feature.backdrop),
    );
  }
  _AvatarPainter(style, portrait).paint(canvas, Size(side, side));
  final picture = recorder.endRecording();
  ui.Image? image;
  try {
    image = await picture.toImage(size, size);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw StateError('Avatar PNG yaradıla bilmədi.');
    }
    return byteData.buffer.asUint8List();
  } finally {
    image?.dispose();
    picture.dispose();
  }
}

enum AvatarMood { idle, thinking, surprised, victory, defeat }

@immutable
class AvatarPose {
  const AvatarPose(
      {this.mood = AvatarMood.idle,
      this.blink = 0,
      this.tilt = 0,
      this.rise = 0,
      this.gaze = Offset.zero});
  final AvatarMood mood;
  final double blink, tilt, rise;
  final Offset gaze;
}

/// One renderer for the profile, editor, option tiles and leaderboard.
class AvatarView extends StatelessWidget {
  const AvatarView(this.style,
      {super.key, this.portrait = false, this.pose = const AvatarPose()});
  final AvatarPose pose;
  final AvatarStyle style;
  final bool portrait;
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _AvatarPainter(style, portrait, pose));
  }
}

class _AvatarPainter extends CustomPainter {
  const _AvatarPainter(this.style, this.portrait,
      [this.pose = const AvatarPose()]);
  final AvatarPose pose;
  final AvatarStyle style;
  final bool portrait;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scale = math.min(size.width / (portrait ? 190 : 240),
        size.height / (portrait ? 190 : 260));
    canvas.translate(size.width / 2, portrait ? size.height / 2 : size.height);
    canvas.scale(scale);
    canvas.translate(-120, portrait ? -114 : -260);
    _Illustration(canvas, style, pose).draw();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvatarPainter old) =>
      style != old.style || portrait != old.portrait || pose != old.pose;
}

// All layers share a 240 × 260 design space. Draw back hair before the body
// and headwear after the fringe so the same eyes and accessories fit each set.
class _Illustration {
  _Illustration(this.c, this.s, this.pose);
  final AvatarPose pose;
  final Canvas c;
  final AvatarStyle s;
  static const ink = Color(0xff352339),
      white = Colors.white,
      orange = Color(0xffff8526),
      gold = Color(0xffffc52c),
      navy = Color(0xff25365d);
  late final skin = s.color(Feature.skin), hair = s.color(Feature.hairColor);
  late final shade = dark(skin, .24);
  int get cut => s[Feature.hair];
  int get suit => s.outfit;
  Color dark(Color col, [double amount = .18]) =>
      Color.lerp(col, const Color(0xff24122e), amount)!;
  void box(double x, double y, double w, double h, double r, Color col) {
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = col);
  }

  void dot(double x, double y, double r, Color col) =>
      c.drawCircle(Offset(x, y), r, Paint()..color = col);
  void shape(Path p, Color col, [double stroke = 0]) {
    final paint = Paint()..color = col;
    if (stroke > 0) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    c.drawPath(p, paint);
  }

  void both(void Function() draw) {
    draw();
    c.save();
    c.translate(240, 0);
    c.scale(-1, 1);
    draw();
    c.restore();
  }

  void star(double x, double y, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = math.pi * i / 5 - math.pi / 2;
      final d = i.isEven ? r : r * .54;
      final dx = x + d * math.cos(a), dy = y + d * math.sin(a);
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    shape(path..close(), color);
  }

  void draw() {
    if (wearsScarf(suit)) {
      shape(
          Path()
            ..moveTo(22, 233)
            ..quadraticBezierTo(35, 187, 30, 124)
            ..cubicTo(20, -26, 220, -26, 210, 124)
            ..quadraticBezierTo(209, 192, 225, 235)
            ..quadraticBezierTo(120, 202, 22, 233),
          dark(fabric, .28));
    }
    if (suit != 1 && suit != 4 && !wearsScarf(suit)) {
      if (cut >= 10) backLocks();
      if (cut == 3 || cut == 7) box(37, 49, 166, 176, 56, dark(hair));
      final showBuns = suit < 7 && !const {1, 2}.contains(s[Feature.accessory]);
      if (cut == 4 && showBuns) dot(120, 40, 33, dark(hair));
      if (cut == 6 && showBuns) both(() => dot(58, 51, 33, dark(hair)));
    }
    body();
    c.save();
    c.translate(120, 177 - pose.rise);
    c.rotate(pose.tilt);
    c.translate(-120, -177);
    if (suit == 1) foxHood();
    if (suit == 4) {
      dot(120, 115, 103, Color(0xffb8d8f9));
      dot(120, 111, 102, white);
      dot(120, 113, 91, navy);
      both(() {
        box(10, 94, 18, 47, 7, orange);
        box(13, 102, 6, 22, 3, gold);
      });
    }
    both(() {
      dot(54, 127, 17, skin);
      dot(54, 128, 9, shade);
    });
    if (suit == 1) {
      box(52, 78, 136, 112, 42, skin);
    } else {
      box(52, 57, 136, 133, 47, skin);
    }
    if (s[Feature.beard] == 1) {
      shape(
          Path()
            ..moveTo(52, 121)
            ..quadraticBezierTo(68, 144, 85, 141)
            ..quadraticBezierTo(120, 133, 155, 141)
            ..quadraticBezierTo(176, 146, 188, 121)
            ..lineTo(188, 148)
            ..quadraticBezierTo(184, 197, 120, 197)
            ..quadraticBezierTo(56, 197, 52, 148)
            ..close(),
          hair);
      box(96, 143, 48, s[Feature.mustache] == 0 ? 32 : 36, 13, skin);
    } else if (s[Feature.beard] > 1) {
      beard(s[Feature.beard]);
    }
    if (wearsScarf(suit)) {
      shape(
          Path()
            ..moveTo(46, 113)
            ..quadraticBezierTo(54, 2, 120, 40)
            ..quadraticBezierTo(190, 21, 193, 115)
            ..quadraticBezierTo(166, 94, 158, 66)
            ..quadraticBezierTo(108, 90, 70, 81)
            ..close(),
          hair);
    } else if (suit != 1) {
      fringe();
    }
    face();
    headwear();
    accessory();
    c.restore();
    if (suit == ashig) saz();
  }

  void body() {
    final color = switch (suit) {
      1 => orange,
      2 => navy,
      3 => const Color(0xff7353cf),
      4 => white,
      5 => const Color(0xffaf3354),
      chess => charcoal,
      pilot => navy,
      football => const Color(0xff1479bf),
      pomegranate => ruby,
      qaqa => charcoal,
      bakuRetro => tweed,
      >= chef => costumeColor,
      _ when isNationalOutfit(suit) => fabric,
      _ => s.color(Feature.shirt)
    };
    final top = suit == 0 ? s[Feature.top] : -1;
    final body = Path()
      ..moveTo(39, 264)
      ..lineTo(50, 226)
      ..quadraticBezierTo(56, 199, 99, 197)
      ..lineTo(141, 197)
      ..quadraticBezierTo(184, 199, 190, 226)
      ..lineTo(201, 264)
      ..close();
    shape(body, color);
    c.save();
    c.clipPath(body);
    both(() => shape(
        Path()
          ..moveTo(39, 260)
          ..lineTo(77, 227)
          ..lineTo(72, 260),
        dark(color, .13)));
    if (suit == football || suit == chess) {
      for (var i = 0; i < 8; i++) {
        for (var j = 0; j < 4; j++) {
          if (suit == chess ? (i + j).isEven : i.isEven) {
            box(40 + i * 20, 200 + j * 20, 20, 20, 0,
                suit == chess ? silk : navy);
          }
        }
      }
    }
    if (top == 3) {
      for (var y = 216.0; y < 260; y += 22) {
        box(35, y, 172, 9, 0, white.withValues(alpha: .78));
      }
    }
    if (top == 2 || suit == 2) {
      both(() => shape(
          Path()
            ..moveTo(35, 263)
            ..lineTo(62, 197)
            ..quadraticBezierTo(86, 212, 79, 263),
          top == 2 ? white : dark(navy)));
      box(118, 211, 4, 49, 1, white);
      star(149, 235, 12, gold);
    }
    c.restore();
    box(95, 164, 50, 54, 24, shade);
    if (top >= 6 || suit >= chef) {
      c.save();
      c.clipPath(body);
      if (top >= 6) {
        garment(top, color);
      } else {
        uniform(color);
      }
      c.restore();
      return;
    }
    if (isNationalOutfit(suit)) traditionalCoat();
    if (suit == qaqa || suit == bakuRetro) cityJacket();
    if (suit == chess || suit == football) {
      shape(
          Path()
            ..moveTo(94, 201)
            ..lineTo(120, 222)
            ..lineTo(146, 201),
          suit == chess ? gold : white,
          9);
      if (suit == football) {
        dot(155, 231, 14, white);
        star(155, 231, 10, navy);
        shape(
            Path()
              ..moveTo(109, 232)
              ..lineTo(127, 232)
              ..lineTo(115, 255),
            white,
            5);
      } else {
        dot(120, 241, 17, charcoal);
        dot(120, 235, 6, gold);
        box(116, 239, 8, 10, 3, gold);
        box(111, 247, 18, 4, 2, gold);
      }
    }
    if (suit == pilot) {
      both(() {
        shape(
            Path()
              ..moveTo(96, 194)
              ..lineTo(120, 216)
              ..lineTo(120, 260),
            white);
        box(63, 209, 28, 12, 4, charcoal);
        for (var k = 0; k < 3; k++) {
          box(68 + k * 7, 209, 4, 12, 1, gold);
        }
      });
      box(114, 214, 12, 42, 5, charcoal);
      wings(154, 235);
    }
    if (suit == pomegranate) {
      both(() {
        shape(
            Path()
              ..moveTo(120, 224)
              ..quadraticBezierTo(83, 226, 73, 195)
              ..quadraticBezierTo(105, 193, 120, 224),
            leaf);
        for (var i = 0; i < 3; i++) {
          dot(70.0 + 17 * i, 235.0 + 8 * i, 6, const Color(0xffff8290));
          dot(68.0 + 17 * i, 233.0 + 8 * i, 2, white);
        }
      });
    }
    if (top == 0 || suit == 1) {
      both(() {
        shape(
            Path()
              ..moveTo(120, 209)
              ..quadraticBezierTo(65, 176, 61, 201)
              ..quadraticBezierTo(62, 218, 120, 222),
            dark(color));
        box(93, 211, 5, 29, 2.5, white);
        dot(95.5, 241, 3, ink);
      });
      // İzi's little fox patch.
      shape(
          Path()
            ..moveTo(104, 228)
            ..lineTo(114, 233)
            ..lineTo(126, 233)
            ..lineTo(136, 228)
            ..lineTo(134, 246)
            ..quadraticBezierTo(120, 256, 106, 246)
            ..close(),
          white);
      both(() => dot(114, 241, 2.2, ink));
      dot(120, 245, 2.7, ink);
    }
    if (top == 4 || suit == 2) {
      both(() => shape(
          Path()
            ..moveTo(120, 211)
            ..lineTo(94, 193)
            ..lineTo(79, 200)
            ..lineTo(96, 229)
            ..close(),
          white));
      shape(
          Path()
            ..moveTo(111, 212)
            ..lineTo(129, 212)
            ..lineTo(125, 224)
            ..lineTo(131, 260)
            ..lineTo(109, 260)
            ..lineTo(115, 224)
            ..close(),
          suit == 2 ? gold : navy);
    }
    if (top == 5) {
      box(127, 200, 29, 65, 9, gold);
      box(127, 236, 29, 8, 0, orange);
      box(65, 187, 110, 35, 17, orange);
      box(71, 189, 98, 20, 10, gold);
    }
    if (suit == 3) {
      shape(
          Path()
            ..moveTo(96, 205)
            ..lineTo(120, 243)
            ..lineTo(144, 205),
          gold,
          5);
      dot(120, 243, 11, gold);
      star(120, 243, 8, navy);
    }
    if (suit == 4) {
      box(68, 204, 104, 17, 8, Color(0xff9ebbd9));
      box(89, 228, 62, 40, 9, navy);
      dot(102, 240, 5, orange);
      dot(116, 240, 5, Color(0xff67ebbb));
      box(98, 251, 44, 4, 2, white);
    }
    if (suit == 5) {
      both(() => shape(
          Path()
            ..moveTo(61, 200)
            ..lineTo(120, 225)
            ..lineTo(120, 243)
            ..lineTo(55, 216),
          white));
      dot(120, 232, 15, gold);
      star(120, 232, 10, orange);
    }
  }

  void foxHood() {
    both(() {
      shape(
          Path()
            ..moveTo(46, 95)
            ..quadraticBezierTo(12, -12, 55, 13)
            ..lineTo(104, 45)
            ..close(),
          orange);
      shape(
          Path()
            ..moveTo(53, 69)
            ..quadraticBezierTo(32, 14, 53, 31)
            ..lineTo(81, 49)
            ..close(),
          Color(0xff903b36));
    });
    box(25, 22, 190, 185, 78, orange);
    box(33, 78, 174, 122, 60, Color(0xfffff2d9));
    box(45, 71, 150, 125, 52, dark(orange, .32));
    both(() {
      box(85, 36, 25, 30, 13, white);
      box(94, 42, 13, 20, 7, ink);
      dot(97, 46, 3, white);
      shape(
          Path()
            ..moveTo(64, 84)
            ..quadraticBezierTo(72, 61, 103, 65)
            ..lineTo(120, 67)
            ..lineTo(120, 88),
          Color(0xfffff2d9));
    });
    box(111, 62, 18, 12, 7, ink);
  }

  void fringe() {
    if (cut == 0) return;
    if (cut >= 10) return frontLocks();
    if (cut == 2) {
      for (final (x, y, r) in const <(double, double, double)>[
        (58, 81, 25),
        (73, 60, 27),
        (100, 52, 28),
        (133, 53, 31),
        (162, 65, 27),
        (181, 83, 20)
      ]) {
        dot(x, y, r, hair);
      }
      return;
    }
    if (cut == 5) {
      shape(
          Path()
            ..moveTo(52, 106)
            ..quadraticBezierTo(39, 44, 89, 43)
            ..lineTo(151, 43)
            ..quadraticBezierTo(198, 45, 188, 106)
            ..lineTo(173, 79)
            ..lineTo(67, 79)
            ..close(),
          hair);
      return;
    }
    if (cut == 7) {
      box(47, 39, 146, 51, 25, hair);
      both(() => box(42, 74, 22, 109, 11, hair));
      return;
    }
    shape(
        Path()
          ..moveTo(51, 118)
          ..cubicTo(14, 40, 88, 24, 120, 40)
          ..cubicTo(189, 25, 206, 77, 188, 117)
          ..quadraticBezierTo(171, 107, 160, 77)
          ..quadraticBezierTo(110, 103, 74, 78)
          ..quadraticBezierTo(66, 109, 51, 118),
        hair);
    if (cut == 1 || cut == 8) {
      shape(
          Path()
            ..moveTo(45, 68)
            ..quadraticBezierTo(35, 26, 90, 33)
            ..quadraticBezierTo(128, 38, 151, 22)
            ..cubicTo(179, 79, 94, 108, 45, 68),
          hair);
      shape(
          Path()
            ..moveTo(63, 53)
            ..quadraticBezierTo(72, 45, 91, 48),
          white.withValues(alpha: .13),
          7);
      if (cut == 8) box(155, 73, 24, 7, 3, gold);
    }
    if (cut == 9) {
      both(() {
        box(43, 82, 20, 72, 10, hair);
        for (var j = 0; j < 6; j++) {
          final x = 50.0 + j * 2;
          final y = 148.0 + j * 13;
          dot(x, y, 12, dark(hair, .22));
          dot(x + (j.isEven ? -4 : 4), y - 2, 9, Color.lerp(hair, white, .09)!);
        }
        box(51, 216, 20, 8, 4, gold);
        shape(
            Path()
              ..moveTo(55, 224)
              ..lineTo(67, 224)
              ..lineTo(72, 240)
              ..quadraticBezierTo(53, 245, 52, 237)
              ..close(),
            hair);
      });
    }
    if (cut == 3) both(() => box(47, 79, 18, 103, 9, hair));
  }

  void face() {
    final eyes = switch (pose.mood) {
      AvatarMood.victory => 5,
      AvatarMood.thinking => 4,
      AvatarMood.defeat => 3,
      AvatarMood.surprised => 0,
      _ => s[Feature.eyes],
    };
    final brow = switch (pose.mood) {
      AvatarMood.surprised => -7.0,
      AvatarMood.thinking => 3.0,
      _ => -pose.rise * .5,
    };
    for (final x in [96.0, 144.0]) {
      if (eyes >= 6) {
        expressiveEye(eyes, x, brow);
        continue;
      }
      final closed = eyes == 2 || eyes == 1 && x > 120;
      if (closed || pose.blink > .88) {
        shape(
            Path()
              ..moveTo(x - 13, 122)
              ..quadraticBezierTo(x, 106, x + 13, 122),
            ink,
            6);
      } else {
        final h = eyes == 3 ? 26.0 : 40.0;
        c.save();
        final center = 137 - h / 2;
        c.translate(0, center * pose.blink);
        c.scale(1, 1 - pose.blink);
        box(x - 17, 137 - h, 34, h, 17, white);
        if (s[Feature.look] == 1) {
          final side = x < 120 ? -1 : 1;
          final y = 137 - h;
          shape(
              Path()
                ..moveTo(x - 14 * side, y + 8)
                ..quadraticBezierTo(x, y - 8, x + 15 * side, y + 8)
                ..quadraticBezierTo(x + 20 * side, y + 9, x + 23 * side, y + 3),
              ink,
              3.5);
        }
        final dx = pose.gaze.dx.clamp(-1.0, 1.0);
        final dy = pose.gaze.dy.clamp(-1.0, 1.0) * 2;
        final pupil = x +
            ((eyes == 4 ? 7 : (x < 120 ? 4.0 : -4.0)) * (1 - dx.abs()) +
                8 * dx);
        c.translate(0, dy);
        if (eyes == 5) {
          c.translate(3 * dx, 0);
          dot(x, 117, 14, ink);
          star(x, 117, 11, gold);
        } else {
          box(pupil - 8, 137 - h * .8, 16, h * .69, 8, ink);
          dot(pupil - 4, 141 - h * .8, 4, white);
        }
        c.restore();
      }
      if (suit == 1 || (cut != 2 && cut != 7)) {
        shape(
            Path()
              ..moveTo(x - 10, 95 + brow)
              ..quadraticBezierTo(
                  x, (eyes == 4 && x > 120 ? 79 : 88) + brow, x + 9, 94 + brow),
            cut == 0 ? shade : hair,
            4);
      }
    }
    box(113, 132, 14, 10, 5, shade);
    switch (s[Feature.detail]) {
      case 1:
        both(() {
          dot(72, 143, 2, shade);
          dot(80, 147, 2, shade);
          dot(83, 141, 2, shade);
        });
      case 2:
        both(() => box(65, 138, 24, 11, 6, Color(0x99ee5965)));
      case 5:
        star(163, 148, 10, gold);
    }
    final mouth = switch (pose.mood) {
      AvatarMood.victory => 5,
      AvatarMood.thinking => 3,
      AvatarMood.surprised => 2,
      AvatarMood.defeat => -1,
      _ => s[Feature.mouth],
    };
    final mustacheId = s[Feature.mustache];
    final y = switch (mustacheId) {
      0 => 151.0,
      3 || 7 || 10 => 160.0,
      _ => 158.0,
    };
    if (mustacheId != 0) mustache(mustacheId);
    switch (mouth) {
      case >= 6:
        expressiveMouth(mouth, y);
      case -1:
        shape(
            Path()
              ..moveTo(108, y + 9)
              ..quadraticBezierTo(120, y - 4, 132, y + 9),
            ink,
            5);
      case 0:
        shape(
            Path()
              ..moveTo(105, y)
              ..quadraticBezierTo(120, y + 15, 135, y),
            ink,
            5);
      case 2:
        dot(120, y + 6, 8, ink);
      case 3:
        box(109, y + 4, 22, 5, 3, ink);
      case 4:
        shape(
            Path()
              ..moveTo(102, y)
              ..quadraticBezierTo(107, y + 12, 127, y + 5),
            ink,
            5);
      default:
        final smile = Path()
          ..moveTo(99, y)
          ..lineTo(141, y)
          ..cubicTo(138, y + 26, 102, y + 26, 99, y);
        shape(smile, ink);
        c.save();
        c.clipPath(smile);
        dot(122, y + 22, 13, Color(0xfff16378));
        if (mouth == 5) box(103, y, 34, 7, 3, white);
        c.restore();
    }
    final g = s[Feature.glasses];
    if (g == 0) return;
    if (g >= 6) return eyewear(g);
    final rim = [ink, ink, navy, ink, Color(0xffc73d63), Color(0xff057e86)][g];
    box(116, 114, 8, 6, 3, rim);
    both(() {
      final lens = RRect.fromRectAndRadius(Rect.fromLTWH(71, 94, 49, 48),
          Radius.circular(g == 1 || g == 4 ? 25 : 12));
      if (g == 3) {
        c.drawRRect(lens, Paint()..color = ink);
        shape(
            Path()
              ..moveTo(80, 121)
              ..lineTo(95, 105),
            white.withValues(alpha: .35),
            5);
      }
      c.drawRRect(
          lens,
          Paint()
            ..color = rim
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4);
      box(60, 104, 12, 6, 3, rim);
      if (g == 5) {
        shape(
            Path()
              ..moveTo(72, 120)
              ..lineTo(62, 91)
              ..lineTo(96, 95),
            rim,
            5);
      }
    });
  }

  late final fabric = s.color(Feature.fabric);
  static const silk = Color(0xffffebba);
  static const braid = Color(0xffffcb61);

  void buta(double x, double y, double scale) {
    c.save();
    c.translate(x, y);
    c.scale(scale);
    shape(
        Path()
          ..moveTo(5, -10)
          ..cubicTo(-10, -6, -11, 9, -1, 9)
          ..cubicTo(13, 9, -1, 0, 5, -10),
        braid);
    dot(-1, 3, 3.1, dark(fabric));
    dot(-1, 3, 1.3, silk);
    c.restore();
  }

  void traditionalCoat() {
    box(93, 190, 54, 35, 7, silk);
    both(() {
      shape(
          Path()
            ..moveTo(80, 199)
            ..lineTo(94, 192)
            ..lineTo(120, 222)
            ..lineTo(120, 261)
            ..lineTo(80, 261),
          fabric);
      shape(
          Path()
            ..moveTo(93, 194)
            ..lineTo(118, 221)
            ..lineTo(118, 260),
          braid,
          3);
      if (suit == lezgi) {
        box(63, 218, 43, 26, 5, dark(fabric, .62));
        for (var k = 0; k < 5; k++) {
          final x = 67.0 + k * 8;
          box(x, 215, 5, 23, 2, silver);
          box(x - 1, 214, 7, 5, 2, white);
        }
      } else if (suit == talish) {
        box(72, 207, 13, 54, 4, dark(fabric, .45));
        for (var y = 217.0; y < 260; y += 14) {
          star(78.5, y, 6, braid);
        }
      } else if (suit == arkhaliq) {
        shape(
            Path()
              ..moveTo(69, 210)
              ..quadraticBezierTo(70, 245, 113, 246),
            braid,
            4);
        buta(94, 226, .9);
        dot(82, 233, 4, silk);
      } else if (suit == 7) {
        box(69, 226, 33, 17, 4, dark(fabric, .32));
        for (var k = 0; k < 4; k++) {
          final x = 72.0 + k * 8;
          box(x, 218, 5, 22, 2, silk);
          box(x - 1, 217, 7, 5, 2, braid);
        }
      } else {
        buta(89, 232, 1.05);
        dot(90, 248, 2, silk);
      }
    });
    for (final y in [227.0, 241.0, 255.0]) {
      box(112, y, 17, 4, 2, suit == lezgi ? silver : braid);
      dot(120, y + 2, 3.5, silk);
    }
  }

  void scarf() {
    both(() {
      shape(
          Path()
            ..moveTo(120, 15)
            ..cubicTo(13, 12, 30, 125, 28, 169)
            ..quadraticBezierTo(26, 213, 11, 235)
            ..lineTo(55, 250)
            ..quadraticBezierTo(83, 193, 59, 136)
            ..quadraticBezierTo(40, 76, 120, 46)
            ..close(),
          fabric);
      shape(
          Path()
            ..moveTo(120, 46)
            ..quadraticBezierTo(39, 76, 58, 136)
            ..quadraticBezierTo(82, 198, 54, 248),
          braid,
          4);
      shape(
          Path()
            ..moveTo(21, 235)
            ..quadraticBezierTo(33, 208, 34, 179),
          silk,
          2);
      shape(
          Path()
            ..moveTo(17, 229)
            ..lineTo(57, 243),
          braid,
          4);
      buta(48, 109, .83);
      buta(44, 153, .77);
      buta(49, 188, .86);
      buta(42, 220, .8);
      buta(64, 64, .92);
      buta(95, 39, .87);
      dot(45, 130, 2.5, silk);
      dot(49, 171, 2.5, silk);
      dot(78, 49, 2.5, silk);
    });
    dot(120, 31, 6, braid);
    dot(120, 31, 3, silk);
  }

  void papakh() {
    const wool = Color(0xff24202c);
    box(41, 13, 158, 66, 24, wool);
    for (var i = 0; i < 10; i++) {
      final x = 53.0 + 15 * i;
      dot(x, 21 + (i % 3) * 2.0, 13, wool);
      dot(x, 64 + (i % 2) * 2.0, 13, wool);
      for (var row = 0; row < 3; row++) {
        final y = 22.0 + row * 16 + (i.isEven ? 4 : 0);
        shape(
            Path()
              ..moveTo(x - 5, y)
              ..quadraticBezierTo(x, y - 7, x + 5, y),
            const Color(0xff403747),
            3);
      }
    }
    box(42, 62, 156, 17, 8, const Color(0xff191621));
  }

  void skullcap() {
    box(46, 12, 148, 62, 30, dark(fabric));
    box(45, 39, 150, 36, 10, fabric);
    for (final y in [39.0, 72.0]) {
      box(45, y, 150, 4, 2, braid);
    }
    for (var i = 0; i < 7; i++) {
      final x = 60.0 + i * 20;
      shape(
          Path()
            ..moveTo(x, 46)
            ..lineTo(x + 9, 57)
            ..lineTo(x, 68)
            ..lineTo(x - 9, 57)
            ..close(),
          braid,
          3);
      dot(x, 57, 3, silk);
    }
    both(() {
      shape(
          Path()
            ..moveTo(76, 37)
            ..quadraticBezierTo(86, 12, 120, 12),
          braid,
          2);
      dot(99, 30, 3, silk);
    });
    dot(120, 12, 6, braid);
  }

  static const charcoal = Color(0xff202330);
  static const tweed = Color(0xff865537);
  static const silver = Color(0xffd2e0ee);

  void cityJacket() {
    final retro = suit == bakuRetro;
    box(94, 198, 52, 64, 6, retro ? silk : white);
    both(() {
      shape(
          Path()
            ..moveTo(74, 208)
            ..lineTo(96, 195)
            ..lineTo(119, 248)
            ..lineTo(119, 262)
            ..lineTo(74, 262),
          retro ? tweed : charcoal);
      if (retro) {
        shape(
            Path()
              ..moveTo(94, 195)
              ..lineTo(70, 213)
              ..lineTo(86, 218)
              ..lineTo(78, 226)
              ..lineTo(119, 259),
            dark(tweed, .38));
      } else {
        for (final dx in [0.0, 9.0]) {
          shape(
              Path()
                ..moveTo(73 + dx, 206)
                ..quadraticBezierTo(57 + dx, 217, 49 + dx, 259),
              white,
              5);
        }
        shape(
            Path()
              ..moveTo(91, 199)
              ..lineTo(117, 247)
              ..lineTo(117, 260),
            silver,
            3);
      }
    });
    if (retro) {
      box(113, 215, 14, 27, 6, const Color(0xff9d2841));
      dot(120, 255, 4, braid);
    } else {
      shape(
          Path()
            ..moveTo(100, 207)
            ..quadraticBezierTo(120, 247, 140, 207),
          gold,
          4);
      box(116, 226, 8, 10, 2, gold);
      box(144, 226, 14, 5, 2, white);
    }
  }

  void flatCap() {
    final cloth = suit == qaqa ? charcoal : tweed;
    shape(
        Path()
          ..moveTo(34, 66)
          ..cubicTo(24, 12, 99, 3, 148, 16)
          ..quadraticBezierTo(191, 24, 215, 61)
          ..lineTo(181, 75)
          ..lineTo(51, 75)
          ..close(),
        cloth);
    for (final x in [55.0, 117.0, 182.0]) {
      shape(
          Path()
            ..moveTo(105, 13)
            ..quadraticBezierTo(x, 27, x, 62),
          Color.lerp(cloth, white, .18)!,
          3);
    }
    box(44, 58, 151, 18, 8, dark(cloth, .42));
    shape(
        Path()
          ..moveTo(64, 66)
          ..quadraticBezierTo(148, 47, 216, 63)
          ..quadraticBezierTo(211, 83, 166, 79)
          ..close(),
        dark(cloth));
    dot(104, 13, 6, cloth);
  }

  static const ruby = Color(0xffbd1648), leaf = Color(0xff198755);

  void wings(double x, double y) {
    box(x - 19, y - 5, 38, 5, 2, gold);
    box(x - 14, y + 1, 28, 4, 2, gold);
    dot(x, y, 8, gold);
    dot(x, y, 4, navy);
  }

  void saz() {
    c.save();
    c.translate(102, 254);
    c.rotate(.87);
    box(-7, -127, 14, 121, 4, tweed);
    for (var i = 0; i < 4; i++) {
      box(i.isEven ? -13 : 0, -125 + i * 8, 13, 5, 2, charcoal);
    }
    for (var i = 0; i < 7; i++) {
      box(-7, -90 + i * 9, 14, 2, 1, braid);
    }
    final bowl = Path()
      ..moveTo(0, -40)
      ..cubicTo(-17, -23, -57, 29, 0, 32)
      ..cubicTo(57, 29, 17, -23, 0, -40);
    shape(bowl, tweed, 8);
    shape(bowl, const Color(0xfff0aa4d));
    dot(0, 0, 9, tweed);
    for (final x in [-3.0, 0.0, 3.0]) {
      box(x, -100, 1, 116, 0, silk);
    }
    box(-13, 14, 26, 5, 2, tweed);
    c.restore();
  }

  void headwear() {
    if (suit >= chef) return costumeHat();
    switch (suit) {
      case ashig:
        papakh();
        box(42, 54, 156, 23, 8, fabric);
        for (var i = 0; i < 7; i++) {
          buta(60 + i * 20, 64, .65);
        }
      case khan:
        box(48, 9, 144, 60, 28, fabric);
        box(39, 41, 162, 35, 13, charcoal);
        box(43, 66, 154, 6, 3, braid);
        shape(
            Path()
              ..moveTo(120, 56)
              ..quadraticBezierTo(117, 9, 159, 4)
              ..quadraticBezierTo(159, 40, 120, 56),
            silk);
        dot(120, 55, 17, braid);
        dot(120, 55, 11, leaf);
        dot(117, 51, 4, white);
      case chess:
        box(55, 49, 130, 26, 7, braid);
        for (var i = 0; i < 8; i++) {
          box(60.0 + 15 * i, 55, 15, 14, 1, i.isEven ? charcoal : white);
        }
        box(111, 16, 18, 34, 5, gold);
        box(100, 23, 40, 11, 4, gold);
        dot(120, 59, 13, gold);
        dot(120, 59, 7, ruby);
      case pilot:
        shape(
            Path()
              ..moveTo(50, 60)
              ..lineTo(21, 31)
              ..quadraticBezierTo(120, -15, 219, 31)
              ..lineTo(190, 60)
              ..close(),
            navy);
        box(47, 45, 146, 23, 8, charcoal);
        box(48, 51, 144, 6, 3, gold);
        shape(
            Path()
              ..moveTo(47, 61)
              ..quadraticBezierTo(120, 106, 193, 61),
            charcoal);
        wings(120, 32);
      case football:
        box(44, 52, 152, 23, 8, white);
        for (var i = 0; i < 3; i++) {
          box(44, 52 + i * 8, 152, 7, 3,
              const [Color(0xff00a1ce), Color(0xffe83249), leaf][i]);
        }
        dot(120, 63, 11, white);
        dot(120, 63, 6, navy);
      case pomegranate:
        shape(
            Path()
              ..moveTo(38, 75)
              ..cubicTo(23, -5, 217, -5, 202, 75)
              ..quadraticBezierTo(120, 51, 38, 75),
            ruby);
        shape(
            Path()
              ..moveTo(100, 29)
              ..lineTo(93, 4)
              ..lineTo(113, 16)
              ..lineTo(122, 1)
              ..lineTo(133, 16)
              ..lineTo(149, 5)
              ..lineTo(140, 30),
            ruby);
        shape(
            Path()
              ..moveTo(141, 29)
              ..quadraticBezierTo(159, 0, 190, 10)
              ..quadraticBezierTo(176, 36, 141, 29),
            leaf);
        box(66, 38, 27, 8, 4, const Color(0xffff8290));
      case qaqa:
      case bakuRetro:
        flatCap();
      case lezgi:
        // A pale wool crown and a contrasting woven band.
        const woolEdge = Color(0xffb99377);
        box(36, 10, 168, 67, 23, woolEdge);
        for (var i = 0; i < 10; i++) {
          dot(51.0 + 15 * i, 19 + (i % 2) * 3.0, 15, woolEdge);
        }
        box(39, 13, 162, 63, 21, silk);
        for (var i = 0; i < 10; i++) {
          final x = 51.0 + 15 * i;
          dot(x, 19 + (i % 2) * 3.0, 12, silk);
          shape(
              Path()
                ..moveTo(x - 5, 38)
                ..quadraticBezierTo(x, 27, x + 5, 38),
              white,
              4);
        }
        box(40, 54, 160, 24, 9, fabric);
        for (var x = 56.0; x <= 184; x += 16) {
          shape(
              Path()
                ..moveTo(x - 7, 66)
                ..lineTo(x, 59)
                ..lineTo(x + 7, 66)
                ..lineTo(x, 73)
                ..close(),
              silver,
              2);
        }
      case talish:
        scarf();
        shape(
            Path()
              ..moveTo(49, 84)
              ..quadraticBezierTo(120, -6, 191, 84),
            dark(fabric, .45),
            19);
        for (var i = -4; i <= 4; i++) {
          final y = 40 + i * i * 2.45;
          dot(120 + 17.0 * i, y, 6, braid);
          dot(120 + 17.0 * i, y - 1, 3, silk);
        }
      case arkhaliq:
        box(57, 14, 126, 52, 23, fabric);
        box(50, 48, 140, 21, 9, dark(fabric, .35));
        box(50, 56, 140, 5, 2, braid);
        both(() {
          buta(91, 31, .9);
          for (var x = 60.0; x < 115; x += 15) {
            dot(x, 68, 5, braid);
          }
        });
        star(120, 56, 16, braid);
        dot(120, 56, 6, silk);
      case 6:
        scarf();
      case 7:
        papakh();
      case 8:
        skullcap();
      case 2:
        box(60, 35, 120, 35, 10, navy);
        shape(
            Path()
              ..moveTo(22, 34)
              ..lineTo(120, 4)
              ..lineTo(218, 34)
              ..lineTo(120, 57)
              ..close(),
            Color(0xff405687));
        shape(
            Path()
              ..moveTo(120, 34)
              ..lineTo(202, 39)
              ..lineTo(202, 85),
            gold,
            4);
        box(196, 77, 12, 21, 6, gold);
        dot(120, 34, 6, gold);
      case 3:
        shape(
            Path()
              ..moveTo(36, 123)
              ..cubicTo(14, -6, 226, -6, 204, 123),
            navy,
            14);
        both(() {
          box(24, 95, 36, 62, 18, navy);
          box(21, 102, 25, 48, 12, gold);
          box(26, 111, 8, 28, 4, orange);
        });
      case 4:
        shape(
            Path()
              ..moveTo(52, 71)
              ..quadraticBezierTo(61, 49, 85, 42),
            white.withValues(alpha: .6),
            9);
      case 5:
        shape(
            Path()
              ..moveTo(69, 66)
              ..lineTo(57, 14)
              ..lineTo(95, 39)
              ..lineTo(120, 6)
              ..lineTo(145, 39)
              ..lineTo(183, 14)
              ..lineTo(171, 66)
              ..close(),
            gold);
        box(67, 58, 106, 13, 6, orange);
        star(120, 43, 14, white);
        both(() => dot(83, 48, 6, Color(0xffcf485b)));
    }
  }
}
