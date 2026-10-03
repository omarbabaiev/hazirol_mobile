import 'package:get/get.dart';

abstract class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'field_required'.tr;
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'invalid_email'.tr;
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'field_required'.tr;
    }
    if (value.length < 8) {
      return 'password_min_length'.tr;
    }
    return null;
  }

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'field_required'.tr;
    }
    return null;
  }

  static String? login(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'field_required'.tr;
    }
    if (value.trim().length < 3) {
      return 'login_min_length'.tr;
    }
    return null;
  }

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'field_required'.tr;
    }
    if (value.trim().length < 3) {
      return 'username_min_length'.tr;
    }
    return null;
  }

  static String? otp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'field_required'.tr;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
      return 'otp_min_length'.tr;
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'field_required'.tr;
    }
    if (value != password) {
      return 'passwords_not_match'.tr;
    }
    return null;
  }
}
