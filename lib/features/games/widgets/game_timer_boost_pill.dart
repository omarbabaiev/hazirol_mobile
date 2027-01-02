import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Compact `+30 san · 10 almaz` pill shown in timed modes when remaining `<= 15s`.
class GameTimerBoostPill extends StatelessWidget {
  const GameTimerBoostPill({
    super.key,
    required this.addSec,
    required this.priceDiamonds,
    required this.busy,
    required this.onPressed,
  });

  final int addSec;
  final int priceDiamonds;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '+$addSec saniyə əlavə et, $priceDiamonds almaz',
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        elevation: 0,
        child: InkWell(
          onTap: busy ? null : onPressed,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: AppColors.primaryShadow, offset: Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.darkBackground,
                    ),
                  )
                else
                  const Icon(
                    Icons.more_time_rounded,
                    size: 18,
                    color: AppColors.darkBackground,
                  ),
                const SizedBox(width: 6),
                Text(
                  '+$addSec san',
                  style: const TextStyle(
                    color: AppColors.darkBackground,
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                const AppSvgIcon(AppIconAssets.diamond, size: 16),
                const SizedBox(width: 3),
                Text(
                  '$priceDiamonds',
                  style: const TextStyle(
                    color: AppColors.darkBackground,
                    fontSize: AppFontSize.sm,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
