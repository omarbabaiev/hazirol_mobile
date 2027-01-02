import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';

/// The inviter pops in, makes room for the viewer, then both flames light up.
class FriendStreakInviteArt extends StatelessWidget {
  const FriendStreakInviteArt({
    super.key,
    required this.partner,
    required this.viewer,
  });

  final SocialPerson partner;
  final UserProfile viewer;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1600 : 0, end: 1600),
              duration:
                  reduce ? Duration.zero : const Duration(milliseconds: 1600),
              builder: (context, ms, _) {
                final pop = _phase(ms, 70, 380, Curves.easeOutBack);
                final split = _phase(ms, 450, 760, Curves.easeInOutCubic);
                final join = _phase(ms, 820, 1110, Curves.easeInOut);
                final ignite = _phase(ms, 930, 1430, Curves.easeOutBack);
                final dx = 50 * split - 14 * join;
                final y = 32 - 5 * ignite;
                final size = 1.12 - .12 * split;
                final ring = Color.lerp(context.palette.borderStrong,
                    context.palette.canvas, join)!;
                return SizedBox(
                  width: 280,
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _Flames(ms, ignite, y)),
                      ),
                      if (split > 0)
                        _portrait(
                          Offset(dx, y),
                          _phase(ms, 480, 800, Curves.easeOutBack),
                          ring,
                          MemberAvatar(
                            userId: viewer.id,
                            initials: viewer.displayName.characters.first,
                            isCurrentUser: true,
                            avatar: viewer.avatar,
                            photoFileId: viewer.profilePhotoFileId,
                            fallbackColor: AppColors.primary,
                            size: 80,
                            initialsWhileLoading: true,
                            animatedGaze: const Offset(-1, 0),
                          ),
                        ),
                      _portrait(
                        Offset(-dx, y),
                        size * pop,
                        ring,
                        MemberAvatar(
                          userId: partner.userId,
                          initials: partner.initials,
                          avatar: partner.avatar,
                          photoFileId: partner.photoFileId,
                          fallbackColor: AppColors.premium,
                          fallbackTextColor: Colors.white,
                          size: 80,
                          initialsWhileLoading: true,
                          animatedGaze: Offset(split, 0),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _portrait(
          Offset offset, double scale, Color ring, MemberAvatar child) =>
      Transform.translate(
        key: ValueKey(child.userId),
        offset: offset,
        child: Transform.scale(
          scale: scale,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
            child: Padding(padding: const EdgeInsets.all(3), child: child),
          ),
        ),
      );
}

double _phase(double ms, double start, double end, Curve curve) =>
    curve.transform(((ms - start) / (end - start)).clamp(0.0, 1.0));

class _Flames extends CustomPainter {
  const _Flames(this.ms, this.ignite, this.y);
  final double ms, ignite, y;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2 + y);
    if (ms < 750) _burst(canvas);
    if (ignite <= 0) return;

    // The two rounded flame tips echo İzi's ears. Grow out from behind the pair.
    canvas.scale(.8 + .2 * ignite, .48 + .52 * ignite);
    final flicker = 4 * math.sin((ms - 1600) * math.pi / 720);
    final fire = Path()
      ..moveTo(-91, 0)
      ..lineTo(-90, -53)
      ..quadraticBezierTo(-90, -69, -76, -63)
      ..lineTo(-64, -58)
      ..lineTo(-43, -77 + flicker)
      ..quadraticBezierTo(-34, -86 + flicker, -25, -77 + flicker)
      ..lineTo(0, -50)
      ..lineTo(27, -74 - flicker)
      ..quadraticBezierTo(36, -83 - flicker, 45, -74 - flicker)
      ..lineTo(77, -38)
      ..cubicTo(119, 10, 60, 85, 0, 43)
      ..cubicTo(-35, 73, -91, 48, -91, 0)
      ..close();
    canvas.drawPath(
        fire,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.streak, AppColors.iziOrange, Color(0xFFFF711B)],
          ).createShader(const Rect.fromLTRB(-91, -80, 91, 55)));
  }

  void _burst(Canvas canvas) {
    final t = _phase(ms, 90, 750, Curves.easeOutQuad);
    if (t <= 0) return;
    final paint = Paint();
    for (int i = 0; i < 14; i++) {
      final angle = i * math.pi / 7 + .21;
      final radius = 28 + (i.isEven ? 95 : 75) * t;
      canvas.save();
      canvas.translate(
          math.cos(angle) * radius, math.sin(angle) * radius * .64 - 18 * t);
      canvas.rotate(angle + t * 2);
      paint.color = (i.isEven ? AppColors.primary : AppColors.iziOrange)
          .withValues(alpha: 1 - t * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: 7, height: 7 + 19 * (1 - t)),
          const Radius.circular(3),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Flames oldDelegate) => ms != oldDelegate.ms;
}
