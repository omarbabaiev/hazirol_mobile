class ApiError {
  final int status;
  final String message;
  final String? code;
  final Map<String, dynamic>? paywall;

  const ApiError({
    required this.status,
    required this.message,
    this.code,
    this.paywall,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    var msg = _nonEmptyString(json['message']) ??
        _nonEmptyString(json['detail']) ??
        _nonEmptyString(json['error_description']) ??
        _nonEmptyString(json['error']) ??
        '';

    if (msg.isEmpty) {
      msg = _extractFirstFieldError(json['fieldErrors']) ??
          _extractFirstFieldError(json['errors']) ??
          '';
    }

    final rawPaywall = json['paywall'];
    final paywall = rawPaywall is Map<String, dynamic>
        ? rawPaywall
        : rawPaywall is Map
            ? Map<String, dynamic>.from(rawPaywall)
            : null;

    return ApiError(
      status: (json['status'] as num?)?.toInt() ?? 0,
      message: msg,
      code: _nonEmptyString(json['code']),
      paywall: paywall,
    );
  }

  static String? _nonEmptyString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _extractFirstFieldError(Object? value) {
    if (value is Map) {
      for (final entry in value.entries) {
        final v = _nonEmptyString(entry.value);
        if (v != null) return v;
      }
    } else if (value is List) {
      for (final item in value) {
        final direct = _nonEmptyString(item);
        if (direct != null) return direct;
        if (item is Map) {
          final v = _nonEmptyString(item['message']) ??
              _nonEmptyString(item['defaultMessage']);
          if (v != null) return v;
        }
      }
    }
    return null;
  }
}

class ApiException implements Exception {
  final String message;
  final int? status;

  /// Backend security/business code, e.g. `SESSION_REPLACED`, `AD_NOT_VERIFIED`.
  final String? code;

  /// Optional paywall decision returned alongside 402/403 responses.
  final Map<String, dynamic>? paywall;

  const ApiException({
    required this.message,
    this.status,
    this.code,
    this.paywall,
  });

  const ApiException.connection({required this.message})
      : status = null,
        code = 'CLIENT_CONNECTION_ERROR',
        paywall = null;

  bool get isConnectionError => code == 'CLIENT_CONNECTION_ERROR';

  bool get isSessionReplaced => code == 'SESSION_REPLACED';
  bool get isAccountBlocked =>
      code == 'ACCOUNT_BLOCKED' || code == 'ACCOUNT_INACTIVE';
  bool get isSessionInvalidated => isSessionReplaced || isAccountBlocked;
  bool get isDeviceLimitReached =>
      status == 409 &&
      (code == 'DEVICE_LIMIT_REACHED' ||
          code == 'MAX_DEVICES_REACHED' ||
          code == 'DEVICE_LIMIT_EXCEEDED');
  bool get isUnauthorized => status == 401;
  bool get isForbiddenOrPaywall => status == 402 || status == 403;
  bool get isRateLimited => status == 429;
  bool get isServiceUnavailable => status == 503;

  @override
  String toString() => message;
}

class UnverifiedAccountException extends ApiException {
  const UnverifiedAccountException({
    required this.email,
    super.message =
        'Hesabınız hələ təsdiqlənməyib. E-poçtunuza göndərilən kodu daxil edin.',
  }) : super(status: 403, code: 'ACCOUNT_NOT_VERIFIED');

  final String email;
}

class OtpVerifiedLoginRequiredException extends ApiException {
  const OtpVerifiedLoginRequiredException({
    required this.email,
    super.message = 'Hesab təsdiqləndi. İndi giriş edə bilərsiniz.',
  }) : super(status: 200, code: 'OTP_VERIFIED_LOGIN_REQUIRED');

  final String email;
}
