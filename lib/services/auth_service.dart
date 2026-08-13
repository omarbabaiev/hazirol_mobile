import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/data/models/auth_response.dart';
import 'package:hazirol_mobile/data/models/user_model.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class AuthService {
  AuthService(this._storage, this._repository);

  final StorageService _storage;
  final AuthRepository _repository;

  bool get isGuest => _storage.read<bool>(StorageKeys.guestMode) ?? false;

  bool get isLoggedIn =>
      _storage.hasData(StorageKeys.authToken) || isGuest;

  String? get token => _storage.read<String>(StorageKeys.authToken);

  String? get refreshToken => _storage.read<String>(StorageKeys.refreshToken);

  UserModel? get currentUser {
    final id = _storage.read<String>(StorageKeys.userId) ?? 'local';
    var name = _storage.read<String>(StorageKeys.userName);
    final email = _storage.read<String>(StorageKeys.userEmail);
    if (name == null || email == null) return null;

    if (_isPlaceholderName(name)) {
      name = email.split('@').first;
      _storage.write(StorageKeys.userName, name);
    }

    return UserModel(id: id, name: name, email: email);
  }

  static bool _isPlaceholderName(String name) {
    final trimmed = name.trim();
    if (trimmed == 'Google İstifadəçi') return true;
    final n = trimmed.toLowerCase();
    return n == 'google' ||
        n.startsWith('google ') ||
        n == 'user';
  }

  Future<AuthResponse> login({
    required String login,
    required String password,
  }) async {
    final identifier = login.trim();
    final api = await _repository.login(
      LoginRequest(login: identifier, password: password),
    );

    if (api.status != UserAccountStatus.active) {
      throw const ApiException(message: 'Hesab aktiv deyil');
    }

    final isEmail = identifier.contains('@');
    final displayName = _storage.read<String>(StorageKeys.userName) ??
        (isEmail ? identifier.split('@').first : identifier);

    final response = AuthResponse(
      token: api.accessToken,
      refreshToken: api.refreshToken,
      isVerified: api.isVerified,
      status: api.status,
      user: UserModel(
        id: _storage.read<String>(StorageKeys.userId) ?? 'user',
        name: displayName,
        email: isEmail
            ? identifier
            : (_storage.read<String>(StorageKeys.userEmail) ?? identifier),
      ),
    );

    await _saveSession(response);
    return response;
  }

  /// Kept for callers that still use the old name.
  Future<AuthResponse> loginWithEmail({
    required String email,
    required String password,
  }) {
    return login(login: email, password: password);
  }

  Future<UserCreateResponse> register({
    required String name,
    required String surname,
    required String username,
    required String email,
    required String password,
    required String rePassword,
  }) async {
    final created = await _repository.register(
      UserCreateRequest(
        name: name,
        surname: surname,
        username: username,
        email: email,
        password: password,
        rePassword: rePassword,
      ),
    );

    await _storage.write(StorageKeys.userId, created.id);
    await _storage.write(
      StorageKeys.userName,
      created.name.isNotEmpty ? created.name : '$name $surname'.trim(),
    );
    await _storage.write(StorageKeys.userEmail, created.email);

    return created;
  }

  Future<OtpStatus> verifyOtp({
    required String email,
    required String otp,
  }) {
    return _repository.verifyOtp(
      CheckOtpRequest(email: email, otp: otp),
    );
  }

  Future<OtpStatus> checkOtp({
    required String email,
    required String otp,
  }) {
    return _repository.checkOtp(
      CheckOtpRequest(email: email, otp: otp),
    );
  }

  Future<void> resendOtp({required String email}) {
    return _repository.resendOtp(ResendOtpRequest(email: email));
  }

  Future<void> forgotPassword({required String email}) {
    return _repository.forgotPassword(ForgotPasswordRequest(email: email));
  }

  Future<void> setPassword({
    required String newPassword,
    required String confirmPassword,
  }) {
    return _repository.setPassword(
      SetPasswordRequest(
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      ),
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) {
    return _repository.changePassword(
      ChangePasswordRequest(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      ),
    );
  }

  Future<TokenResponse> refreshAccessToken() async {
    final currentRefresh = refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      throw const ApiException(message: 'Refresh token tapılmadı');
    }

    final tokens = await _repository.refreshToken(
      RefreshTokenRequest(refreshToken: currentRefresh),
    );

    await _storage.write(StorageKeys.authToken, tokens.accessToken);
    await _storage.write(StorageKeys.refreshToken, tokens.refreshToken);
    return tokens;
  }

  Future<AuthenticationResponse> authCallback({required String code}) {
    return _repository.callback(code: code);
  }

  /// Local guest session — no API calls.
  Future<void> continueAsGuest() async {
    await _storage.remove(StorageKeys.authToken);
    await _storage.remove(StorageKeys.refreshToken);
    await _storage.write(StorageKeys.guestMode, true);
    await _storage.write(StorageKeys.userId, 'guest');
    await _storage.write(StorageKeys.userName, 'Qonaq');
    await _storage.write(StorageKeys.userEmail, 'guest@local');
  }

  /// Social providers are not exposed by the current backend swagger.
  Future<AuthResponse> loginWithGoogle() async {
    throw const ApiException(
      message: 'Google ilə giriş hələ aktiv deyil',
    );
  }

  Future<AuthResponse> loginWithApple() async {
    throw const ApiException(
      message: 'Apple ilə giriş hələ aktiv deyil',
    );
  }

  Future<void> logout() async {
    final refresh = refreshToken;
    final wasGuest = isGuest;
    try {
      if (!wasGuest && refresh != null && refresh.isNotEmpty) {
        await _repository.logout(refreshToken: refresh);
      }
    } catch (_) {
      // Local session still cleared even if remote logout fails.
    }

    await _storage.remove(StorageKeys.authToken);
    await _storage.remove(StorageKeys.refreshToken);
    await _storage.remove(StorageKeys.guestMode);
    await _storage.remove(StorageKeys.userId);
    await _storage.remove(StorageKeys.userName);
    await _storage.remove(StorageKeys.userEmail);
  }

  Future<void> _saveSession(AuthResponse response) async {
    await _storage.remove(StorageKeys.guestMode);
    await _storage.write(StorageKeys.authToken, response.token);
    await _storage.write(StorageKeys.refreshToken, response.refreshToken);
    await _storage.write(StorageKeys.userId, response.user.id);
    await _storage.write(StorageKeys.userName, response.user.name);
    await _storage.write(StorageKeys.userEmail, response.user.email);
  }
}
