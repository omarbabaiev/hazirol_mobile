import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/star_rating_row.dart';
import 'package:hazirol_mobile/features/achievements/achievement_definitions.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';

import 'medal_art.dart';

/// Duolingo + İzi styled vector crest framing a multi-tone achievement SVG,
/// with distinct tier finishes (locked, bronze, silver, gold/İzi) and optional
/// tier star pips.
class AchievementBadgeArt extends StatelessWidget {
  const AchievementBadgeArt({
    super.key,
    required this.progress,
    this.size = 82,
    this.showTierStars = true,
  }) : _collection = false;

  const AchievementBadgeArt.collection({
    super.key,
    required this.progress,
    required this.size,
  })  : showTierStars = false,
        _collection = true;

  final bool _collection;

  final AchievementProgress progress;
  final double size;
  final bool showTierStars;

  @override
  Widget build(BuildContext context) {
    if (_collection) return MedalArt.achievement(progress, size: size);
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final tier = progress.tier;
    final locked = tier == 0;
    final spec = progress.spec;

    final starSize = (size * 0.17).clamp(10.0, 18.0);
    final badgeHeight = size * 1.04;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: badgeHeight,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BadgeCrestPainter(
                        shape: spec.frameShape,
                        tier: tier,
                        primary: spec.primaryColor,
                        shadow: spec.shadowColor,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(bottom: size * 0.05),
                    child: Opacity(
                      opacity: locked ? 0.72 : 1,
                      child: AppSvgIcon(spec.svgAsset, size: size * 0.57),
                    ),
                  ),
                  if (locked)
                    Positioned(
                      right: size * 0.04,
                      bottom: size * 0.08,
                      child: Container(
                        width: (size * 0.28).clamp(18.0, 28.0),
                        height: (size * 0.28).clamp(18.0, 28.0),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              isDark ? const Color(0xFF1A2A30) : Colors.white,
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF3E5A63)
                                : const Color(0xFFCBD5E1),
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isDark
                                  ? const Color(0xFF0E1A1E)
                                  : const Color(0xFFCBD5E1),
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.lock_rounded,
                          size: (size * 0.16).clamp(11.0, 17.0),
                          color: palette.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (showTierStars) ...[
              SizedBox(height: (size * 0.04).clamp(2.0, 6.0)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (size * 0.10).clamp(6.0, 10.0),
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: locked
                      ? (isDark
                          ? palette.surfaceElevated
                          : const Color(0xFFF1F5F9))
                      : spec.tint(palette.brightness),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: locked
                        ? palette.border
                        : spec.primaryColor.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: StarRatingRow(
                  earned: tier,
                  max: progress.maxTier,
                  size: starSize,
                  spacing: 3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BadgeCrestPainter extends CustomPainter {
  const _BadgeCrestPainter({
    required this.shape,
    required this.tier,
    required this.primary,
    required this.shadow,
    required this.isDark,
  });

  final BadgeFrameShape shape;
  final int tier;
  final Color primary;
  final Color shadow;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.scale(w / 100, h / 104);

    final Color lipColor;
    final Color rimColor;
    final Color faceTop;
    final Color faceBottom;
    final Color innerBowl;

    if (tier == 0) {
      lipColor = isDark ? const Color(0xFF192B31) : const Color(0xFFCBD5E1);
      rimColor = isDark ? const Color(0xFF334C54) : const Color(0xFFE2E8F0);
      faceTop = isDark ? const Color(0xFF283E46) : const Color(0xFFF8FAFC);
      faceBottom = isDark ? const Color(0xFF1F3239) : const Color(0xFFE2E8F0);
      innerBowl = isDark ? const Color(0xFF1C2C32) : const Color(0xFFEDF2F7);
    } else {
      lipColor = shadow;
      rimColor = switch (tier) {
        1 => const Color(0xFFF4C57A),
        2 => const Color(0xFFE5F2FF),
        _ => const Color(0xFFFFD84D),
      };
      faceTop = Color.lerp(primary, Colors.white, tier == 3 ? 0.24 : 0.16)!;
      faceBottom = Color.lerp(primary, shadow, 0.28)!;
      innerBowl = Color.lerp(primary, Colors.black, isDark ? 0.22 : 0.12)!;
    }

    final crest = _buildCrestPath(shape);

    // 1. Tactile 3D bottom lip
    canvas.save();
    canvas.translate(0, 6);
    canvas.drawPath(crest, Paint()..color = lipColor);
    canvas.restore();

    // 2. Outer metallic/enamel rim
    final rim = Paint()..color = rimColor;
    if (tier > 0) {
      final legendary = tier >= 3 && shape == BadgeFrameShape.shield;
      rim.shader = SweepGradient(colors: [
        rimColor,
        Colors.white,
        rimColor,
        if (legendary) const Color(0xffb08cff),
        lipColor,
        Colors.white,
        rimColor
      ]).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    }
    canvas.drawPath(crest, rim);

    // 3. Main gradient body scaled inside rim
    canvas.save();
    canvas.translate(50, 50);
    canvas.scale(0.89, 0.89);
    canvas.translate(-50, -50);
    final bodyRect = const Rect.fromLTWH(4, 4, 92, 92);
    canvas.drawPath(
      crest,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [faceTop, faceBottom],
        ).createShader(bodyRect),
    );
    canvas.restore();

    // 4. Recessed inner badge bowl
    canvas.save();
    canvas.translate(50, 50);
    canvas.scale(0.74, 0.74);
    canvas.translate(-50, -50);
    canvas.drawPath(crest, Paint()..color = innerBowl.withValues(alpha: 0.72));
    canvas.restore();

    // 5. Specular Duolingo-style top sheen
    if (tier > 0) {
      final sheenPaint = Paint()
        ..color = Colors.white.withValues(alpha: tier == 3 ? 0.34 : 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        const Rect.fromLTWH(20, 14, 60, 48),
        math.pi * 1.12,
        math.pi * 0.42,
        false,
        sheenPaint,
      );
    }

    // 6. Tier 3 golden sparkles on upper corners
    if (tier >= 3) {
      _drawSparkle(canvas, const Offset(86, 16), 7.5, const Color(0xFFFFF4B8));
      _drawSparkle(canvas, const Offset(15, 22), 5.0, const Color(0xFFFFE57F));
    } else if (tier == 2) {
      _drawSparkle(canvas, const Offset(85, 18), 5.5, const Color(0xFFE0F2FE));
    }

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.28, center.dy - r * 0.28)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx + r * 0.28, center.dy + r * 0.28)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.28, center.dy + r * 0.28)
      ..lineTo(center.dx - r, center.dy)
      ..lineTo(center.dx - r * 0.28, center.dy - r * 0.28)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  Path _buildCrestPath(BadgeFrameShape shape) {
    switch (shape) {
      case BadgeFrameShape.shield:
        return Path()
          ..moveTo(50, 5)
          ..quadraticBezierTo(71, 13, 87, 15)
          ..quadraticBezierTo(91, 16, 91, 22)
          ..lineTo(91, 49)
          ..quadraticBezierTo(91, 79, 54, 94)
          ..quadraticBezierTo(50, 96, 46, 94)
          ..quadraticBezierTo(9, 79, 9, 49)
          ..lineTo(9, 22)
          ..quadraticBezierTo(9, 16, 13, 15)
          ..quadraticBezierTo(29, 13, 50, 5)
          ..close();

      case BadgeFrameShape.hexagon:
        final pts = <Offset>[];
        for (var i = 0; i < 6; i++) {
          final angle = -math.pi / 2 + i * math.pi / 3;
          pts.add(Offset(50 + 44 * math.cos(angle), 50 + 44 * math.sin(angle)));
        }
        return _roundedPolygon(pts, 10);

      case BadgeFrameShape.rosette:
        const lobes = 10;
        final path = Path();
        for (var i = 0; i < lobes; i++) {
          final a1 = -math.pi / 2 + i * (2 * math.pi / lobes);
          final aMid = a1 + math.pi / lobes;
          final a2 = a1 + 2 * math.pi / lobes;
          final p1 = Offset(50 + 39 * math.cos(a1), 50 + 39 * math.sin(a1));
          final c = Offset(50 + 49 * math.cos(aMid), 50 + 49 * math.sin(aMid));
          final p2 = Offset(50 + 39 * math.cos(a2), 50 + 39 * math.sin(a2));
          if (i == 0) path.moveTo(p1.dx, p1.dy);
          path.quadraticBezierTo(c.dx, c.dy, p2.dx, p2.dy);
        }
        return path..close();

      case BadgeFrameShape.medallion:
        return Path()..addOval(const Rect.fromLTWH(6, 6, 88, 88));
    }
  }

  Path _roundedPolygon(List<Offset> points, double radius) {
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final prev = points[(i - 1 + points.length) % points.length];
      final curr = points[i];
      final next = points[(i + 1) % points.length];
      final vPrev = (prev - curr);
      final vNext = (next - curr);
      final p1 = curr + vPrev / vPrev.distance * radius;
      final p2 = curr + vNext / vNext.distance * radius;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_BadgeCrestPainter old) =>
      shape != old.shape ||
      tier != old.tier ||
      primary != old.primary ||
      shadow != old.shadow ||
      isDark != old.isDark;
}
