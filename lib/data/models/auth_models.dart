enum OtpStatus {
  verified,
  invalid,
  rejected,
  unknown;

  static OtpStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'VERIFIED':
        return OtpStatus.verified;
      case 'INVALID':
        return OtpStatus.invalid;
      case 'REJECTED':
        return OtpStatus.rejected;
      default:
        return OtpStatus.unknown;
    }
  }
}

enum UserAccountStatus {
  active,
  deletedBySystem,
  deletedByUser,
  unknown;

  static UserAccountStatus fromApi(String? value) {
    switch (value?.toUpperCase()) {
      case 'ACTIVE':
        return UserAccountStatus.active;
      case 'DELETED_BY_SYSTEM':
        return UserAccountStatus.deletedBySystem;
      case 'DELETED_BY_USER':
        return UserAccountStatus.deletedByUser;
      default:
        return UserAccountStatus.unknown;
    }
  }
}

class LoginRequest {
  final String login;
  final String password;

  const LoginRequest({
    required this.login,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'login': login,
        'password': password,
      };
}

class UserCreateRequest {
  final String name;
  final String surname;
  final String username;
  final String email;
  final String password;
  final String rePassword;

  const UserCreateRequest({
    required this.name,
    required this.surname,
    required this.username,
    required this.email,
    required this.password,
    required this.rePassword,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'surname': surname,
        'username': username,
        'email': email,
        'password': password,
        'rePassword': rePassword,
      };
}

class UserCreateResponse {
  final String id;
  final String email;
  final String name;
  final bool verified;

  const UserCreateResponse({
    required this.id,
    required this.email,
    required this.name,
    required this.verified,
  });

  factory UserCreateResponse.fromJson(Map<String, dynamic> json) {
    return UserCreateResponse(
      id: json['id']?.toString() ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? '',
      verified: json['verified'] as bool? ?? false,
    );
  }
}

class CheckOtpRequest {
  final String email;
  final String otp;

  const CheckOtpRequest({
    required this.email,
    required this.otp,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'otp': otp,
      };
}

class ResendOtpRequest {
  final String email;

  const ResendOtpRequest({required this.email});

  Map<String, dynamic> toJson() => {'email': email};
}

class ForgotPasswordRequest {
  final String email;

  const ForgotPasswordRequest({required this.email});

  Map<String, dynamic> toJson() => {'email': email};
}

class RefreshTokenRequest {
  final String refreshToken;

  const RefreshTokenRequest({required this.refreshToken});

  Map<String, dynamic> toJson() => {'refreshToken': refreshToken};
}

class SetPasswordRequest {
  final String newPassword;
  final String confirmPassword;

  const SetPasswordRequest({
    required this.newPassword,
    required this.confirmPassword,
  });

  Map<String, dynamic> toJson() => {
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      };
}

class ChangePasswordRequest {
  final String currentPassword;
  final String newPassword;
  final String confirmPassword;

  const ChangePasswordRequest({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmPassword,
  });

  Map<String, dynamic> toJson() => {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      };
}

class TokenResponse {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final String tokenType;

  const TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.tokenType,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 0,
      tokenType: json['tokenType'] as String? ?? 'Bearer',
    );
  }
}

class AuthenticationResponse {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final String tokenType;
  final UserAccountStatus status;
  final bool isVerified;

  const AuthenticationResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.tokenType,
    required this.status,
    required this.isVerified,
  });

  factory AuthenticationResponse.fromJson(Map<String, dynamic> json) {
    return AuthenticationResponse(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      expiresIn: (json['expiresIn'] as num?)?.toInt() ?? 0,
      tokenType: json['tokenType'] as String? ?? 'Bearer',
      status: UserAccountStatus.fromApi(json['status'] as String?),
      isVerified: json['isVerified'] as bool? ?? false,
    );
  }
}
