import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

import '../achievement_store.dart';
import '../medals.dart';

extension MedalAppearance on Medal {
  (Color, String) get _style => switch (this) {
        Medal.start => (const Color(0xff00b9b1), AppIconAssets.nodeBook),
        Medal.aim => (const Color(0xff7680ff), AppIconAssets.iziGoal),
        Medal.orbit => (const Color(0xfff69324), AppIconAssets.starFilled),
        Medal.rhythm => (const Color(0xffff586d), AppIconAssets.streakFlame),
        Medal.reader => (const Color(0xff2aa3ea), AppIconAssets.hintBulb),
        Medal.retry => (const Color(0xff9b64ef), AppIconAssets.shieldVerify),
        Medal.sprint => (const Color(0xff01b483), AppIconAssets.xpBolt),
        Medal.week => (
            const Color(0xfffa6c31),
            AppIconAssets.onboardingGoalSun
          ),
        Medal.scholar => (const Color(0xff406cdb), AppIconAssets.nodeBook),
        Medal.galaxy => (const Color(0xffb24ad9), AppIconAssets.diamond),
        Medal.marathon => (const Color(0xffe74482), AppIconAssets.streakFlame),
        Medal.legend => (const Color(0xff254181), AppIconAssets.crown),
      };

  Color get accent => _style.$1;
  String get _icon => _style.$2;
}

/// Medals put İzi on the front and the goal on the back. Achievements
/// feature their own illustration with the earned tier stamped on the rim.
class _Design {
  _Design.medal(Medal medal)
      : accent = medal.accent,
        icon = medal._icon,
        image = medal.image,
        tier = null;

  _Design.achievement(AchievementProgress item)
      : accent = item.spec.primaryColor,
        icon = item.spec.svgAsset,
        image = switch (item.tier) {
          3 => 'mascot_fox_celebrate',
          2 => 'izi_map_star',
          _ => 'izi_map_wave',
        },
        tier = item.tier;

  final Color accent;
  final String icon;
  final String image;
  final int? tier;
}

/// The still version used in the collection, quiz results and locked details.
class MedalArt extends StatelessWidget {
  MedalArt(Medal medal, {super.key, this.locked = false, this.size = 84})
      : _design = _Design.medal(medal);

  MedalArt.achievement(AchievementProgress item,
      {super.key, required this.size})
      : _design = _Design.achievement(item),
        locked = !item.isUnlocked;

  final _Design _design;
  final bool locked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ExcludeSemantics(
        child: SizedBox.square(
      dimension: size,
      child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: size * .94,
            height: size * .94,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(
                  color: locked ? p.borderStrong : const Color(0xffd58613),
                  offset: Offset(0, size * .055)),
            ]),
            child: _Face(_design, diameter: size * .94, locked: locked),
          )),
    ));
  }
}

class _Face extends StatelessWidget {
  const _Face(this.design,
      {required this.diameter, this.locked = false, this.reverse = false});
  final _Design design;
  final double diameter;
  final bool locked;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = design.accent;
    final showIcon = design.tier == null ? reverse : !reverse;
    final silhouette = Color.lerp(p.borderStrong, p.muted, .32);
    final d = diameter;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: locked ? p.border : null,
          gradient: locked
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                      Color(0xffffef91),
                      Color(0xffffcd38),
                      Color(0xffffb412),
                      Color(0xffffe775)
                    ],
                  stops: [
                      .05,
                      .36,
                      .69,
                      .94
                    ])),
      child: Stack(alignment: Alignment.center, children: [
        Container(
            width: d * .86,
            height: d * .86,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: locked ? p.surface : accent,
                border: Border.all(
                    width: d * .022,
                    color: locked ? p.borderStrong : const Color(0xffec9f1a))),
            child: ClipOval(
                child: Stack(
                    fit: StackFit.expand,
                    alignment: Alignment.center,
                    children: [
                  if (!locked)
                    Transform.rotate(
                        angle: .6,
                        child: Center(
                            child: Container(
                                width: d * .28,
                                height: d,
                                color: Colors.white24))),
                  if (showIcon)
                    Center(
                        child: AppSvgIcon(design.icon,
                            size: d * (reverse ? .53 : .61),
                            color: locked ? silhouette : null,
                            blendMode: BlendMode.srcIn))
                  else
                    Positioned(
                        top: d * .045,
                        left: d * .035,
                        right: d * .035,
                        child: Image.asset('assets/images/${design.image}.png',
                            color: locked ? silhouette : null,
                            fit: BoxFit.contain,
                            height: d * .77)),
                ]))),
        if (!locked)
          Positioned(
              left: d * .09,
              top: d * .12,
              child: Icon(Icons.auto_awesome_rounded,
                  size: d * .18, color: Colors.white)),
        if (!reverse)
          Positioned(
              right: d * .11,
              bottom: d * .11,
              child: Container(
                  width: d * .255,
                  height: d * .255,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: locked
                          ? p.muted
                          : Color.lerp(accent, Colors.black, .24),
                      border: Border.all(
                          width: d * .028,
                          color: locked ? p.surface : const Color(0xffffda52))),
                  child: locked
                      ? Icon(Icons.lock_rounded,
                          color: p.canvas, size: d * .135)
                      : design.tier == null
                          ? AppSvgIcon(design.icon, size: d * .17)
                          : Text('${design.tier}',
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: d * .15,
                                  height: 1,
                                  fontWeight: FontWeight.w900)))),
      ]),
    );
  }
}

/// Only mounted for an earned medal. The two faces and the milled edge use
/// the same camera and model transform, including when viewed edge-on.
class SpinningMedal extends StatefulWidget {
  SpinningMedal(Medal medal, {super.key, required this.size})
      : _design = _Design.medal(medal);

  SpinningMedal.achievement(AchievementProgress item,
      {super.key, required this.size})
      : assert(item.isUnlocked),
        _design = _Design.achievement(item);

  final _Design _design;
  final double size;

  @override
  State<SpinningMedal> createState() => _SpinningMedalState();
}

class _SpinningMedalState extends State<SpinningMedal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1450))
      ..forward();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _replay() {
    if (_spin.isAnimating) return;
    AppHaptics.light();
    _spin.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.size * .94;
    final front = RepaintBoundary(child: _Face(widget._design, diameter: d));
    final back = RepaintBoundary(
        child: _Face(widget._design, diameter: d, reverse: true));
    return Semantics(
      button: true,
      label: widget._design.tier == null ? 'Medalı fırlat' : 'Nişanı fırlat',
      excludeSemantics: true,
      onTap: _replay,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _replay,
        child: SizedBox.square(
          dimension: widget.size,
          child: Center(
            child: AnimatedBuilder(
              animation: _spin,
              builder: (context, _) => _frame(d, front, back),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(double diameter, Widget front, Widget back) {
    final t = _spin.value;
    final yaw = 2 * math.pi * Curves.easeInOut.transform(t);
    final lift = math.sin(t * math.pi);
    final pitch = .24 + lift * .2;
    final camera = diameter * 5;
    final halfDepth = diameter * .075;
    final model = Matrix4.identity()
      ..setEntry(3, 2, -1 / camera)
      ..rotateX(pitch)
      ..rotateY(yaw);
    final obverse = Matrix4.copy(model)..translate(0.0, 0.0, halfDepth);
    final reverse = Matrix4.copy(model)..translate(0.0, 0.0, -halfDepth);
    final facing = math.cos(yaw) * math.cos(pitch);
    // At grazing angles the camera can see the rim alone.
    final visible = facing.abs() > halfDepth / camera;
    final face =
        facing > 0 ? obverse : (Matrix4.copy(reverse)..rotateY(math.pi));
    return Transform.translate(
      offset: Offset(0, -diameter * .065 * lift),
      child: CustomPaint(
        painter: _EdgePainter(obverse, reverse),
        child: SizedBox.square(
          dimension: diameter,
          child: visible
              ? Transform(
                  alignment: Alignment.center,
                  transform: face,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (facing > 0) front else back,
                      if (_spin.isAnimating)
                        ClipOval(
                            child: DecoratedBox(
                                decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-2 + 3.5 * t, -.3),
                            end: Alignment(-1.4 + 3.5 * t, 0),
                            colors: const [
                              Colors.transparent,
                              Colors.white30,
                              Colors.transparent
                            ],
                          ),
                        ))),
                    ],
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.front, this.back);
  final Matrix4 front;
  final Matrix4 back;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    canvas.translate(radius, radius);
    // Project matching points on the two rims. Only outward-facing strips
    // are visible. Their screen-space normal controls the gold highlights.
    const segments = 80;
    final fill = Paint()..isAntiAlias = false;
    final groove = Paint()
      ..color = const Color(0x60904500)
      ..strokeWidth = radius * .018;
    var a = MatrixUtils.transformPoint(front, Offset(radius, 0));
    var b = MatrixUtils.transformPoint(back, Offset(radius, 0));
    for (var i = 1; i <= segments; i++) {
      final point = Offset.fromDirection(i * 2 * math.pi / segments, radius);
      final c = MatrixUtils.transformPoint(front, point);
      final d = MatrixUtils.transformPoint(back, point);
      final tangent = c - a;
      final side = b - a;
      if (tangent.dx * side.dy - tangent.dy * side.dx < 0) {
        final light =
            (.5 + (.4 * tangent.dx - .3 * tangent.dy) / tangent.distance)
                .clamp(0.0, 1.0);
        fill.color = Color.lerp(
            const Color(0xffb85a08), const Color(0xffffed79), light)!;
        canvas.drawPath(
            Path()
              ..moveTo(a.dx, a.dy)
              ..lineTo(c.dx, c.dy)
              ..lineTo(d.dx, d.dy)
              ..lineTo(b.dx, b.dy)
              ..close(),
            fill);
        canvas.drawLine(a, b, groove);
      }
      a = c;
      b = d;
    }
  }

  @override
  bool shouldRepaint(_EdgePainter oldDelegate) =>
      front != oldDelegate.front || back != oldDelegate.back;
}
