import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

/// AppBar leading back control — Material chevron (no shaft).
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.tooltip,
    this.iconSize = 28,
  });

  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(AppIcons.back, color: color, size: iconSize),
      iconSize: iconSize,
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.maybePop(context),
    );
  }
}
