import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final Duration debounceDuration;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.debounceDuration = const Duration(milliseconds: 500),
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  DateTime _lastTapTime = DateTime.fromMillisecondsSinceEpoch(0);

  void _handlePress() {
    if (widget.isLoading || widget.onPressed == null) return;
    final now = DateTime.now();
    if (now.difference(_lastTapTime) < widget.debounceDuration) {
      return;
    }
    _lastTapTime = now;
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final callback =
        (widget.isLoading || widget.onPressed == null) ? null : _handlePress;

    if (widget.isOutlined) {
      return OutlinedButton(
        onPressed: callback,
        child: _buildChild(context),
      );
    }

    return ElevatedButton(
      onPressed: callback,
      child: _buildChild(context),
    );
  }

  Widget _buildChild(BuildContext context) {
    if (widget.isLoading) {
      final onPrimary = widget.isOutlined
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onPrimary;
      return AppLoadingIndicator(size: 20, color: onPrimary);
    }
    return Text(widget.label);
  }
}
