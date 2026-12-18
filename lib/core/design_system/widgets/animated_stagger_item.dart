import 'package:flutter/material.dart';

import 'package:hazirol_mobile/core/design_system/widgets/mascot_speech_header.dart';

/// Finite staggered slide-and-fade entrance for option lists and cards.
class AnimatedStaggerItem extends StatelessWidget {
  const AnimatedStaggerItem({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final clock = SpeechStep.of(context);
    if (clock != null) {
      return AnimatedBuilder(
          animation: clock,
          child: child,
          builder: (context, inner) {
            final leaving = clock.status == AnimationStatus.reverse;
            final t = leaving
                ? Curves.easeInOut.transform(clock.value)
                : const Interval(.80, 1, curve: Curves.easeOutCubic)
                    .transform(clock.value);
            return IgnorePointer(
                ignoring: leaving || t < .8,
                child: ExcludeSemantics(
                    excluding: t == 0,
                    child: FractionalTranslation(
                      translation:
                          Offset((leaving ? -1.14 : 1.14) * (1 - t), 0),
                      child: Visibility(
                          visible: t > 0,
                          maintainState: true,
                          maintainAnimation: true,
                          maintainSize: true,
                          child: inner!),
                    )));
          });
    }
    final durationMs = (240 + (index * 55)).clamp(240, 560);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, inner) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: inner,
          ),
        );
      },
      child: child,
    );
  }
}
