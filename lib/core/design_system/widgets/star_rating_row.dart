import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

/// Displays 0 to 3 earned stars with crisp Duolingo-style SVG states.
class StarRatingRow extends StatelessWidget {
  const StarRatingRow({
    super.key,
    required this.earned,
    this.max = 3,
    this.size = 18,
    this.spacing = 4,
    this.emptyColor,
  });

  final int earned;
  final int max;
  final double size;
  final double spacing;
  final Color? emptyColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final Color? inactive = emptyColor ??
        (palette.brightness == Brightness.dark ? palette.borderStrong : null);

    return Semantics(
      label: '$earned/$max ulduz',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < max; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            AppSvgIcon(
              i < earned ? AppIconAssets.starFilled : AppIconAssets.starEmpty,
              size: size,
              color: i < earned ? null : inactive,
              blendMode: BlendMode.srcIn,
            ),
          ],
        ],
      ),
    );
  }
}
