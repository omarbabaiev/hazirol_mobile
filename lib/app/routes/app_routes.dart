abstract class AppRoutes {
  static const splash = '/splash';

  /// Splash → login logo flight. Login reads this to reveal the form after the mark lands.
  static const splashLoginHandoff = 'splash-login-handoff';

  /// Splash → track select logo flight. Track select reveals content after the mark lands.
  static const splashTrackHandoff = 'splash-track-handoff';
  static const onboarding = '/onboarding';
  static const trackSelect = '/tracks/select';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const verifyOtp = '/verify-otp';
  static const home = '/home';
  static const profile = '/profile';
  static const profileEdit = '/profile-edit';
  static const settings = '/settings';
  static const subjects = '/subjects';
  static const subjectContent = '/subjects/content';
  static const topicContent = '/subjects/topic';
  static const startFresh = '/tests/start-fresh';
  static const testSession = '/tests/session';
  static const testResult = '/tests/result';
  static const mistakes = '/mistakes';
  static const mockExam = '/tests/mock-exam';
  static const stats = '/stats';
  static const achievements = '/achievements';
  static const achievementDetail = '/achievements/detail';
  static const saved = '/saved';
  static const promo = '/promo';
  static const store = '/store';
  static const subscription = '/subscription';
  static const vip = '/vip';
  static const notifications = '/notifications';
  static const helpCenter = '/help-center';
  static const legal = '/legal';
  static const xpHistory = '/xp-history';
  static const payments = '/payments';
  static const referral = '/referral';
  static const coins = '/coins';
  static const rankMap = '/rank-map';
  static const leaderboardProfile = '/leaderboard/profile';
}
