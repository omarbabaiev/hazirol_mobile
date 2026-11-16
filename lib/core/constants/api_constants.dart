abstract class ApiConstants {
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
  /// Override with `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '928093175391-i6tej1nmp7u3p3qk6mvkngj7dfvgeb2g.apps.googleusercontent.com',
  );

  /// iOS OAuth client ID (hazirol-510816). Override with
  /// `--dart-define=GOOGLE_IOS_CLIENT_ID=...`
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '928093175391-b3j7ikip3gshv00vcka1p6und438kvqi.apps.googleusercontent.com',
  );

  // Users
  static const updateUser = '$_v1/users/update';
  static const myTracks = '$_v1/users/me/tracks';
  static String myTrack(String trackId) => '$_v1/users/me/tracks/$trackId';
  static String myTrackActive(String trackId) =>
      '$_v1/users/me/tracks/$trackId/active';

  // File storage
  static const fileImageUpload = '$_v1/file-storage/image/upload';
  static String fileUrl(String fileId) => '$_v1/file-storage/$fileId/url';
  static String fileDownload(String fileId) =>
      '$_v1/file-storage/$fileId/download';
  static String fileDelete(String fileId) => '$_v1/file-storage/$fileId';

  // Catalog
  static const catalogTracks = '$_v1/catalog/tracks';
  static const subjects = '$_v1/catalog/subjects';
  static String subjectTopics(String subjectId) =>
      '$_v1/catalog/subjects/$subjectId/topics';
  static String subjectMocks(String subjectId) =>
      '$_v1/catalog/subjects/$subjectId/mocks';
  static String topicQuizzes(String topicId) =>
      '$_v1/catalog/topics/$topicId/quizzes';
  static const generalMocks = '$_v1/catalog/general-mocks';

  // Exam
  static const attempts = '$_v1/exam/attempts';
  static const attemptsHistory = '$_v1/exam/attempts/history';
  static const attemptsInProgress = '$_v1/exam/attempts/in-progress';
  static String attempt(String id) => '$_v1/exam/attempts/$id';
  static String attemptFinish(String id) => '$_v1/exam/attempts/$id/finish';
  static String attemptResult(String id) => '$_v1/exam/attempts/$id/result';
  static String attemptAnswer(String id, String questionId) =>
      '$_v1/exam/attempts/$id/questions/$questionId/answer';
  static String attemptFlag(String id, String questionId) =>
      '$_v1/exam/attempts/$id/questions/$questionId/flag';
  static const mistakes = '$_v1/exam/mistakes';
  static const mistakesSummary = '$_v1/exam/mistakes/summary';
  static const mistakesReplay = '$_v1/exam/mistakes/replay';
  static const weakTopicsReview = '$_v1/exam/weak-topics/review';

  // Progress
  static const progressOverview = '$_v1/progress/overview';
  static const progressStatistics = '$_v1/progress/statistics';
  static const progressAnalytics = '$_v1/progress/analytics';
  static const progressPrediction = '$_v1/progress/prediction';
  static const progressDailyPlan = '$_v1/progress/daily-plan';
  static const progressExamPrep = '$_v1/progress/exam-prep';
  static const progressGoal = '$_v1/progress/goal';
  static String progressSubjectTopics(String subjectId) =>
      '$_v1/progress/subjects/$subjectId/topics';

  // Gamification
  static const gamificationProfile = '$_v1/gamification/profile';
  static const checkIn = '$_v1/gamification/check-in';
  static const xpHistory = '$_v1/gamification/xp-history';
  static const leaderboardDaily = '$_v1/gamification/leaderboard/daily';
  static const leaderboardWeekly = '$_v1/gamification/leaderboard/weekly';
  static const leaderboardMonthly = '$_v1/gamification/leaderboard/monthly';
  static const leaderboardYearly = '$_v1/gamification/leaderboard/yearly';
  static const leaderboardAllTime = '$_v1/gamification/leaderboard/all-time';

  // Entitlements & billing
  static const entitlementAccess = '$_v1/entitlements/access';
  static const billingStore = '$_v1/billing/store';
  static const billingSubscription = '$_v1/billing/subscription';
  static const billingSubscriptionCancel = '$_v1/billing/subscription/cancel';
  static const billingSubscriptionSubject = '$_v1/billing/subscription/subject';
  static const billingPurchases = '$_v1/billing/purchases';
  static const billingPayments = '$_v1/billing/payments';
  static const billingReferral = '$_v1/billing/referral';
  static const billingCoins = '$_v1/billing/coins';
  static const billingCoinTransactions = '$_v1/billing/coins/transactions';
  static const promoRedeem = '$_v1/billing/promo-codes/redeem';
  static const promoQuote = '$_v1/billing/promo-codes/quote';
  static const promoMine = '$_v1/billing/promo-codes/mine';

  // Content
  static const saved = '$_v1/content/saved';
  static const savedIds = '$_v1/content/saved/ids';
  static String savedItem(String type, String targetId) =>
      '$_v1/content/saved/$type/$targetId';
  static String topicNote(String topicId) =>
      '$_v1/content/topics/$topicId/note';

  // Mobile
  static const mobileHome = '$_v1/mobile/home';
  static const mobileBanners = '$_v1/mobile/banners';

  // Notifications
  static const notifications = '$_v1/notifications';
  static const notificationPreferences = '$_v1/notifications/preferences';
  static const pushTokens = '$_v1/notifications/push-tokens';

  // Support
  static const faqs = '$_v1/public/support/faqs';
  static String legal(String type) => '$_v1/public/support/legal/$type';
  static const supportMessages = '$_v1/support/messages';
  static const contactUs = '$_v1/support/public/contact-us';
}
