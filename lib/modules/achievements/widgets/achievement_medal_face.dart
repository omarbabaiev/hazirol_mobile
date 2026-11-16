import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/models/profile_models.dart';

const kAchievementMedalGoldAsset = 'assets/images/medal_gold_front.png';

/// Per-achievement badge PNGs. Falls back to the generic gold disc.
String achievementBadgeAsset(String id) {
  return switch (id) {
    'first_test' => 'assets/images/achievement_badge_first_test.png',
    'streak_7' => 'assets/images/achievement_badge_streak_7.png',
    'mocker' => 'assets/images/achievement_badge_mocker.png',
    'xp_1000' => 'assets/images/achievement_badge_xp_1000.png',
    'tests_50' => 'assets/images/achievement_badge_tests_50.png',
    'victory' => 'assets/images/achievement_badge_victory.png',
    _ => kAchievementMedalGoldAsset,
  };
}

/// Nailiyyətlər siyahısı və detail üçün eyni ön üz üslubu.
class AchievementMedalFace extends StatelessWidget {
  const AchievementMedalFace({
    super.key,
    required this.achievement,
    this.size = 56,
    this.lineColor,
  });

  final AchievementModel achievement;
  final double size;

  /// Locked silhouette stroke color.
  final Color? lineColor;

  @override
  Widget build(BuildContext context) {
    if (!achievement.unlocked) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return AchievementMedalLineSilhouette(
        size: size,
        color: lineColor ??
            (isDark ? const Color(0xFF8B95A5) : const Color(0xFF3A4554)),
      );
    }

    return AchievementMedalGoldFront(
      size: size,
      assetPath: achievementBadgeAsset(achievement.id),
      unlocked: true,
    );
  }
}

/// Açılmamış rozetin 2D xətt silueti — ön üzün dairə və halqaları.
class AchievementMedalLineSilhouette extends StatelessWidget {
  const AchievementMedalLineSilhouette({
    super.key,
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: AchievementMedalLinePainter(color: color),
      ),
    );
  }
}

class AchievementMedalLinePainter extends CustomPainter {
  AchievementMedalLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final sw = (size.width / 104).clamp(1.1, 2.6);

    Paint stroke(double width, [double alpha = 1]) {
      return Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: alpha);
    }

    // Ön üz: xarici kənar, qalın halqa, iç üz, mərkəz.
    canvas.drawCircle(c, r * 0.96, stroke(sw * 1.7));
    canvas.drawCircle(c, r * 0.78, stroke(sw * 1.35, 0.95));
    canvas.drawCircle(c, r * 0.52, stroke(sw * 0.9, 0.7));
    canvas.drawCircle(c, r * 0.14, stroke(sw * 1.15, 0.9));
  }

  @override
  bool shouldRepaint(covariant AchievementMedalLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Metal rozet ön üzü — achievement-specific badge asset.
class AchievementMedalGoldFront extends StatelessWidget {
  const AchievementMedalGoldFront({
    super.key,
    required this.size,
    this.assetPath = kAchievementMedalGoldAsset,
    this.unlocked = true,
  });

  final double size;
  final String assetPath;
  final bool unlocked;

  static const _greyscale = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    final isGeneric = assetPath == kAchievementMedalGoldAsset;
    Widget image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: isGeneric ? BoxFit.cover : BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (!unlocked) {
      image = ColorFiltered(colorFilter: _greyscale, child: image);
    }

    return SizedBox(
      width: size,
      height: size,
      child: isGeneric
          ? ClipOval(
              child: Transform.scale(
                // Qara kənarı kəsib qızıl dairəni tam doldurmaq üçün
                scale: 1.06,
                child: image,
              ),
            )
          : image,
    );
  }
}

class AchievementMedalFacePainter extends CustomPainter {
  AchievementMedalFacePainter({
    required this.accent,
    required this.unlocked,
    required this.isBack,
  });

  final Color accent;
  final bool unlocked;
  final bool isBack;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final strokeScale = (size.width / 248).clamp(0.35, 1.0);

    final silver = Paint()
      ..shader = ui.Gradient.linear(
        Offset(c.dx - r, c.dy - r),
        Offset(c.dx + r, c.dy + r),
        const [
          Color(0xFFF2F2F2),
          Color(0xFFB8B8B8),
          Color(0xFFE8E8E8),
          Color(0xFF8F8F8F),
          Color(0xFFF5F5F5),
        ],
        const [0, 0.28, 0.5, 0.72, 1],
      );
    canvas.drawCircle(c, r, silver);

    final colorRing = Paint()
      ..shader = ui.Gradient.linear(
        Offset(c.dx, c.dy - r),
        Offset(c.dx, c.dy + r),
        [
          Color.lerp(accent, Colors.white, 0.35)!,
          accent,
          Color.lerp(accent, Colors.black, 0.35)!,
          accent,
          Color.lerp(accent, Colors.white, 0.2)!,
        ],
        const [0, 0.25, 0.5, 0.75, 1],
      );
    canvas.drawCircle(c, r * 0.965, colorRing);

    final innerR = r * 0.78;
    final face = Paint()
      ..shader = ui.Gradient.radial(
        Offset(c.dx - innerR * 0.25, c.dy - innerR * 0.35),
        innerR * 1.2,
        unlocked
            ? const [
                Color(0xFFECECEC),
                Color(0xFFC8C8C8),
                Color(0xFF9A9A9A),
                Color(0xFF6E6E6E),
              ]
            : const [
                Color(0xFFAAAAAA),
                Color(0xFF7A7A7A),
                Color(0xFF555555),
                Color(0xFF333333),
              ],
        const [0, 0.35, 0.7, 1],
      );
    canvas.drawCircle(c, innerR, face);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * strokeScale;
    final rings = <double>[0.72, 0.62, 0.52, 0.42, 0.32];
    for (final ring in rings) {
      final rr = r * ring;
      ringPaint.shader = ui.Gradient.linear(
        Offset(c.dx - rr, c.dy - rr),
        Offset(c.dx + rr, c.dy + rr),
        [
          Colors.white.withValues(alpha: 0.75),
          const Color(0xFF8A8A8A),
          Colors.white.withValues(alpha: 0.35),
          const Color(0xFF5A5A5A),
        ],
        const [0, 0.35, 0.65, 1],
      );
      canvas.drawCircle(c, rr, ringPaint);
      canvas.drawCircle(
        c,
        rr - 1.6 * strokeScale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 * strokeScale
          ..color = Colors.black.withValues(alpha: 0.22),
      );
    }

    final plateau = Paint()
      ..shader = ui.Gradient.radial(
        Offset(c.dx - r * 0.08, c.dy - r * 0.1),
        r * 0.28,
        [
          Colors.white.withValues(alpha: 0.55),
          const Color(0xFFB0B0B0),
          const Color(0xFF707070),
        ],
        const [0, 0.55, 1],
      );
    canvas.drawCircle(c, r * 0.22, plateau);

    canvas.drawCircle(
      c,
      r * 0.095,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 0.095,
          [
            Colors.black.withValues(alpha: 0.9),
            Colors.black.withValues(alpha: 0.55),
            Colors.transparent,
          ],
          const [0.35, 0.75, 1],
        ),
    );
    canvas.drawCircle(c, r * 0.07, Paint()..color = const Color(0xFF0A0A0A));

    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * strokeScale
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: isBack ? 0.18 : 0.28);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      -math.pi * 0.85,
      math.pi * 0.35,
      false,
      highlight,
    );
  }

  @override
  bool shouldRepaint(covariant AchievementMedalFacePainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.unlocked != unlocked ||
      oldDelegate.isBack != isBack;
}
