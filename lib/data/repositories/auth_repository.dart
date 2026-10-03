import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/auth_models.dart';

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<AuthenticationResponse> login(LoginRequest request) async {
    final json = await _client.post(ApiConstants.login, body: request.toJson());
    return _auth(json);
  }

  Future<AuthenticationResponse> loginWithGoogleIdToken(String idToken) async {
    final json = await _client.post(
      ApiConstants.googleMobile,
      body: {'idToken': idToken},
    );
    return _auth(json);
  }

  Future<RegisteredUser> register(RegisterRequest request) async {
    final json =
        await _client.post(ApiConstants.register, body: request.toJson());
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return RegisteredUser.fromJson(json);
  }

  Future<OtpStatus> verifyOtp(OtpRequest request) async {
    final raw = await _client.postRawString(
      ApiConstants.verifyOtp,
      body: request.toJson(),
    );
    return OtpStatus.fromApi(raw);
  }

  Future<OtpStatus> checkOtp(OtpRequest request) async {
    final raw = await _client.postRawString(
      ApiConstants.checkOtp,
      body: request.toJson(),
    );
    return OtpStatus.fromApi(raw);
  }

  Future<void> resendOtp({required String email}) async {
    await _client.post(ApiConstants.resendOtp, body: {'email': email});
  }

  Future<AuthenticationResponse> refreshToken(String refreshToken) async {
    final json = await _client.post(
      ApiConstants.refresh,
      body: {'refreshToken': refreshToken},
    );
    return _auth(json);
  }

  Future<void> logout({required String refreshToken}) async {
    await _client.post(
      ApiConstants.logout,
      auth: true,
      headers: {'Refresh-Token': refreshToken},
    );
  }

  Future<void> forgotPassword({required String email}) async {
    await _client.post(
      ApiConstants.forgotPassword,
      body: {'email': email},
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.post(
      ApiConstants.changePassword,
      auth: true,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
  }

  Future<void> setPassword({
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.post(
      ApiConstants.setPassword,
      auth: true,
      body: {
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
  }

  Future<void> updateUser(UpdateUserRequest request) async {
    await _client.put(
      ApiConstants.updateUser,
      auth: true,
      body: request.toJson(),
    );
  }

  AuthenticationResponse _auth(Map<String, dynamic>? json) {
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return AuthenticationResponse.fromJson(json);
  }
}
