import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Skeletonizer wrapper with shimmer and content transition animation.
class AppSkeletonizer extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const AppSkeletonizer({
    super.key,
    required this.enabled,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: enabled,
      enableSwitchAnimation: true,
      child: child,
    );
  }
}
