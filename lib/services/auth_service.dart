import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/utils/jwt_claims.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';
import 'package:hazirol_mobile/data/models/auth_response.dart';
import 'package:hazirol_mobile/data/models/user_model.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/services/push_notification_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

class AuthService {
  AuthService(this._storage, this._repository);

  final StorageService _storage;
  final AuthRepository _repository;

  bool get isGuest => _storage.read<bool>(StorageKeys.guestMode) ?? false;

  /// Set synchronously when the session is dropped, before storage writes finish.
  var _signedOut = false;

  bool get isLoggedIn =>
      !_signedOut && (_storage.hasData(StorageKeys.authToken) || isGuest);

  /// Signed in with a real account (catalog / exam / progress are available).
  bool get hasAccount => !isGuest && (token?.isNotEmpty ?? false);

  String? get token => _storage.read<String>(StorageKeys.authToken);

  String? get refreshToken => _storage.read<String>(StorageKeys.refreshToken);

  JwtClaims? get claims => JwtClaims.tryParse(token);

  UserModel? get currentUser {
    final claims = this.claims;
    final id =
        claims?.subject ?? _storage.read<String>(StorageKeys.userId) ?? 'local';
    final email = claims?.email ?? _storage.read<String>(StorageKeys.userEmail);
    var name = claims?.fullName ?? _storage.read<String>(StorageKeys.userName);
    if (email == null && name == null) return null;
    if (name == null || name.trim().isEmpty) {
      name = claims?.username ?? email!.split('@').first;
    }
    return UserModel(id: id, name: name, email: email ?? '');
  }

  String? get username => claims?.username;

  /// No backend endpoint returns the signed-in user's photo id, so the last
  /// known value is kept locally per user.
  String? get profilePhotoFileId {
    final id = _accountId;
    if (id == null) return null;
    return _storage.read<String>(StorageKeys.profilePhotoFileId(id));
  }

  Future<void> saveProfilePhotoFileId(String fileId) async {
    final id = _accountId;
    if (id == null || fileId.isEmpty) return;
    await _storage.write(StorageKeys.profilePhotoFileId(id), fileId);
  }

  Future<void> clearProfilePhotoFileId() async {
    final id = _accountId;
    if (id == null) return;
    await _storage.remove(StorageKeys.profilePhotoFileId(id));
  }

  String? get _accountId {
    if (!hasAccount) return null;
    final id = claims?.subject ?? _storage.read<String>(StorageKeys.userId);
    return id == null || id.isEmpty ? null : id;
  }

  Future<AuthResponse> login({
    required String login,
    required String password,
  }) async {
    final normalized = _normalizeLogin(login);
    final api = await _repository.login(
      LoginRequest(login: normalized, password: password),
    );
    return _completeLogin(api, fallbackLogin: normalized);
  }

  Future<AuthResponse> loginWithGoogleIdToken(String idToken) async {
    final api = await _repository.loginWithGoogleIdToken(idToken);
    return _completeLogin(api, fallbackLogin: '');
  }

  Future<RegisteredUser> register({
    required String name,
    required String surname,
    required String username,
    required String email,
    required String password,
    required String rePassword,
  }) async {
    final created = await _repository.register(
      RegisterRequest(
        name: name,
        surname: surname,
        username: username.trim().toLowerCase(),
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
    return _repository.verifyOtp(OtpRequest(email: email, otp: otp));
  }

  Future<OtpStatus> checkOtp({
    required String email,
    required String otp,
  }) {
    return _repository.checkOtp(OtpRequest(email: email, otp: otp));
  }

  Future<void> resendOtp({required String email}) {
    return _repository.resendOtp(email: email);
  }

  /// Backend emails a password reset link.
  Future<void> forgotPassword({required String email}) {
    return _repository.forgotPassword(email: email);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) {
    if (confirmPassword != newPassword) {
      throw const ApiException(message: 'Şifrələr uyğun gəlmir');
    }
    return _repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
  }

  Future<void> setPassword({
    required String newPassword,
    required String confirmPassword,
  }) {
    return _repository.setPassword(
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
  }

  Future<void> updateProfile({
    String? name,
    String? surname,
    String? username,
    String? profilePhotoFileId,
  }) async {
    await _repository.updateUser(
      UpdateUserRequest(
        name: name,
        surname: surname,
        username: username?.trim().toLowerCase(),
        profilePhotoFileId: profilePhotoFileId,
      ),
    );
    if (profilePhotoFileId != null) {
      await saveProfilePhotoFileId(profilePhotoFileId);
    }
    final full = [name, surname]
        .whereType<String>()
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    if (full.isNotEmpty) {
      await _storage.write(StorageKeys.userName, full);
    }
    try {
      await refreshAccessToken();
    } catch (_) {
      // Claims refresh on next token rotation.
    }
  }

  Future<AuthenticationResponse> refreshAccessToken() async {
    final currentRefresh = refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      throw const ApiException(message: 'Refresh token tapılmadı', status: 401);
    }

    final tokens = await _repository.refreshToken(currentRefresh);
    if (tokens.accessToken.isEmpty) {
      throw const ApiException(message: 'Token yenilənmədi', status: 401);
    }
    _signedOut = false;
    await _storage.write(StorageKeys.authToken, tokens.accessToken);
    if (tokens.refreshToken.isNotEmpty) {
      await _storage.write(StorageKeys.refreshToken, tokens.refreshToken);
    }
    await _persistClaims();
    return tokens;
  }

  /// Clears local auth without calling the logout API (used after refresh fail).
  Future<void> clearLocalSession() async {
    _signedOut = true;
    await _storage.remove(StorageKeys.authToken);
    await _storage.remove(StorageKeys.refreshToken);
    await _storage.remove(StorageKeys.guestMode);
    await _storage.remove(StorageKeys.userId);
    await _storage.remove(StorageKeys.userName);
    await _storage.remove(StorageKeys.userEmail);
  }

  Future<AuthResponse?> loginWithGoogle() async {
    final iosClientId = ApiConstants.googleIosClientId;
    final google = GoogleSignIn(
      scopes: const ['email', 'profile', 'openid'],
      serverClientId: ApiConstants.googleServerClientId,
      clientId: !kIsWeb && Platform.isIOS && iosClientId.isNotEmpty
          ? iosClientId
          : null,
    );

    try {
      await google.signOut();
    } catch (_) {}

    final account = await google.signIn();
    if (account == null) return null;

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        message: 'Google ID token alınmadı. Yenidən cəhd edin.',
      );
    }

    return loginWithGoogleIdToken(idToken);
  }

  Future<void> logout() async {
    final refresh = refreshToken;
    try {
      if (Get.isRegistered<PushNotificationService>()) {
        await Get.find<PushNotificationService>().unregister();
      }
    } catch (_) {}
    try {
      if (!isGuest && token != null && refresh != null && refresh.isNotEmpty) {
        await _repository.logout(refreshToken: refresh);
      }
    } catch (_) {
      // Local session still cleared.
    }

    await clearLocalSession();
  }

  Future<AuthResponse> _completeLogin(
    AuthenticationResponse api, {
    required String fallbackLogin,
  }) async {
    if (api.status != UserAccountStatus.active) {
      throw const ApiException(message: 'Hesab aktiv deyil');
    }
    if (api.accessToken.isEmpty) {
      throw const ApiException(message: 'Token alınmadı');
    }

    await _storage.remove(StorageKeys.guestMode);
    await _storage.write(StorageKeys.authToken, api.accessToken);
    await _storage.write(StorageKeys.refreshToken, api.refreshToken);
    _signedOut = false;
    await _persistClaims(fallbackLogin: fallbackLogin);

    return AuthResponse(
      token: api.accessToken,
      refreshToken: api.refreshToken,
      expiresIn: api.expiresIn,
      isVerified: api.isVerified,
      status: api.status,
      user: currentUser ??
          UserModel(id: 'user', name: fallbackLogin, email: fallbackLogin),
    );
  }

  /// Usernames are case-insensitive. Emails keep their typed case.
  String _normalizeLogin(String login) {
    final trimmed = login.trim();
    if (trimmed.contains('@')) return trimmed;
    return trimmed.toLowerCase();
  }

  Future<void> _persistClaims({String fallbackLogin = ''}) async {
    final claims = this.claims;
    final isEmail = fallbackLogin.contains('@');
    final id = claims?.subject;
    final email = claims?.email ?? (isEmail ? fallbackLogin : null);
    final name = claims?.fullName ??
        claims?.username ??
        (fallbackLogin.isEmpty
            ? null
            : (isEmail ? fallbackLogin.split('@').first : fallbackLogin));
    if (id != null) await _storage.write(StorageKeys.userId, id);
    if (email != null) await _storage.write(StorageKeys.userEmail, email);
    if (name != null) await _storage.write(StorageKeys.userName, name);
  }
}
