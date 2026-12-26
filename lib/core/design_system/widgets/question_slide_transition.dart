import 'package:flutter/material.dart';

const questionSlideTransitionDuration = Duration(milliseconds: 270);

/// The quiz & onboarding question motion: new content enters from the right
/// while outgoing content slides to the left.
Widget questionSlideTransition(
  Widget child,
  Animation<double> animation,
) {
  return AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, content) {
      final leaving = animation.status == AnimationStatus.reverse;
      final progress = Curves.easeOutCubic.transform(
        leaving ? 1 - animation.value : animation.value,
      );
      return FractionalTranslation(
        translation: Offset(leaving ? -progress : 1 - progress, 0),
        child: content,
      );
    },
  );
}
