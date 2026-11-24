import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';

enum SnackbarType { success, error, info }

/// App-wide toast messages (Fluttertoast). Keeps the SnackbarHelper API.
abstract class SnackbarHelper {
  static void showError(String message, {String? title}) {
    _show(message: message, type: SnackbarType.error);
  }

  static void showSuccess(String message, {String? title}) {
    _show(message: message, type: SnackbarType.success);
  }

  static void showInfo(String title, [String message = '']) {
    final text = message.trim().isNotEmpty ? message : title;
    _show(message: text, type: SnackbarType.info);
  }

  static void _show({
    required String message,
    required SnackbarType type,
  }) {
    final text = message.trim();
    if (text.isEmpty) return;

    Fluttertoast.cancel();

    final colors = _colorsFor(type);

    Fluttertoast.showToast(
      msg: text,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 3,
      backgroundColor: colors.background,
      textColor: colors.foreground,
      fontSize: 14,
    );
  }
}

class _ToastColors {
  final Color background;
  final Color foreground;

  const _ToastColors({
    required this.background,
    required this.foreground,
  });
}

_ToastColors _colorsFor(SnackbarType type) {
  switch (type) {
    case SnackbarType.success:
      return const _ToastColors(
        background: Color(0xFF1FAE45),
        foreground: Colors.white,
      );
    case SnackbarType.error:
      return const _ToastColors(
        background: AppColors.error,
        foreground: Colors.white,
      );
    case SnackbarType.info:
      return const _ToastColors(
        background: Color(0xFF2C3E50),
        foreground: Colors.white,
      );
  }
}
