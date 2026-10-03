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

  const LoginRequest({required this.login, required this.password});

  Map<String, dynamic> toJson() => {
        'login': login,
        'password': password,
      };
}

class RegisterRequest {
  final String name;
  final String surname;
  final String username;
  final String email;
  final String password;
  final String rePassword;

  const RegisterRequest({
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

class RegisteredUser {
  final String id;
  final String email;
  final String name;
  final bool verified;
  final String? profilePhotoFileId;

  const RegisteredUser({
    required this.id,
    required this.email,
    required this.name,
    required this.verified,
    this.profilePhotoFileId,
  });

  factory RegisteredUser.fromJson(Map<String, dynamic> json) {
    return RegisteredUser(
      id: json['id']?.toString() ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? '',
      verified: json['verified'] as bool? ?? false,
      profilePhotoFileId: json['profilePhotoFileId'] as String?,
    );
  }
}

class UpdateUserRequest {
  final String? name;
  final String? surname;
  final String? username;
  final String? profilePhotoFileId;

  const UpdateUserRequest({
    this.name,
    this.surname,
    this.username,
    this.profilePhotoFileId,
  });

  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name,
        if (surname != null) 'surname': surname,
        if (username != null) 'username': username,
        if (profilePhotoFileId != null)
          'profilePhotoFileId': profilePhotoFileId,
      };
}

class OtpRequest {
  final String email;
  final String otp;

  const OtpRequest({required this.email, required this.otp});

  Map<String, dynamic> toJson() => {'email': email, 'otp': otp};
}

/// `AuthenticationResponse` (login / google) and `TokenResponse` (refresh).
class AuthenticationResponse {
  final String accessToken;
  final String refreshToken;

  /// Seconds until the access token expires.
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
      status: json['status'] == null
          ? UserAccountStatus.active
          : UserAccountStatus.fromApi(json['status'] as String?),
      isVerified: json['isVerified'] as bool? ?? true,
    );
  }
}
