import 'package:flutter/material.dart';

const fadeImageDuration = Duration(milliseconds: 320);

/// Fades a decoded image in. Images already in memory stay visible at once.
Widget fadeImageFrame(
  BuildContext context,
  Widget child,
  int? frame,
  bool wasSynchronouslyLoaded,
) {
  if (wasSynchronouslyLoaded) return child;
  return AnimatedOpacity(
    opacity: frame == null ? 0 : 1,
    duration: fadeImageDuration,
    curve: Curves.easeOut,
    child: child,
  );
}
