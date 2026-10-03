import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shared state for 6-digit OTP boxes (SMS autofill / paste friendly).
class OtpDigitsController {
  static const length = 6;

  OtpDigitsController({this.onCompleted});

  final void Function()? onCompleted;

  final digitControllers = List.generate(
    length,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> digitFocusNodes = List.generate(length, (index) {
    final node = FocusNode();
    node.addListener(() {
      if (!node.hasFocus) return;
      final field = digitControllers[index];
      if (field.text.isEmpty) return;
      field.selection = TextSelection(
        baseOffset: 0,
        extentOffset: field.text.length,
      );
    });
    return node;
  });

  final code = ''.obs;
  final hasError = false.obs;

  var _syncing = false;
  var _enabled = true;
  var _disposed = false;

  bool get isComplete => code.value.length == length;

  void setEnabled(bool value) => _enabled = value;

  void requestInitialFocus() {
    if (_disposed) return;
    digitFocusNodes.first.requestFocus();
  }

  void onDigitChanged(int index, String raw) {
    if (_disposed || _syncing || !_enabled) return;

    hasError.value = false;
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length > 1) {
      _fillFrom(index, digitsOnly);
      return;
    }

    if (digitsOnly.isEmpty) {
      _publishCode();
      if (index > 0) {
        digitFocusNodes[index - 1].requestFocus();
      }
      return;
    }

    if (index < length - 1) {
      digitFocusNodes[index + 1].requestFocus();
    }
    _publishCode(notifyIfComplete: true);
  }

  void _fillFrom(int start, String digitsOnly) {
    _syncing = true;
    var cursor = start;
    for (final char in digitsOnly.split('')) {
      if (cursor >= length) break;
      digitControllers[cursor].text = char;
      cursor++;
    }
    _syncing = false;

    final complete = _joined.length == length;
    if (complete) {
      digitFocusNodes.last.unfocus();
    } else {
      digitFocusNodes[cursor.clamp(0, length - 1)].requestFocus();
    }
    _publishCode(notifyIfComplete: complete);
  }

  String get _joined => digitControllers.map((field) => field.text).join();

  void _publishCode({bool notifyIfComplete = false}) {
    code.value = _joined;
    if (!notifyIfComplete || code.value.length != length) return;
    for (final node in digitFocusNodes) {
      node.unfocus();
    }
    onCompleted?.call();
  }

  void clear({bool keepError = false}) {
    if (_disposed) return;
    _syncing = true;
    for (final field in digitControllers) {
      field.clear();
    }
    _syncing = false;
    code.value = '';
    if (!keepError) hasError.value = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      digitFocusNodes.first.requestFocus();
    });
  }

  void markError() {
    if (_disposed) return;
    hasError.value = true;
  }

  void dispose() {
    _disposed = true;
    for (final field in digitControllers) {
      field.dispose();
    }
    for (final node in digitFocusNodes) {
      node.dispose();
    }
  }
}
