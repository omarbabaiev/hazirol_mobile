import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/profile_friends.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Five positions across the feed, with one more invitation always available.
class FeedFriends extends StatelessWidget {
  const FeedFriends({super.key, required this.people, required this.onProfile});

  final List<SocialPerson> people;
  final ValueChanged<SocialPerson> onProfile;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = ((constraints.maxWidth - 48) / 5).clamp(48.0, 72.0);
        final size = width * .84;
        Widget slot(int i) {
          final person = people.elementAtOrNull(i);
          return SizedBox(
            width: width,
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: reduce ? 0 : 240),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
              child: person == null
                  ? Tooltip(
                      key: ValueKey('add-friend-$i'),
                      message: 'Dost tap',
                      child: InkResponse(
                        onTap: () => showFriendSearch(context),
                        radius: size / 2,
                        child: SizedBox.square(
                          dimension: size,
                          child: Center(
                            child: CustomPaint(
                              painter: _DashedCircle(p.border),
                              child: Container(
                                width: size * .7,
                                height: size * .7,
                                decoration: BoxDecoration(
                                    color: p.surface, shape: BoxShape.circle),
                                child: Icon(Icons.add_rounded,
                                    color: p.muted, size: size * .46),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : InkWell(
                      key: ValueKey('friend-${person.userId}'),
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onProfile(person),
                      child: Column(children: [
                        MemberAvatar(
                          userId: person.userId,
                          initials: person.initials,
                          fallbackColor: p.surfaceElevated,
                          fallbackTextColor: p.ink,
                          size: size,
                          avatar: person.avatar,
                          photoFileId: person.photoFileId,
                        ),
                        const SizedBox(height: 6),
                        Text(person.displayName.trim().split(' ').first,
                            semanticsLabel: person.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: p.ink,
                                fontSize: AppFontSize.xs,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
            ),
          );
        }

        // Keep the add action within reach, even when the avatar list scrolls.
        return Center(
          child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: width * 4,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children:
                            List.generate(math.max(4, people.length), slot)),
                  ),
                ),
                slot(math.max(4, people.length)),
              ]),
        );
      }),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).inflate(size.width * .1);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4
      ..color = color;
    const step = 2 * math.pi / 14;
    for (var i = 0; i < 14; i++) {
      canvas.drawArc(bounds, i * step, step * .55, false, pen);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) => oldDelegate.color != color;
}
