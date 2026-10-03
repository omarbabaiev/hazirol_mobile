import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';

/// Level ring + rank-meyarlı badge (starter → gold).
class LevelAvatar extends StatelessWidget {
  const LevelAvatar({
    super.key,
    required this.initial,
    required this.xp,
    this.size = 60,
    this.image,
    this.showProgressRing = true,
    this.showLevelBadge = true,
  });

  final String initial;
  final int xp;
  final double size;
  final ImageProvider? image;
  final bool showProgressRing;
  final bool showLevelBadge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final level = XpLevel.levelFor(xp);
    final progress = XpLevel.progress(xp);
    final tier = XpLevel.tierFor(xp);
    final accent = tier.accent;
    final avatarSize = showProgressRing ? size * 0.8 : size * 0.88;
    final badgeMin = size * 0.37;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (showProgressRing)
            Positioned.fill(
              child: CustomPaint(
                painter: _LevelRingPainter(
                  progress: progress.clamp(0.05, 1),
                  trackColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.border(isDark),
                  progressColor: accent,
                ),
              ),
            ),
          Center(
            child: Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: 0.42),
                    accent.withValues(alpha: 0.14),
                  ],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: image != null
                  ? Image(
                      image: image!,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) => progress == null
                          ? child
                          : _InitialText(
                              initial: initial,
                              fontSize: size * 0.32,
                              color: accent,
                            ),
                      errorBuilder: (_, __, ___) => _InitialText(
                        initial: initial,
                        fontSize: size * 0.32,
                        color: accent,
                      ),
                    )
                  : _InitialText(
                      initial: initial,
                      fontSize: size * 0.32,
                      color: accent,
                    ),
            ),
          ),
          if (showLevelBadge)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
              constraints: BoxConstraints(
                minWidth: badgeMin,
                minHeight: badgeMin,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: size * 0.08,
                vertical: size * 0.03,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: tier.badgeColor,
                border: Border.all(
                  color: isDark ? AppColors.darkBackground : Colors.white,
                  width: 1.6,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '$level',
                style: TextStyle(
                  fontSize: size * 0.18,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  color: tier.badgeTextColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialText extends StatelessWidget {
  const _InitialText({
    required this.initial,
    required this.fontSize,
    required this.color,
  });

  final String initial;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      initial,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }
}

class _LevelRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _LevelRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = 2.2;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        colors: [
          progressColor.withValues(alpha: 0.35),
          progressColor,
          Color.lerp(progressColor, Colors.white, 0.35)!,
        ],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LevelRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
