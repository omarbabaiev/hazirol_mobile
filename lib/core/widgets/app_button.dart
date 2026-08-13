import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/widgets/app_loading_indicator.dart';

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isOutlined) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        child: _buildChild(context),
      );
    }

    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      child: _buildChild(context),
    );
  }

  Widget _buildChild(BuildContext context) {
    if (isLoading) {
      final onPrimary = isOutlined
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onPrimary;
      return AppLoadingIndicator(size: 20, color: onPrimary);
    }
    return Text(label);
  }
}
