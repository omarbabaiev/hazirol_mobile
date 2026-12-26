import 'package:flutter/material.dart';

/// Uses the same themed arrow as automatically generated AppBar back buttons.
class IziBackButton extends StatelessWidget {
  const IziBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.enabled = true,
  });

  final VoidCallback? onPressed;
  final Color? color;
  final bool enabled;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Geri',
        icon: const BackButtonIcon(),
        color: color,
        enableFeedback: false,
        onPressed:
            enabled ? onPressed ?? () => Navigator.maybePop(context) : null,
      );
}
