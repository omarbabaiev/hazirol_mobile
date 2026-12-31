abstract final class ApiConstants {
  /// Production API. Override with `--dart-define=API_BASE_URL=...`
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.hazirol.az',
  );

  static const connectTimeout = Duration(seconds: 20);
  static const receiveTimeout = Duration(seconds: 20);
  static const uploadTimeout = Duration(seconds: 60);

  static const _v1 = '/api/v1';

  // Public users
  static const register = '$_v1/public/users/register';
  static const verifyOtp = '$_v1/public/users/verify-otp';
  static const checkOtp = '$_v1/public/users/check-otp';
  static const resendOtp = '$_v1/public/users/resend-otp';

  // Auth
  static const login = '$_v1/auth/login';
  static const refresh = '$_v1/auth/refresh';
  static const logout = '$_v1/auth/logout';
  static const forgotPassword = '$_v1/auth/forgot-password';
  static const changePassword = '$_v1/auth/change-password';
  static const setPassword = '$_v1/auth/set-password';
  static const googleMobile = '$_v1/auth/google/mobile';

  /// Web OAuth client ID (hazirol-510816) — must match Keycloak audience.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '928093175391-i6tej1nmp7u3p3qk6mvkngj7dfvgeb2g.apps.googleusercontent.com',
  );

  /// iOS OAuth client ID (hazirol-510816).
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '928093175391-b3j7ikip3gshv00vcka1p6und438kvqi.apps.googleusercontent.com',
  );

  // Users
  static const updateUser = '$_v1/users/update';
  static const myTracks = '$_v1/users/me/tracks';
  static String myTrack(String trackId) =>
      '$_v1/users/me/tracks/${Uri.encodeComponent(trackId)}';
  static String myTrackActive(String trackId) =>
      '$_v1/users/me/tracks/${Uri.encodeComponent(trackId)}/active';
  static const devices = '$_v1/users/devices';

  // Catalog
  static const catalogTracks = '$_v1/catalog/tracks';
  static const subjects = '$_v1/catalog/subjects';
  static String subjectTopics(String subjectId) =>
      '$_v1/catalog/subjects/${Uri.encodeComponent(subjectId)}/topics';
  static String subjectMocks(String subjectId) =>
      '$_v1/catalog/subjects/${Uri.encodeComponent(subjectId)}/mocks';
  static String topicQuizzes(String topicId) =>
      '$_v1/catalog/topics/${Uri.encodeComponent(topicId)}/quizzes';
  static const generalMocks = '$_v1/catalog/general-mocks';

  // Exam
  static const attempts = '$_v1/exam/attempts';
  static const attemptsHistory = '$_v1/exam/attempts/history';
  static const attemptsInProgress = '$_v1/exam/attempts/in-progress';
  static String attempt(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}';
  static String attemptFinish(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/finish';
  static String attemptResult(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/result';
  static String attemptProgress(String id) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/progress';
  static String attemptAnswer(String id, String questionId) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/questions/${Uri.encodeComponent(questionId)}/answer';
  static String attemptFlag(String id, String questionId) =>
      '$_v1/exam/attempts/${Uri.encodeComponent(id)}/questions/${Uri.encodeComponent(questionId)}/flag';

  // Progress
  static const progressOverview = '$_v1/progress/overview';
  static const progressStatistics = '$_v1/progress/statistics';
  static const progressGoal = '$_v1/progress/goal';
  static String progressSubjectTopics(String subjectId) =>
      '$_v1/progress/subjects/${Uri.encodeComponent(subjectId)}/topics';

  // Gamification
  static const gamificationProfile = '$_v1/gamification/profile';
  static const checkIn = '$_v1/gamification/check-in';
  static const leaderboardWeekly = '$_v1/gamification/leaderboard/weekly';
  static const leaderboardMonthly = '$_v1/gamification/leaderboard/monthly';
  static const leaderboardAllTime = '$_v1/gamification/leaderboard/all-time';

  // Billing / Coins
  static const billingReferral = '$_v1/billing/referral';
  static const billingCoins = '$_v1/billing/coins';
  static const billingCoinsTransactions = '$_v1/billing/coins/transactions';

  // Mobile
  static const mobileHome = '$_v1/mobile/home';

  // Notifications
  static const notificationPreferences = '$_v1/notifications/preferences';
  static const pushTokens = '$_v1/notifications/push-tokens';

  // Support / Legal
  static String legal(String type) =>
      '$_v1/public/support/legal/${Uri.encodeComponent(type)}';
}
