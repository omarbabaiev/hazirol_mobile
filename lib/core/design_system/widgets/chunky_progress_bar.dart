import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Thick, pill-shaped animated progress bar with a subtle top highlight sheen.
class ChunkyProgressBar extends StatelessWidget {
  const ChunkyProgressBar({
    super.key,
    required this.value,
    this.color,
    this.trackColor,
    this.height = 14,
  });

  final double value;
  final Color? color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fillColor = color ?? palette.primary;
    final bgColor = trackColor ?? palette.border;
    final target = value.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        height: height,
        width: double.infinity,
        color: bgColor,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: target),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            if (animatedValue <= 0) {
              return const SizedBox.shrink();
            }
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: animatedValue.clamp(0.06, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                alignment: Alignment.topCenter,
                padding: EdgeInsets.fromLTRB(
                  height * 0.45,
                  height * 0.2,
                  height * 0.45,
                  0,
                ),
                child: Container(
                  height: (height * 0.24).clamp(2.5, 4.5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
