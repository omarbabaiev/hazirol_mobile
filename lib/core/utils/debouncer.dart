import 'dart:async';
import 'package:flutter/foundation.dart';

/// Lightweight multi-tap and double-click protection.
/// Ensures that rapid, frantic user taps only trigger one execution.
class MultiTapGuard {
  final Duration window;
  DateTime _lastActionTime = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isProcessing = false;

  MultiTapGuard({this.window = const Duration(milliseconds: 500)});

  /// Runs [action] only if enough time has passed since the last tap
  /// and no asynchronous action is currently in-flight.
  Future<void> run(FutureOr<void> Function() action) async {
    final now = DateTime.now();
    if (_isProcessing || now.difference(_lastActionTime) < window) {
      return;
    }
    _lastActionTime = now;
    _isProcessing = true;
    try {
      await action();
    } finally {
      _isProcessing = false;
    }
  }

  /// Synchronous variant that returns true if the tap is allowed, false if dropped.
  bool allow() {
    final now = DateTime.now();
    if (_isProcessing || now.difference(_lastActionTime) < window) {
      return false;
    }
    _lastActionTime = now;
    return true;
  }

  /// Reset internal state.
  void reset() {
    _lastActionTime = DateTime.fromMillisecondsSinceEpoch(0);
    _isProcessing = false;
  }
}

/// Leading-edge throttle: fires immediately on first trigger,
/// then suppresses all subsequent triggers within [duration].
class Throttler {
  final Duration duration;
  DateTime _lastRun = DateTime.fromMillisecondsSinceEpoch(0);

  Throttler({this.duration = const Duration(milliseconds: 500)});

  void run(VoidCallback action) {
    final now = DateTime.now();
    if (now.difference(_lastRun) >= duration) {
      _lastRun = now;
      action();
    }
  }

  void reset() {
    _lastRun = DateTime.fromMillisecondsSinceEpoch(0);
  }
}

/// Trailing-edge debounce: delays invocation until [delay] has passed
/// without any new trigger (standard for search inputs and auto-save).
class Debouncer {
  final Duration delay;
  Timer? _timer;

  Debouncer({this.delay = const Duration(milliseconds: 300)});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() => _timer?.cancel();
  void dispose() => _timer?.cancel();
}

/// Extension on [VoidCallback] to easily throttle any callback.
extension ThrottledVoidCallback on VoidCallback {
  VoidCallback throttled([Duration duration = const Duration(milliseconds: 500)]) {
    DateTime lastTap = DateTime.fromMillisecondsSinceEpoch(0);
    return () {
      final now = DateTime.now();
      if (now.difference(lastTap) < duration) return;
      lastTap = now;
      this();
    };
  }
}
