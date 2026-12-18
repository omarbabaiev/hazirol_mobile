import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// 7-day weekly streak strip highlighting active days in warm amber.
class WeeklyStreakStrip extends StatelessWidget {
  const WeeklyStreakStrip({
    super.key,
    this.activeDays = 1,
  });

  final int activeDays;

  static const _dayLabels = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final today = DateTime.now().weekday - 1;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < _dayLabels.length; i++)
          _DayDot(
            label: _dayLabels[i],
            active: i <= today && i > today - activeDays,
            palette: palette,
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.active,
    required this.palette,
  });

  final String label;
  final bool active;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final dot = active
        ? const AppSvgIcon(AppIconAssets.iziStreak, size: 34)
        : Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surfaceElevated,
              shape: BoxShape.circle,
              border: Border.all(color: palette.borderStrong, width: 1.5),
            ),
            child: PhosphorIcon(PhosphorIconsFill.circle,
                size: 6, color: palette.borderStrong),
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (active)
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.4, end: 1.0),
            duration: const Duration(milliseconds: 520),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: dot,
          )
        else
          dot,
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? palette.warning : palette.muted,
              ),
        ),
      ],
    );
  }
}
