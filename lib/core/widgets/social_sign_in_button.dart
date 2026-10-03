import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';
import 'package:hazirol_mobile/core/utils/haptic_helper.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';
import 'package:hazirol_mobile/modules/home/widgets/premium_home_effects.dart';

/// Compact circular social auth icon button.
class SocialSignInIconButton extends StatelessWidget {
  const SocialSignInIconButton({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.semanticLabel,
    this.isLoading = false,
    this.border,
    this.size = 56,
    this.iconSize = 24,
  });

  final Widget icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool isLoading;
  final Border? border;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final button = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: enabled ? 1 : 0.55,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: border,
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? AppLoadingIndicator(size: 22, color: foreground)
              : SizedBox(
                  width: iconSize,
                  height: iconSize,
                  child: icon,
                ),
        ),
      ),
    );

    if (!enabled) return button;

    return ScalePress(
      onTap: () {
        HapticHelper.light();
        onPressed!();
      },
      child: button,
    );
  }
}
