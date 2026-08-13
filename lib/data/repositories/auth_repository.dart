import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<AuthenticationResponse> login(LoginRequest request) async {
    final json = await _client.postJson(
      ApiConstants.login,
      body: request.toJson(),
    );
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return AuthenticationResponse.fromJson(json);
  }

  Future<UserCreateResponse> register(UserCreateRequest request) async {
    final json = await _client.postJson(
      ApiConstants.register,
      body: request.toJson(),
    );
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return UserCreateResponse.fromJson(json);
  }

  Future<OtpStatus> verifyOtp(CheckOtpRequest request) async {
    final raw = await _client.postRaw(
      ApiConstants.verifyOtp,
      body: request.toJson(),
    );
    return OtpStatus.fromApi(raw);
  }

  Future<OtpStatus> checkOtp(CheckOtpRequest request) async {
    final raw = await _client.postRaw(
      ApiConstants.checkOtp,
      body: request.toJson(),
    );
    return OtpStatus.fromApi(raw);
  }

  Future<void> resendOtp(ResendOtpRequest request) async {
    await _client.postEmpty(
      ApiConstants.resendOtp,
      body: request.toJson(),
    );
  }

  Future<TokenResponse> refreshToken(RefreshTokenRequest request) async {
    final json = await _client.postJson(
      ApiConstants.refresh,
      body: request.toJson(),
    );
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return TokenResponse.fromJson(json);
  }

  Future<void> logout({required String refreshToken}) async {
    await _client.postEmpty(
      ApiConstants.logout,
      headers: {'Refresh-Token': refreshToken},
      auth: true,
    );
  }

  Future<void> forgotPassword(ForgotPasswordRequest request) async {
    await _client.postEmpty(
      ApiConstants.forgotPassword,
      body: request.toJson(),
    );
  }

  Future<void> setPassword(SetPasswordRequest request) async {
    await _client.postEmpty(
      ApiConstants.setPassword,
      body: request.toJson(),
      auth: true,
    );
  }

  Future<void> changePassword(ChangePasswordRequest request) async {
    await _client.postEmpty(
      ApiConstants.changePassword,
      body: request.toJson(),
      auth: true,
    );
  }

  Future<AuthenticationResponse> callback({required String code}) async {
    final json = await _client.getJson(
      ApiConstants.callback,
      query: {'code': code},
    );
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return AuthenticationResponse.fromJson(json);
  }
}
