import 'dart:async';

import 'package:flutter/widgets.dart';

/// Shared timing and state controller for 3D tactile buttons.
///
/// Flutter's [GestureDetector.onTapDown] waits for the gesture arena /
/// `kPressTimeout` (100 ms) inside scrollables and sheets, so quick taps often
/// dispatch `onTapDown` and `onTapUp` in the same frame with zero visible press
/// feedback. This controller reacts immediately to pointer down, cancels
/// immediately on scroll/drag movement, and keeps the visual press state for at
/// least [minHold] on fast taps while never delaying `onTap`.
class TactilePressController {
  TactilePressController({
    required this.onChanged,
    this.minHold = defaultMinHold,
    this.dragCancelDistance = defaultDragCancelDistance,
  });

  static const Duration defaultMinHold = Duration(milliseconds: 95);
  static const Duration downDuration = Duration(milliseconds: 35);
  static const Duration upDuration = Duration(milliseconds: 85);
  static const double defaultDragCancelDistance = 12;

  /// Responsive press duration: snaps down briskly and springs back smoothly.
  static Duration animationDuration({
    required bool pressed,
    required bool reduceMotion,
    Duration down = downDuration,
    Duration up = upDuration,
  }) {
    if (reduceMotion) return Duration.zero;
    return pressed ? down : up;
  }

  final ValueChanged<bool> onChanged;
  final Duration minHold;
  final double dragCancelDistance;

  bool _pressed = false;
  bool _pointerActive = false;
  bool _minHoldElapsed = false;
  int? _pointerId;
  Offset? _downPosition;
  Timer? _holdTimer;

  bool get isPressed => _pressed;

  void _emit(bool next) {
    if (_pressed == next) return;
    _pressed = next;
    onChanged(next);
  }

  void handlePointerDown(PointerDownEvent event, {required bool enabled}) {
    if (!enabled || _pointerId != null) return;
    _pointerId = event.pointer;
    _downPosition = event.position;
    _pointerActive = true;
    _minHoldElapsed = false;
    _holdTimer?.cancel();
    _emit(true);
    _holdTimer = Timer(minHold, () {
      _holdTimer = null;
      _minHoldElapsed = true;
      if (!_pointerActive) {
        _emit(false);
      }
    });
  }

  void handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointerId || _downPosition == null) return;
    if ((event.position - _downPosition!).distance > dragCancelDistance) {
      cancel();
    }
  }

  void handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _pointerId) return;
    _pointerId = null;
    _downPosition = null;
    _pointerActive = false;
    if (_minHoldElapsed) {
      _emit(false);
    }
  }

  void handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointerId) return;
    cancel();
  }

  /// Immediately clears the pressed state (e.g. scroll drag or tap cancel).
  void cancel() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _pointerId = null;
    _downPosition = null;
    _pointerActive = false;
    _minHoldElapsed = false;
    _emit(false);
  }

  /// Briefly triggers the pressed state for non-pointer activation.
  void pulse() {
    _holdTimer?.cancel();
    _pointerId = null;
    _downPosition = null;
    _pointerActive = false;
    _minHoldElapsed = false;
    _emit(true);
    _holdTimer = Timer(minHold, () {
      _holdTimer = null;
      _minHoldElapsed = true;
      if (!_pointerActive) {
        _emit(false);
      }
    });
  }

  void dispose() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }
}

/// Non-competing pointer listener that forwards events to a
/// [TactilePressController] without participating in the gesture arena.
class TactilePressListener extends StatelessWidget {
  const TactilePressListener({
    super.key,
    required this.controller,
    required this.enabled,
    required this.child,
  });

  final TactilePressController controller;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) =>
          controller.handlePointerDown(event, enabled: enabled),
      onPointerMove: controller.handlePointerMove,
      onPointerUp: controller.handlePointerUp,
      onPointerCancel: controller.handlePointerCancel,
      child: child,
    );
  }
}
