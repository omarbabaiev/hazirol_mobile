abstract class StorageKeys {
  static const onboardingCompleted = 'onboarding_completed';
  static const authToken = 'auth_token';
  static const refreshToken = 'refresh_token';
  static const guestMode = 'guest_mode';
  static const userId = 'user_id';
  static const themeDark = 'theme_dark';
  static const userName = 'user_name';
  static const userEmail = 'user_email';
  static const userPhone = 'user_phone';
  static const notificationsEnabled = 'notifications_enabled';
  static const notificationsLastSeenAt = 'notifications_last_seen_at';
  static const fcmToken = 'fcm_token';
  static const userProgress = 'user_progress';
  static const examDate = 'exam_date';
  static const dailyQuestionGoal = 'daily_question_goal';
  static const prepGoalsSetupCompleted = 'prep_goals_setup_completed';
  static const prepProfile = 'prep_profile';
  static const activeTrackId = 'active_track_id';

  /// Uploaded profile photo id, per user (no backend read endpoint).
  static String profilePhotoFileId(String userId) =>
      'profile_photo_file_id_$userId';
}
