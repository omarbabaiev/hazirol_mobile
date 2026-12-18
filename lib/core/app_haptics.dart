import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_storage/get_storage.dart';

/// The newest interaction owns the pulse sequence. Never buzz on a stale tap.
abstract final class AppHaptics {
  static final enabled = ValueNotifier(false);
  static Timer? _pending;
  static int _generation = 0;
  static const _key = 'hapticsEnabled';
  static void init() {
    enabled.value = GetStorage().read<bool>(_key) ?? true;
    AppLifecycleListener(onInactive: cancel, onPause: cancel);
  }

  static void toggle(bool value) {
    cancel();
    enabled.value = value;
    unawaited(GetStorage().write(_key, value));
    if (value) select();
  }

  static void cancel() {
    _generation++;
    _pending?.cancel();
    _pending = null;
  }

  static bool get _active =>
      enabled.value &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  static void tap() {
    if (!_active) return;
    final before = _generation;
    scheduleMicrotask(() {
      if (before == _generation) light();
    });
  }

  static void select() => _play([HapticFeedback.selectionClick]);
  static void light() => _play([HapticFeedback.lightImpact]);
  static void refresh() =>
      _play([HapticFeedback.selectionClick, HapticFeedback.mediumImpact],
          gap: 55);
  static void success() =>
      _play([HapticFeedback.lightImpact, HapticFeedback.mediumImpact]);
  static void error() =>
      _play([HapticFeedback.mediumImpact, HapticFeedback.selectionClick],
          gap: 115);
  static void reward() => _play([
        HapticFeedback.selectionClick,
        HapticFeedback.lightImpact,
        HapticFeedback.heavyImpact
      ], gap: 85);

  static void answer(bool correct, int run) {
    if (!correct) {
      error();
    } else if (run > 0 && (run % 5 == 0 || run == 3)) {
      reward();
    } else {
      success();
    }
  }

  static void _play(List<Future<void> Function()> pulses, {int gap = 72}) {
    cancel();
    if (!_active) return;
    final count = WidgetsBinding
            .instance.platformDispatcher.accessibilityFeatures.disableAnimations
        ? 1
        : pulses.length;
    void fire(int i) {
      if (!_active) return;
      unawaited(pulses[i]());
      if (i + 1 < count) {
        _pending = Timer(Duration(milliseconds: gap), () => fire(i + 1));
      }
    }

    fire(0);
  }
}
