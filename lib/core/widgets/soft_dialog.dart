import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/widgets/soft_card.dart';

class PastelButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onPressed;

  const PastelButton({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Ink(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SoftDialog extends StatelessWidget {
  final String title;
  final String message;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final String cancelLabel;
  final String confirmLabel;
  final Color confirmBackground;
  final Color confirmForeground;
  final VoidCallback? onCancel;
  final VoidCallback onConfirm;

  const SoftDialog({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.iconColor,
    this.iconBackground,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.confirmBackground,
    required this.confirmForeground,
    this.onCancel,
    required this.onConfirm,
  });

  static Future<T?> show<T>({
    required String title,
    required String message,
    IconData? icon,
    Color? iconColor,
    Color? iconBackground,
    required String cancelLabel,
    required String confirmLabel,
    required Color confirmBackground,
    required Color confirmForeground,
    VoidCallback? onCancel,
    required VoidCallback onConfirm,
  }) {
    return Get.dialog<T>(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SoftDialog(
          title: title,
          message: message,
          icon: icon,
          iconColor: iconColor,
          iconBackground: iconBackground,
          cancelLabel: cancelLabel,
          confirmLabel: confirmLabel,
          confirmBackground: confirmBackground,
          confirmForeground: confirmForeground,
          onCancel: onCancel,
          onConfirm: onConfirm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconBackground ??
                    AppColors.sky.withValues(alpha: isDark ? 0.25 : 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 28,
                color: iconColor ?? AppColors.skyDark,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              PastelButton(
                label: cancelLabel,
                backgroundColor: AppColors.sky.withValues(
                  alpha: isDark ? 0.45 : 0.88,
                ),
                foregroundColor: isDark ? Colors.white : AppColors.skyDark,
                onPressed: onCancel ?? Get.back,
              ),
              const SizedBox(width: AppSpacing.sm),
              PastelButton(
                label: confirmLabel,
                backgroundColor: confirmBackground.withValues(
                  alpha: isDark ? 0.72 : 0.88,
                ),
                foregroundColor: isDark ? Colors.white : confirmForeground,
                onPressed: onConfirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
