import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/social_sign_in_button.dart';

/// Google Sign-In — icon-only button with official G mark.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  static const assetPath = 'assets/images/google_g.png';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = isDark ? const Color(0xFF1F1F1F) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF8E918F) : const Color(0xFF747775);
    final foreground =
        isDark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);

    return SocialSignInIconButton(
      semanticLabel: 'login_with_google'.tr,
      background: background,
      foreground: foreground,
      isLoading: isLoading,
      onPressed: onPressed,
      border: Border.all(color: borderColor, width: 1),
      icon: Image.asset(
        assetPath,
        width: 24,
        height: 24,
        filterQuality: FilterQuality.high,
        fit: BoxFit.contain,
      ),
    );
  }
}
