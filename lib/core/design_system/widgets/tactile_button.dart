import 'package:hazirol_mobile/core/sounds.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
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
    this.backgroundColor,
    this.shadowColor,
    this.foregroundColor,
    this.isExpanded = true,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final TactileButtonVariant variant;
  final IconData? icon;
  final String? svgAsset;
  final Color? backgroundColor;
  final Color? shadowColor;
  final Color? foregroundColor;
  final bool isExpanded;
  final double height;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  static const double _lipHeight = 4;
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  void _setPressed(bool next) {
    if (_isPressed == next) return;
    setState(() => _isPressed = next);
  }

  void _handleTap() {
    if (!_isEnabled) return;
    AppHaptics.tap();
    Sfx.tap();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colors = _resolveColors(palette);
    final isGhost = widget.variant == TactileButtonVariant.ghost;
    final depressed = _isPressed || !_isEnabled || isGhost;
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;

    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      curve: Curves.easeOut,
      constraints: BoxConstraints(minHeight: widget.height),
      margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: colors.border != null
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
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
        onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
        onTapCancel: _isEnabled ? () => _setPressed(false) : null,
        onTap: _isEnabled ? _handleTap : null,
        child: widget.isExpanded
            ? SizedBox(width: double.infinity, child: child)
            : child,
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
      final autoFg =
          ThemeData.estimateBrightnessForColor(bg) == Brightness.light
              ? AppColors.lightText
              : Colors.white;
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
          foreground: widget.foregroundColor ??
              (ThemeData.estimateBrightnessForColor(palette.primary) ==
                      Brightness.light
                  ? AppColors.lightText
                  : Colors.white),
        ),
      TactileButtonVariant.success => _ButtonColors(
          background: palette.success,
          shadow: palette.successShadow,
          foreground: Colors.white,
        ),
      TactileButtonVariant.error => _ButtonColors(
          background: palette.error,
          shadow: palette.errorShadow,
          foreground: Colors.white,
        ),
      TactileButtonVariant.warning => _ButtonColors(
          background: palette.warning,
          shadow: palette.warningShadow,
          foreground: Colors.white,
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
