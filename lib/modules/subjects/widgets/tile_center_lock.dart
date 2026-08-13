import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

/// Kilid overlay — bağlı tile-ın həndəsi ortasında.
class TileCenterLock extends StatelessWidget {
  const TileCenterLock({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: Icon(
        AppIcons.lock,
        size: size,
        color: AppColors.textSecondary(isDark),
      ),
    );
  }
}
