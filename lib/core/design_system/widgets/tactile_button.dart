import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

enum TactileButtonVariant { primary, success, error, warning, neutral, ghost }

/// Duolingo/Brilliant-inspired 3D pressable CTA button with bottom lip shadow.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = TactileButtonVariant.primary,
    this.icon,
    this.svgAsset,
    this.trailing,
    this.backgroundColor,
    this.pressedBackgroundColor,
    this.shadowColor,
    this.foregroundColor,
    this.onPressChanged,
    this.onPressDown,
    this.playDefaultTapSound = true,
    this.isExpanded = true,
    this.height = 52,
    this.padding,
    this.fontSize,
    this.fontWeight,
    this.letterSpacing,
  });

  static const double defaultFontSize = AppFontSize.md;
  static const FontWeight defaultFontWeight = FontWeight.w700;
  static const double defaultLetterSpacing = 0.6;

  final String label;
  final VoidCallback? onPressed;
  final TactileButtonVariant variant;
  final IconData? icon;
  final String? svgAsset;
  final Widget? trailing;
  final Color? backgroundColor;
  final Color? pressedBackgroundColor;
  final Color? shadowColor;
  final Color? foregroundColor;
  final ValueChanged<bool>? onPressChanged;
  final VoidCallback? onPressDown;
  final bool playDefaultTapSound;
  final bool isExpanded;
  final double height;
  final EdgeInsetsGeometry? padding;
  final double? fontSize;
  final FontWeight? fontWeight;
  final double? letterSpacing;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  static const double _lipHeight = 4;
  late final TactilePressController _press;
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _isEnabled => widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _press = TactilePressController(onChanged: _setPressed);
  }

  @override
  void didUpdateWidget(covariant TactileButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEnabled && _isPressed) {
      _press.cancel();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_isPressed == next) return;
    if (mounted) {
      setState(() => _isPressed = next);
    } else {
      _isPressed = next;
    }
    widget.onPressChanged?.call(next);
    if (next) widget.onPressDown?.call();
  }

  void _handleTap() {
    if (!_isEnabled) return;
    AppHaptics.tap();
    if (widget.playDefaultTapSound) Sfx.tap();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colors = _resolveColors(palette);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final isGhost = widget.variant == TactileButtonVariant.ghost;
    final depressed = _isPressed || !_isEnabled || isGhost;
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;

    final child = AnimatedContainer(
      duration: TactilePressController.animationDuration(
        pressed: _isPressed,
        reduceMotion: reduce,
      ),
      curve: Curves.easeOut,
      constraints: BoxConstraints(minHeight: widget.height),
      margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
      padding: widget.padding ??
          const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: _isPressed && _isEnabled && widget.pressedBackgroundColor != null
            ? widget.pressedBackgroundColor
            : colors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: _isFocused
            ? Border.all(color: palette.ink, width: 2.5)
            : colors.border != null
                ? Border.all(color: colors.border!, width: 1.5)
                : null,
        boxShadow: bottomLip > 0
            ? [
                BoxShadow(
                  color: colors.shadow,
                  offset: Offset(0, bottomLip),
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.svgAsset != null) ...[
            AppSvgIcon(widget.svgAsset!, size: 20),
            const SizedBox(width: AppSpacing.sm),
          ] else if (widget.icon != null) ...[
            PhosphorIcon(widget.icon!, size: 20, color: colors.foreground),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.foreground,
                    fontWeight:
                        widget.fontWeight ?? TactileButton.defaultFontWeight,
                    fontSize: widget.fontSize ?? TactileButton.defaultFontSize,
                    letterSpacing: widget.letterSpacing ??
                        TactileButton.defaultLetterSpacing,
                  ),
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            widget.trailing!,
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: _isEnabled,
      child: FocusableActionDetector(
        enabled: _isEnabled,
        onShowFocusHighlight: (value) {
          if (_isFocused != value) setState(() => _isFocused = value);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleTap();
              return null;
            },
          ),
        },
        child: TactilePressListener(
          controller: _press,
          enabled: _isEnabled,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: _isEnabled ? _press.cancel : null,
            onTap: _isEnabled ? _handleTap : null,
            child: AnimatedScale(
                scale: _isPressed && !reduce ? .975 : 1,
                duration: TactilePressController.animationDuration(
                  pressed: _isPressed,
                  reduceMotion: reduce,
                  up: const Duration(milliseconds: 95),
                ),
                child: widget.isExpanded
                    ? SizedBox(width: double.infinity, child: child)
                    : child),
          ),
        ),
      ),
    );
  }

  _ButtonColors _resolveColors(AppPalette palette) {
    if (!_isEnabled) {
      return _ButtonColors(
        background: palette.border,
        shadow: palette.borderStrong,
        foreground: palette.muted,
      );
    }

    if (widget.backgroundColor != null) {
      final bg = widget.backgroundColor!;
      final autoFg = AppColors.onAccent(bg);
      return _ButtonColors(
        background: bg,
        shadow: widget.shadowColor ?? palette.primaryShadow,
        foreground: widget.foregroundColor ?? autoFg,
      );
    }

    return switch (widget.variant) {
      TactileButtonVariant.primary => _ButtonColors(
          background: palette.primary,
          shadow: palette.primaryShadow,
          foreground:
              widget.foregroundColor ?? AppColors.onAccent(palette.primary),
        ),
      TactileButtonVariant.success => _ButtonColors(
          background: palette.success,
          shadow: palette.successShadow,
          foreground: const Color(0xff123400),
        ),
      TactileButtonVariant.error => _ButtonColors(
          background: palette.error,
          shadow: palette.errorShadow,
          foreground: const Color(0xFF210F15),
        ),
      TactileButtonVariant.warning => _ButtonColors(
          background: palette.warning,
          shadow: palette.warningShadow,
          foreground: const Color(0xFF210F15),
        ),
      TactileButtonVariant.neutral => _ButtonColors(
          background: palette.surface,
          shadow: palette.borderStrong,
          foreground: widget.foregroundColor ?? palette.ink,
          border: palette.borderStrong,
        ),
      TactileButtonVariant.ghost => _ButtonColors(
          background: Colors.transparent,
          shadow: Colors.transparent,
          foreground: widget.foregroundColor ?? palette.muted,
        ),
    };
  }
}

class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.shadow,
    required this.foreground,
    this.border,
  });

  final Color background;
  final Color shadow;
  final Color foreground;
  final Color? border;
}
