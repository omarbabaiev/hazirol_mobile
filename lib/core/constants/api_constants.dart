abstract class ApiConstants {
  static const baseUrl = 'https://api.hazirol.az';
  static const connectTimeout = Duration(seconds: 20);
  static const receiveTimeout = Duration(seconds: 20);

  // User (public)
  static const register = '/api/v1/public/users/register';
  static const verifyOtp = '/api/v1/public/users/verify-otp';
  static const checkOtp = '/api/v1/public/users/check-otp';
  static const resendOtp = '/api/v1/public/users/resend-otp';

  // Auth
  static const login = '/api/v1/auth/login';
  static const refresh = '/api/v1/auth/refresh';
  static const logout = '/api/v1/auth/logout';
  static const forgotPassword = '/api/v1/auth/forgot-password';
  static const setPassword = '/api/v1/auth/set-password';
  static const changePassword = '/api/v1/auth/change-password';
  static const callback = '/api/v1/auth/callback';
}
