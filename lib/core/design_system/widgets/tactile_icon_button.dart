import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_press.dart';
import 'package:hazirol_mobile/core/sounds.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Duolingo/İzi-inspired 3D pressable icon button with crisp bottom lip shadow.
class TactileIconButton extends StatefulWidget {
  const TactileIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.size = 40,
    this.iconSize = 20,
    this.borderRadius = 12,
    this.backgroundColor,
    this.borderColor,
    this.shadowColor,
    this.foregroundColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? shadowColor;
  final Color? foregroundColor;

  @override
  State<TactileIconButton> createState() => _TactileIconButtonState();
}

class _TactileIconButtonState extends State<TactileIconButton> {
  static const double _lipHeight = 3;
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
  void didUpdateWidget(covariant TactileIconButton oldWidget) {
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
    final depressed = _isPressed || !_isEnabled;
    final topOffset = depressed ? _lipHeight : 0.0;
    final bottomLip = depressed ? 0.0 : _lipHeight;

    final bg = _isEnabled
        ? (widget.backgroundColor ?? palette.surface)
        : palette.border;
    final border = _isEnabled
        ? (widget.borderColor ?? palette.borderStrong)
        : palette.borderStrong;
    final shadow = _isEnabled
        ? (widget.shadowColor ?? palette.borderStrong)
        : palette.borderStrong;
    final fg = _isEnabled
        ? (widget.foregroundColor ?? palette.ink)
        : palette.muted;

    final hitWidth = math.max(48.0, widget.size);
    final hitHeight = math.max(48.0, widget.size + _lipHeight);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Tooltip(
      message: widget.tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: _isEnabled,
        label: widget.tooltip,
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
              child: SizedBox(
                width: hitWidth,
                height: hitHeight,
                child: Center(
                  child: AnimatedContainer(
                    duration: TactilePressController.animationDuration(
                      pressed: _isPressed,
                      reduceMotion: reduce,
                    ),
                    curve: Curves.easeOut,
                  width: widget.size,
                  height: widget.size,
                  margin: EdgeInsets.only(top: topOffset, bottom: bottomLip),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    border: Border.all(
                      color: _isFocused ? palette.ink : border,
                      width: _isFocused ? 2.5 : 1.8,
                    ),
                    boxShadow: bottomLip > 0
                        ? [
                            BoxShadow(
                              color: shadow,
                              offset: Offset(0, bottomLip),
                              blurRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: PhosphorIcon(
                    widget.icon,
                    size: widget.iconSize,
                    color: fg,
                  ),
                ),
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}
