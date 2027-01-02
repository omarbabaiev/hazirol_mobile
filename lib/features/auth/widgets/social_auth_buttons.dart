import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Tactile Apple & Google sign-in buttons reusing bundled brand assets with
/// safe fallback icons.
class SocialAuthButtons extends StatelessWidget {
  const SocialAuthButtons({
    super.key,
    required this.onAppleTap,
    required this.onGoogleTap,
    this.isBusy = false,
    this.showApple = true,
    this.outlinedStyle = false,
    this.googleFirst = false,
    this.appleLabel = 'Apple ilə davam et',
    this.googleLabel = 'Google ilə davam et',
  });

  final VoidCallback onAppleTap;
  final VoidCallback onGoogleTap;
  final bool isBusy;
  final bool showApple;
  final bool outlinedStyle;
  final bool googleFirst;
  final String appleLabel;
  final String googleLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;

    final appleBg = outlinedStyle
        ? palette.canvas
        : (isDark ? Colors.white : const Color(0xFF0F172A));
    final appleFg = outlinedStyle
        ? palette.ink
        : (isDark ? const Color(0xFF0F172A) : Colors.white);
    final appleLip = outlinedStyle
        ? palette.borderStrong
        : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF020617));
    final appleBorder = outlinedStyle ? palette.borderStrong : null;
    final appleAsset = outlinedStyle
        ? (isDark
            ? 'assets/images/apple_logo_white.png'
            : 'assets/images/apple_logo_black.png')
        : (isDark
            ? 'assets/images/apple_logo_black.png'
            : 'assets/images/apple_logo_white.png');

    final googleBg = outlinedStyle ? palette.canvas : palette.surface;

    final appleButton = _SocialTactileButton(
      label: appleLabel,
      backgroundColor: appleBg,
      shadowColor: appleLip,
      foregroundColor: appleFg,
      borderColor: appleBorder,
      onPressed: isBusy ? null : onAppleTap,
      leading: Image.asset(
        appleAsset,
        width: 20,
        height: 20,
        errorBuilder: (_, __, ___) => PhosphorIcon(
          PhosphorIconsFill.appleLogo,
          size: 22,
          color: appleFg,
        ),
      ),
    );

    final googleButton = _SocialTactileButton(
      label: googleLabel,
      backgroundColor: googleBg,
      shadowColor: palette.borderStrong,
      foregroundColor: palette.ink,
      borderColor: palette.borderStrong,
      onPressed: isBusy ? null : onGoogleTap,
      leading: Image.asset(
        'assets/images/google_g.png',
        width: 20,
        height: 20,
        errorBuilder: (_, __, ___) => PhosphorIcon(
          PhosphorIconsBold.googleLogo,
          size: 22,
          color: palette.primary,
        ),
      ),
    );

    final buttons = <Widget>[
      if (googleFirst) ...[
        googleButton,
        if (showApple) ...[
          const SizedBox(height: AppSpacing.md),
          appleButton,
        ],
      ] else ...[
        if (showApple) ...[
          appleButton,
          const SizedBox(height: AppSpacing.md),
        ],
        googleButton,
      ],
    ];

    return Column(children: buttons);
  }
}

class _SocialTactileButton extends StatefulWidget {
  const _SocialTactileButton({
    required this.label,
    required this.backgroundColor,
    required this.shadowColor,
    required this.foregroundColor,
    required this.leading,
    this.borderColor,
    this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color shadowColor;
  final Color foregroundColor;
  final Color? borderColor;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  State<_SocialTactileButton> createState() => _SocialTactileButtonState();
}

class _SocialTactileButtonState extends State<_SocialTactileButton> {
  static const double _lip = 4;
  late final TactilePressController _press;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant _SocialTactileButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    if (mounted) {
      setState(() => _pressed = next);
    } else {
      _pressed = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final depressed = _pressed || !_enabled;
    final topOffset = depressed ? _lip : 0.0;
    final bottomLip = depressed ? 0.0 : _lip;
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: _enabled ? 1.0 : 0.65,
        child: TactilePressListener(
          controller: _press,
          enabled: _enabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: _enabled ? _press.cancel : null,
            onTap: _enabled
                ? () {
                    AppHaptics.light();
                    widget.onPressed?.call();
                  }
                : null,
            child: AnimatedContainer(
              duration: TactilePressController.animationDuration(
                pressed: _pressed,
                reduceMotion: reduce,
              ),
              constraints: const BoxConstraints(minHeight: 52),
              width: double.infinity,
              margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: widget.borderColor != null
                    ? Border.all(color: widget.borderColor!, width: 1.5)
                    : null,
                boxShadow: bottomLip > 0
                    ? [
                        BoxShadow(
                          color: widget.shadowColor,
                          offset: Offset(0, bottomLip),
                          blurRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  widget.leading,
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                      child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: widget.foregroundColor,
                          fontWeight: FontWeight.w700,
                        ),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
