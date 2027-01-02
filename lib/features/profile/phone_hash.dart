import 'dart:convert';

import 'package:crypto/crypto.dart';

final _e164Pattern = RegExp(r'^\+[1-9][0-9]{7,14}$');
final _nonDigits = RegExp(r'[^0-9]');

/// Telefon nömrəsini kanonik E.164 formatına çevirir.
/// Backend-dəki `PhoneHasher.normalizeE164` ilə tam eyni qaydanı izləyir.
String? normalizePhoneE164(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final hasPlus = trimmed.startsWith('+');
  final digits = trimmed.replaceAll(_nonDigits, '');
  if (digits.isEmpty) return null;

  final String candidate;
  if (hasPlus) {
    candidate = '+$digits';
  } else if (digits.startsWith('00') && digits.length > 9) {
    candidate = '+${digits.substring(2)}';
  } else if (digits.startsWith('994') && digits.length == 12) {
    candidate = '+$digits';
  } else if (digits.startsWith('0') && digits.length == 10) {
    candidate = '+994${digits.substring(1)}';
  } else if (digits.length == 9) {
    candidate = '+994$digits';
  } else if (digits.length >= 10 && digits.length <= 15) {
    candidate = '+$digits';
  } else {
    return null;
  }

  return _e164Pattern.hasMatch(candidate) ? candidate : null;
}

/// Normallaşdırılmış E.164 nömrəsinin SHA-256 hex (kiçik hərf) dəyəri.
/// Server bu dəyəri öz gizli pepper-i ilə yenidən HMAC-SHA256 edir.
String phoneClientSha256(String e164Phone) =>
    sha256.convert(utf8.encode(e164Phone)).toString();
