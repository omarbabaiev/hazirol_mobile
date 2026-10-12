import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/widgets/remote_image.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class QuestionOptionTile extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final String optionId;
  final bool isSelected;
  final VoidCallback? onTap;

  static const _animDuration = Duration(milliseconds: 280);
  static const _animCurve = Curves.easeOutCubic;

  const QuestionOptionTile({
    super.key,
    required this.label,
    this.imageUrl,
    required this.optionId,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    final textTheme = Theme.of(context).textTheme;

    final cardBg = isSelected
        ? AppColors.accentFill(AppColors.primary, isDark)
        : AppColors.surface(isDark);
    final chipBg = isDark ? AppColors.darkInput : AppColors.lightInput;
    final titleColor = isSelected
        ? (isDark ? AppColors.darkText : AppColors.lightText)
        : (isDark ? AppColors.darkText : AppColors.lightText);
    final mutedColor = AppColors.textSecondary(isDark);

    final card = AnimatedContainer(
      duration: _animDuration,
      curve: _animCurve,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? AppColors.primary.withValues(alpha: isDark ? 0.45 : 0.35)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.9)),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: _animDuration,
            curve: _animCurve,
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : chipBg,
              shape: BoxShape.circle,
            ),
            child: AnimatedDefaultTextStyle(
              duration: _animDuration,
              curve: _animCurve,
              style: textTheme.titleSmall!.copyWith(
                fontWeight: FontWeight.w900,
                color: isSelected ? Colors.white : mutedColor,
                height: 1,
                letterSpacing: -0.3,
              ),
              child: Text(optionId.toUpperCase()),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedDefaultTextStyle(
                  duration: _animDuration,
                  curve: _animCurve,
                  style: textTheme.titleSmall!.copyWith(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: titleColor,
                    height: 1.25,
                    letterSpacing: -0.15,
                  ),
                  child: Text(label),
                ),
                RemoteImage(url: imageUrl, maxHeight: 140),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: isSelected
                ? const Icon(
                    AppIcons.check,
                    key: ValueKey('selected'),
                    color: AppColors.primary,
                    size: 22,
                  )
                : const SizedBox(
                    key: ValueKey('unselected'),
                    width: 22,
                    height: 22,
                  ),
          ),
        ],
      ),
    );

    final content = AnimatedOpacity(
      duration: _animDuration,
      opacity: enabled ? 1 : 0.5,
      child: card,
    );

    if (onTap == null) return content;
    return ScalePress(onTap: onTap!, child: content);
  }
}
