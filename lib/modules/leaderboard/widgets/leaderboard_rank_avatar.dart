import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/widgets/remote_avatar.dart';
import 'package:hazirol_mobile/modules/leaderboard/rank_mark.dart';

/// Metal bezel around an avatar, with the division numeral set into the ring.
class LeaderboardRankAvatar extends StatelessWidget {
  const LeaderboardRankAvatar({
    super.key,
    required this.fileId,
    required this.initial,
    required this.xp,
    required this.rankLabel,
    this.surfaceColor,
    this.size = 48,
  });

  final String? fileId;
  final String initial;
  final int xp;
  final String? rankLabel;

  /// Card color behind the avatar. The bezel gap and medal edge use it.
  final Color? surfaceColor;
  final double size;

  static const _ringWidth = 3.25;
  static const _gap = 1.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = surfaceColor ?? AppColors.surface(isDark);
    final mark = RankMark.parse(rankLabel);
    final metal = mark == null ? null : _metalFor(mark.tier);
    final roman = mark?.roman ?? '';
    final hasRoman = roman.isNotEmpty;
    final scale = size / 48;
    final ringWidth = _ringWidth * scale;
    final gap = _gap * scale;
    final photo = size - (ringWidth + gap) * 2;
    final avatarSize = metal == null ? size : photo / 0.88;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (metal != null)
            CustomPaint(
              size: Size.square(size),
              painter: _MetalRingPainter(
                light: metal.light,
                deep: metal.deep,
                ringWidth: ringWidth,
                gap: gap,
                gapColor: surface,
              ),
            ),
          RemoteAvatar(
            fileId: fileId,
            initial: initial,
            xp: xp,
            size: avatarSize,
            showProgressRing: false,
            showLevelBadge: false,
          ),
          if (hasRoman && metal != null)
            Positioned(
              bottom: -4 * scale,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 5 * scale,
                  vertical: 1 * scale,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [metal.mid, metal.deep],
                  ),
                  borderRadius: BorderRadius.circular(8 * scale),
                  border: Border.all(color: surface, width: 1.5 * scale),
                ),
                child: Text(
                  roman,
                  style: TextStyle(
                    color: metal.ink,
                    fontSize: 9 * scale,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Metal {
  const _Metal({
    required this.light,
    required this.mid,
    required this.deep,
    required this.ink,
  });

  final Color light;
  final Color mid;
  final Color deep;
  final Color ink;
}

_Metal _metalFor(String tier) {
  switch (tier) {
    case 'SILVER':
      return const _Metal(
        light: Color(0xFFF4F7FA),
        mid: Color(0xFFC5D0DA),
        deep: Color(0xFF6E7C8A),
        ink: Color(0xFF1C2833),
      );
    case 'GOLD':
      return const _Metal(
        light: Color(0xFFFFE7A3),
        mid: Color(0xFFF0C14B),
        deep: Color(0xFFB8860B),
        ink: Color(0xFF3A2408),
      );
    case 'PLATINUM':
      return const _Metal(
        light: Color(0xFFF3F6FF),
        mid: Color(0xFFB7C6E4),
        deep: Color(0xFF5C739E),
        ink: Color(0xFF142033),
      );
    case 'DIAMOND':
      return const _Metal(
        light: Color(0xFFD7F6FF),
        mid: Color(0xFF5EC8EA),
        deep: Color(0xFF157EAB),
        ink: Colors.white,
      );
    case 'BRONZE':
    default:
      return const _Metal(
        light: Color(0xFFF3C49A),
        mid: Color(0xFFD4894A),
        deep: Color(0xFF8A4B1F),
        ink: Color(0xFF2C1608),
      );
  }
}

class _MetalRingPainter extends CustomPainter {
  const _MetalRingPainter({
    required this.light,
    required this.deep,
    required this.ringWidth,
    required this.gap,
    required this.gapColor,
  });

  final Color light;
  final Color deep;
  final double ringWidth;
  final double gap;
  final Color gapColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2;
    final bounds = Rect.fromCircle(center: center, radius: outer);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, Color.lerp(light, deep, 0.55)!, deep],
      ).createShader(bounds);
    canvas.drawCircle(center, outer - ringWidth / 2, ring);

    final gapPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = gap
      ..color = gapColor;
    canvas.drawCircle(center, outer - ringWidth - gap / 2, gapPaint);
  }

  @override
  bool shouldRepaint(covariant _MetalRingPainter oldDelegate) {
    return oldDelegate.light != light ||
        oldDelegate.deep != deep ||
        oldDelegate.ringWidth != ringWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.gapColor != gapColor;
  }
}
