import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

class OnboardingOptionTile extends StatelessWidget {
  const OnboardingOptionTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.accent = AppColors.primary,
    this.trailing,
    this.enabled = true,
    this.disabledBadge,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool enabled;
  final String? disabledBadge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveAccent = enabled ? accent : AppColors.textSecondary(isDark);
    final borderColor = !enabled
        ? AppColors.border(isDark).withValues(alpha: 0.7)
        : selected
            ? accent
            : AppColors.border(isDark).withValues(alpha: isDark ? 0.9 : 1);
    final fill = !enabled
        ? (isDark ? AppColors.darkSurface : AppColors.lightSurface)
            .withValues(alpha: isDark ? 0.55 : 0.7)
        : selected
            ? AppColors.accentFill(accent, isDark)
            : (isDark ? AppColors.darkSurface : AppColors.lightSurface);

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: borderColor,
          width: selected && enabled ? 1.6 : 1,
        ),
        boxShadow: isDark || !selected || !enabled
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: effectiveAccent.withValues(
                    alpha: selected && enabled ? 0.22 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: effectiveAccent, size: 22),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary(isDark),
                            height: 1.35,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            if (!enabled && disabledBadge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      AppColors.textSecondary(isDark).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  disabledBadge!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary(isDark),
                      ),
                ),
              )
            else
              trailing ??
                  Icon(
                    selected ? AppIcons.check : AppIcons.forward,
                    size: selected ? 22 : 18,
                    color: selected
                        ? accent
                        : AppColors.textSecondary(isDark)
                            .withValues(alpha: 0.5),
                  ),
          ],
        ),
      ),
    );

    if (!enabled) {
      return GestureDetector(onTap: onTap, child: content);
    }

    return ScalePress(onTap: onTap, child: content);
  }
}

class OnboardingChipOption extends StatelessWidget {
  const OnboardingChipOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.accent,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScalePress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accentFill(accent, isDark)
              : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(
            color: selected ? accent : AppColors.border(isDark),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Icon(AppIcons.check, size: 18, color: accent),
            ],
          ],
        ),
      ),
    );
  }
}

class OnboardingStepHeader extends StatelessWidget {
  const OnboardingStepHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.titleWidget,
    this.highlight,
  });

  final String title;
  final String subtitle;
  final Widget? titleWidget;

  /// Intro-style second line: large type on a tilted accent chip.
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final introTitle = textTheme.headlineMedium?.copyWith(
      color: titleColor,
      fontWeight: FontWeight.w700,
      fontSize: 34,
      height: 1.05,
      letterSpacing: -0.6,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (highlight != null) ...[
          Text(title, style: introTitle),
          const SizedBox(height: 8),
          Transform.rotate(
            angle: -0.04,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                child: Text(
                  highlight!,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w700,
                    fontSize: 34,
                    height: 1.15,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ] else ...[
          titleWidget ??
              Text(
                title,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          subtitle,
          style: (highlight != null ? textTheme.bodyMedium : textTheme.bodyLarge)
              ?.copyWith(
            color: AppColors.textSecondary(isDark),
            height: highlight != null ? 1.35 : 1.45,
          ),
        ),
      ],
    );
  }
}

class OnboardingSummaryRow extends StatelessWidget {
  const OnboardingSummaryRow({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
          Icon(icon, size: 18, color: AppColors.primary),
        ],
      ),
    );
  }
}
