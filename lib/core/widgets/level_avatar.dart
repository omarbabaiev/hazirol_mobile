import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/rank_tier_palette.dart';
import 'package:hazirol_mobile/core/utils/xp_level.dart';
import 'package:hazirol_mobile/core/widgets/fade_image.dart';

/// Avatar with a metal-rank progress ring (current band → next rank).
class LevelAvatar extends StatelessWidget {
  const LevelAvatar({
    super.key,
    required this.initial,
    required this.xp,
    this.size = 60,
    this.image,
    this.showProgressRing = true,
    this.showLevelBadge = false,
    this.solidPlaceholder = false,
  });

  final String initial;
  final int xp;
  final double size;
  final ImageProvider? image;
  final bool showProgressRing;

  /// Kept for call-site compatibility; numeric level badges are disabled.
  final bool showLevelBadge;

  /// Opaque disk so a rank-frame hole stays filled when there is no photo.
  final bool solidPlaceholder;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final band = XpLevel.bandFor(xp);
    final progress = XpLevel.progress(xp);
    final palette = rankTierPalette(band.tier);
    final accent = palette.deep;
    final avatarSize = showProgressRing ? size * 0.8 : size;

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
                  progress: band.isMax ? 1 : progress.clamp(0.05, 1),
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
                color: solidPlaceholder
                    ? Color.alphaBlend(
                        accent.withValues(alpha: 0.78),
                        const Color(0xFF1A1208),
                      )
                    : null,
                gradient: solidPlaceholder
                    ? null
                    : LinearGradient(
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
              child: Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  Center(
                    child: _InitialText(
                      initial: initial,
                      fontSize: size * (solidPlaceholder ? 0.42 : 0.32),
                      color: solidPlaceholder ? Colors.white : accent,
                    ),
                  ),
                  if (image != null)
                    Image(
                      image: image!,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                      frameBuilder: fadeImageFrame,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                ],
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
