import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

/// Platform-adaptive pull-to-refresh (Cupertino on iOS, Material on Android).
class AppRefreshIndicator extends StatelessWidget {
  final Widget child;
  final RefreshCallback onRefresh;
  final Color? color;
  final double displacement;
  final double strokeWidth;
  final double edgeOffset;

  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.displacement = 40,
    this.strokeWidth = 2.5,
    this.edgeOffset = 0,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      color: color ?? AppColors.primary,
      displacement: displacement,
      strokeWidth: strokeWidth,
      edgeOffset: edgeOffset,
      child: child,
    );
  }
}
