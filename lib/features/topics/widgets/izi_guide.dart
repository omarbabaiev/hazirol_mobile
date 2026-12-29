import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

const iziStages = ['Balaca İzi', 'Kəşfiyyatçı', 'Bilici', 'Usta'];
const iziThresholds = [0, 100, 500, 1500];
int iziLevel(int xp) =>
    iziThresholds.lastIndexWhere((n) => n <= xp).clamp(0, 3);
String outfitKey(String id) => 'izi_outfit:$id';

class IziGuide extends StatefulWidget {
  const IziGuide(
      {super.key,
      required this.size,
      this.preview,
      this.showDirection = true,
      this.onPath = false});
  final double size;
  final Outfit? preview;
  final bool onPath, showDirection;
  @override
  State<IziGuide> createState() => _GuideState();
}

class _GuideState extends State<IziGuide> with TickerProviderStateMixin {
  late final idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4800));
  late final hop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 920));
  int taps = 0;
  bool started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context)) {
      idle.reset();
      hop.value = 1;
    } else {
      if (!started && widget.onPath) hop.forward();
      if (!idle.isAnimating &&
          WidgetsBinding.instance is WidgetsFlutterBinding) {
        idle.repeat();
      }
    }
    started = true;
  }

  @override
  void dispose() {
    idle.dispose();
    hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.onPath ? AppScope.maybeOf(context) : null;
    final user = deps?.authRepository.currentUser;
    final level = iziLevel(user?.xpPoints ?? 0);
    final outfit = widget.onPath ? null : widget.preview;
    return Listener(
        onPointerUp: (_) {
          if (MediaQuery.disableAnimationsOf(context)) return;
          taps++;
          hop.forward(from: 0);
        },
        child: RepaintBoundary(
            child: SizedBox.square(
                dimension: widget.size,
                child: FittedBox(
                    child: SizedBox.square(
                        dimension: 320,
                        child: AnimatedBuilder(
                            animation: Listenable.merge([idle, hop]),
                            child: const Image(
                                image: AssetImage(
                                    'assets/images/izi_map_wave.png'),
                                width: 320,
                                height: 320,
                                excludeFromSemantics: true),
                            builder: (_, fox) {
                              final wave = math.sin(idle.value * 4 * math.pi);
                              final blink = (1 - (idle.value - .64).abs() * 48)
                                  .clamp(0.0, 1.0);
                              final u = hop.value;
                              final lift = math
                                  .sin(u * math.pi * (taps.isEven ? 2 : 1))
                                  .abs();
                              final tail = Path()
                                ..moveTo(193, 189)
                                ..lineTo(242, 141)
                                ..lineTo(320, 138)
                                ..lineTo(320, 310)
                                ..lineTo(186, 285)
                                ..lineTo(192, 224)
                                ..close();
                              final ears = Path()
                                ..moveTo(18, 0)
                                ..lineTo(18, 89)
                                ..lineTo(99, 41)
                                ..lineTo(140, 40)
                                ..lineTo(240, 87)
                                ..lineTo(240, 0)
                                ..close();
                              Widget piece(Path path, double angle,
                                      Alignment origin) =>
                                  Transform.rotate(
                                      angle: angle,
                                      alignment: origin,
                                      child: ClipPath(
                                          clipper: _Piece(path), child: fox));
                              return Transform.translate(
                                  offset: Offset(
                                      widget.onPath && taps == 0
                                          ? 64 * (1 - u)
                                          : 0,
                                      -lift * 26),
                                  child: Transform.rotate(
                                      angle: (taps.isOdd ? -.15 : .07) * lift,
                                      child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            piece(
                                                tail,
                                                .075 * wave + .09 * lift,
                                                const Alignment(.25, .54)),
                                            piece(
                                                ears,
                                                .034 * wave - .048 * lift,
                                                const Alignment(-.18, -.57)),
                                            ClipPath(
                                                clipper: _Piece(Path()
                                                  ..fillType =
                                                      PathFillType.evenOdd
                                                  ..addRect(const Rect.fromLTWH(
                                                      0, 0, 320, 320))
                                                  ..addPath(
                                                      tail, const Offset(4, 1))
                                                  ..addPath(ears,
                                                      const Offset(0, -6))),
                                                child: fox),
                                            Positioned.fill(
                                                child: CustomPaint(
                                                    painter:
                                                        _Look(outfit, blink))),
                                            if (outfit?.art case final art?)
                                              Positioned.fill(
                                                  child: AppSvgIcon(art,
                                                      size: 320)),
                                            if (level > 0)
                                              Positioned(
                                                  right: 8,
                                                  top: 6,
                                                  child: Icon(
                                                      [
                                                        Icons.star_rounded,
                                                        Icons
                                                            .workspace_premium_rounded,
                                                        Icons.diamond_rounded
                                                      ][level - 1],
                                                      color: [
                                                        Colors.amber,
                                                        Colors.orangeAccent,
                                                        Colors.cyanAccent
                                                      ][level - 1],
                                                      size: 52)),
                                            if (widget.onPath &&
                                                widget.showDirection)
                                              Positioned(
                                                  left: -21 + wave * 6,
                                                  top: 127,
                                                  child: const Icon(
                                                      Icons.arrow_back_rounded,
                                                      color: Color(0xffffc335),
                                                      size: 58,
                                                      shadows: [
                                                        Shadow(
                                                            color:
                                                                Colors.black38,
                                                            blurRadius: 5)
                                                      ])),
                                          ])));
                            }))))));
  }
}

class _Piece extends CustomClipper<Path> {
  const _Piece(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_Piece oldClipper) => false;
}

class _Look extends CustomPainter {
  const _Look(this.outfit, this.blink);
  final Outfit? outfit;
  final double blink;
  @override
  void paint(Canvas c, Size size) {
    final p = Paint();
    const navy = Color(0xff193255), gold = Color(0xffffcb40);
    for (final eye in [const Offset(90, 122), const Offset(164, 109)]) {
      if (blink > 0) {
        c.drawOval(Rect.fromCenter(center: eye, width: 56, height: 56 * blink),
            p..color = const Color(0xffff8425));
        c.drawArc(
            Rect.fromCenter(center: eye, width: 44, height: 18),
            0,
            math.pi,
            false,
            p
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6
              ..color = navy);
        p.style = PaintingStyle.fill;
      }
      if (outfit == Outfit.glasses) {
        c.drawCircle(
            eye,
            32,
            p
              ..color = navy
              ..strokeWidth = 7
              ..style = PaintingStyle.stroke);
      }
    }
    if (outfit == Outfit.glasses) {
      c.drawLine(const Offset(121, 116), const Offset(133, 114), p);
    }
    if (outfit == Outfit.student || outfit == Outfit.graduate) {
      c.drawPath(
          Path()
            ..moveTo(93, 191)
            ..lineTo(135, 215)
            ..lineTo(177, 183)
            ..lineTo(190, 264)
            ..quadraticBezierTo(135, 287, 81, 263)
            ..close(),
          p..color = outfit == Outfit.student ? const Color(0xff2177cc) : navy);
      c.drawPath(
          Path()
            ..moveTo(106, 196)
            ..lineTo(134, 251)
            ..lineTo(165, 192)
            ..lineTo(134, 206)
            ..close(),
          p..color = Colors.white);
      c.drawLine(
          const Offset(134, 207),
          const Offset(134, 238),
          p
            ..strokeWidth = 11
            ..color = gold);
    }
    if (outfit == Outfit.graduate) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(70, 21, 123, 43), const Radius.circular(10)),
          p..color = navy);
      c.drawPath(
          Path()
            ..moveTo(28, 32)
            ..lineTo(133, -5)
            ..lineTo(232, 26)
            ..lineTo(133, 56)
            ..close(),
          p..color = const Color(0xff384f89));
      c.drawLine(
          const Offset(214, 30),
          const Offset(214, 75),
          p
            ..color = gold
            ..strokeWidth = 6);
      c.drawCircle(const Offset(214, 77), 9, p);
    }
    if (outfit == Outfit.cap) {
      c.drawArc(const Rect.fromLTWH(64, 4, 136, 120), math.pi, math.pi, true,
          p..color = const Color(0xff1eadac));
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(35, 52, 156, 18), const Radius.circular(9)),
          p..color = const Color(0xff106e85));
      c.drawCircle(const Offset(130, 31), 12, p..color = gold);
    }
  }

  @override
  bool shouldRepaint(_Look oldDelegate) =>
      blink != oldDelegate.blink || outfit != oldDelegate.outfit;
}
