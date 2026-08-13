import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/widgets/social_sign_in_button.dart';

/// Whether Sign in with Apple should be offered (App Store / Apple platforms).
bool get supportsAppleSignIn =>
    !kIsWeb && (Platform.isIOS || Platform.isMacOS);

/// Sign in with Apple — icon-only, Apple platforms only.
class AppleSignInButton extends StatelessWidget {
  const AppleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  static const blackLogo = 'assets/images/apple_logo_black.png';
  static const whiteLogo = 'assets/images/apple_logo_white.png';

  @override
  Widget build(BuildContext context) {
    if (!supportsAppleSignIn) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // HIG: black button on light UI, white button on dark UI.
    final background = isDark ? Colors.white : Colors.black;
    final foreground = isDark ? Colors.black : Colors.white;
    final logo = isDark ? blackLogo : whiteLogo;

    return SocialSignInIconButton(
      semanticLabel: 'login_with_apple'.tr,
      background: background,
      foreground: foreground,
      isLoading: isLoading,
      onPressed: onPressed,
      border: isDark
          ? Border.all(color: const Color(0xFF747775), width: 1)
          : null,
      icon: Image.asset(
        logo,
        width: 24,
        height: 24,
        filterQuality: FilterQuality.high,
        fit: BoxFit.contain,
      ),
    );
  }
}
