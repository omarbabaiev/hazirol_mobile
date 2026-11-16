import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

/// Brand mark — transparent `assets/images/app_logo.png` (H + pen).
class AppLogo extends StatelessWidget {
  static const assetPath = 'assets/images/app_logo.png';

  final double size;

  /// Soft outer padding for splash / hero layout (flight markRect uses this).
  final bool showRings;

  /// Single-tone mark for medals / overlays.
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
    final Widget mark = markKey == null
        ? _LogoImage(
            size: size,
            monochrome: monochrome,
            monochromeColor: monochromeColor,
          )
        : KeyedSubtree(
            key: markKey,
            child: _LogoImage(
              size: size,
              monochrome: monochrome,
              monochromeColor: monochromeColor,
            ),
          );

    if (!showRings) return mark;

    // Keep outer footprint for splash → track / login flight geometry.
    final outer = size * 1.72;
    return SizedBox(
      width: outer,
      height: outer,
      child: Center(child: mark),
    );
  }
}

class _LogoImage extends StatelessWidget {
  const _LogoImage({
    required this.size,
    required this.monochrome,
    this.monochromeColor,
  });

  final double size;
  final bool monochrome;
  final Color? monochromeColor;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      AppLogo.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (monochrome) {
      final color = monochromeColor ?? Colors.white.withValues(alpha: 0.88);
      image = ColorFiltered(
        colorFilter: ColorFilter.mode(color, BlendMode.srcATop),
        child: image,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: image,
    );
  }
}

/// Compact circular brand mark for auth screens (splash flight target).
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 64,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? AppColors.primaryLight : AppColors.primary,
          width: 2.5,
        ),
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: Image.asset(
          AppLogo.assetPath,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
