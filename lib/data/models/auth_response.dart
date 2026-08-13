import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/data/models/user_model.dart';

/// Local session wrapper used across the app UI.
class AuthResponse {
  final String token;
  final String refreshToken;
  final UserModel user;
  final bool isVerified;
  final UserAccountStatus status;

  const AuthResponse({
    required this.token,
    required this.refreshToken,
    required this.user,
    this.isVerified = true,
    this.status = UserAccountStatus.active,
  });
}
