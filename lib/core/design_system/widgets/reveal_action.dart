import 'package:flutter/material.dart';

/// Reserve the footer from frame one, but expose the action only at the end.
class RevealAction extends StatelessWidget {
  const RevealAction({super.key, required this.progress, required this.child});
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = const Interval(.48, .72, curve: Curves.easeOutCubic)
        .transform(progress.clamp(0, 1));
    return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: t == 0
            ? const SizedBox.shrink()
            : IgnorePointer(
                ignoring: t < .85,
                child: Opacity(
                    opacity: t,
                    child: Transform.translate(
                        offset: Offset(0, 12 * (1 - t)), child: child))));
  }
}
