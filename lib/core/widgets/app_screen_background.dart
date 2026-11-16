import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

/// Opaque screen wash — solid base + gradient so route transitions never
/// flash through a transparent hole.
class AppScreenBackground extends StatelessWidget {
  const AppScreenBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.screenBackground(isDark),
        ),
        child: child,
      ),
    );
  }
}

/// Paints [AppScreenBackground] around every GetX page (survives transitions).
class AppScreenBackgroundMiddleware extends GetMiddleware {
  @override
  int? get priority => 999;

  @override
  Widget onPageBuilt(Widget page) => AppScreenBackground(child: page);
}
