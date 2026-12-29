import 'package:flutter/foundation.dart';

/// Records errors from best-effort background operations without failing the UI flow.
void logIgnoredError(String context, Object error) {
  if (kDebugMode) {
    debugPrint('[IgnoredError] $context: $error');
  }
}
