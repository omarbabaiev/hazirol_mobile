import 'package:flutter/material.dart';

/// Shared dismiss control for screens, sheets and dialogs.
class IziCloseButton extends StatelessWidget {
  const IziCloseButton({
    super.key,
    this.tooltip = 'Bağla',
    this.onPressed,
    this.enabled = true,
    this.color,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final bool enabled;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Semantics(
          label: tooltip,
          child: IconButton(
            icon: const CloseButtonIcon(),
            color: color,
            enableFeedback: false,
            onPressed:
                enabled ? onPressed ?? () => Navigator.maybePop(context) : null,
          ),
        ),
      );
}

/// Keeps panel artwork or a title centered with room for the top-left X.
class IziCloseHeader extends StatelessWidget {
  const IziCloseHeader({
    super.key,
    required this.child,
    this.closeButton = const IziCloseButton(),
  });

  final Widget child;
  final IziCloseButton closeButton;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          closeButton,
          Expanded(
            child: Container(
              alignment: Alignment.center,
              constraints:
                  const BoxConstraints(minHeight: kMinInteractiveDimension),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: child,
            ),
          ),
          const SizedBox(width: kMinInteractiveDimension),
        ],
      );
}
