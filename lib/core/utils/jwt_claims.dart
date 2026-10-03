import 'dart:convert';

/// Reads the payload of a Keycloak access token (no signature check).
class JwtClaims {
  const JwtClaims(this.raw);

  final Map<String, dynamic> raw;

  static JwtClaims? tryParse(String? token) {
    if (token == null || token.isEmpty) return null;
    final parts = token.split('.');
    if (parts.length < 2) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) return JwtClaims(decoded);
    } catch (_) {}
    return null;
  }

  String? _string(String key) {
    final value = raw[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  String? get subject => _string('sub');
  String? get email => _string('email');
  String? get username => _string('preferred_username');
  String? get givenName => _string('given_name');
  String? get familyName => _string('family_name');

  String? get fullName {
    final name = _string('name');
    if (name != null) return name;
    final parts = [givenName, familyName].whereType<String>().toList();
    return parts.isEmpty ? null : parts.join(' ');
  }

  bool? get emailVerified => raw['email_verified'] as bool?;

  DateTime? get expiresAt {
    final exp = raw['exp'];
    if (exp is num) {
      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
    }
    return null;
  }
}
