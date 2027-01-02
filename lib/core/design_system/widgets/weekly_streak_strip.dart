import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// 7-day weekly streak strip highlighting active days in warm amber.
class WeeklyStreakStrip extends StatelessWidget {
  const WeeklyStreakStrip({
    super.key,
    this.activeDays = 1,
    this.reveal,
    this.dates,
    this.repairs = const {},
  });

  final double? reveal;
  final int activeDays;
  final Set<int>? dates;
  final Set<int> repairs;

  static const _dayLabels = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final now = BakuClock.now();
    final today = now.weekday - 1;
    final monday =
        DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
                Duration.millisecondsPerDay -
            today;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < _dayLabels.length; i++)
          _DayDot(
            reveal: reveal == null
                ? null
                : ((reveal! * 10 - i) / 4).clamp(0.0, 1.0),
            label: _dayLabels[i],
            active: dates?.contains(monday + i) ??
                (i <= today && i > today - activeDays),
            repaired: repairs.contains(monday + i),
            palette: palette,
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.reveal,
    required this.label,
    required this.active,
    required this.repaired,
    required this.palette,
  });

  final double? reveal;
  final String label;
  final bool active, repaired;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final dot = repaired
        ? const Icon(Icons.shield_rounded,
            size: 34, color: AppColors.info, semanticLabel: 'Bərpa olundu')
        : active
            ? const AppSvgIcon(AppIconAssets.streakFlame, size: 34)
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

    final reduce = MediaQuery.disableAnimationsOf(context);
    final status = repaired
        ? 'bərpa olundu'
        : active
            ? 'tamamlandı'
            : 'boş';
    return Semantics(
      label: '$label, $status',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reveal != null && !reduce)
            Transform.scale(
                scale: (repaired || active)
                    ? Curves.easeOutBack.transform(reveal!)
                    : 1,
                child: dot)
          else if (active && !reduce)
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
                  fontSize: AppFontSize.xs,
                  fontWeight: FontWeight.w500,
                  color: active
                      ? (palette.brightness == Brightness.dark
                          ? palette.warning
                          : const Color(0xFF9C4900))
                      : palette.muted,
                ),
          ),
        ],
      ),
    );
  }
}
