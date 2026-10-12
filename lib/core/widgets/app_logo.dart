import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

class AppLogo extends StatelessWidget {
  final double size;

  /// Soft concentric rings + circular mark (splash / hero).
  final bool showRings;

  /// Metal / medal back: no fill, single-tone mark.
  final bool monochrome;
  final Color? monochromeColor;

  /// Inner mark only, so a flight animation can read its global rect.
  final Key? markKey;

  const AppLogo({
    super.key,
    this.size = 36,
    this.showRings = false,
    this.monochrome = false,
    this.monochromeColor,
    this.markKey,
  });

  @override
  Widget build(BuildContext context) {
    if (monochrome) {
      final color = monochromeColor ?? Colors.white.withValues(alpha: 0.88);
      return SizedBox(
        width: size,
        height: size,
        child: Icon(
          AppIcons.school,
          size: size * 0.92,
          color: color,
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Widget mark = markKey == null
        ? _LogoMark(
            size: size,
            isDark: isDark,
            circular: showRings,
          )
        : KeyedSubtree(
            key: markKey,
            child: _LogoMark(
              size: size,
              isDark: isDark,
              circular: showRings,
            ),
          );

    if (!showRings) return mark;

    final ringColor = isDark
        ? AppColors.primary.withValues(alpha: 0.22)
        : AppColors.primary.withValues(alpha: 0.14);
    final outer = size * 1.72;
    final mid = size * 1.36;

    return SizedBox(
      width: outer,
      height: outer,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: outer,
            height: outer,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor, width: 1.2),
            ),
          ),
          Container(
            width: mid,
            height: mid,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: ringColor.withValues(alpha: isDark ? 0.35 : 0.45),
                width: 1.2,
              ),
            ),
          ),
          mark,
        ],
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  final double size;
  final bool isDark;
  final bool circular;

  const _LogoMark({
    required this.size,
    required this.isDark,
    required this.circular,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primary.withValues(alpha: 0.18)
            : AppColors.primary.withValues(alpha: 0.12),
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius:
            circular ? null : BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.2),
        ),
      ),
      child: Icon(
        AppIcons.school,
        size: size * (circular ? 0.48 : 0.52),
        color: AppColors.primary,
      ),
    );
  }
}
