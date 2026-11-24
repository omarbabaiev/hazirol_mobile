import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// iOS-style sheet motion: soft ease-out slide in, quick ease-in slide out.
final appSheetAnimation = AnimationStyle(
  duration: Duration(milliseconds: 520),
  reverseDuration: Duration(milliseconds: 340),
  curve: Cubic(0.32, 0.72, 0, 1),
  reverseCurve: Cubic(0.4, 0, 0.68, 0.06),
);

/// Single entry point for every modal bottom sheet so motion and barrier
/// stay consistent. The sheet widget paints its own background.
Future<T?> showAppSheet<T>({
  required WidgetBuilder builder,
  BuildContext? context,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context ?? Get.context!,
    builder: builder,
    isScrollControlled: isScrollControlled,
    useRootNavigator: true,
    useSafeArea: false,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    elevation: 0,
    sheetAnimationStyle: appSheetAnimation,
  );
}
