import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

/// Contract for authentication, OTP verification, and user track preferences.
abstract class AuthRepository {
  Listenable get changes;
  UserProfile? get currentUser;
  bool get isAuthenticated => currentUser != null;

  /// Whether Sign in with Apple should be offered by the UI.
  bool get supportsAppleSignIn => true;

  /// Non-null only in local mock mode; production API sends OTP via email.
  String? get demoOtpHint => null;

  /// One-shot session notification (e.g. `SESSION_REPLACED`), consumed on read.
  String? takeSessionMessage() => null;

  Future<String?> registerWithEmail({
    required String name,
    required String surname,
    required String email,
    required String password,
    required String trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  });

  Future<bool> verifyOtp({
    required String email,
    required String code,
  });

  Future<void> resendOtp(String email);

  Future<String?> loginWithEmail({
    required String email,
    required String password,
  });

  Future<void> signInWithGoogle({
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  });

  Future<void> signInWithApple({
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  });

  Future<void> requestPasswordReset(String email);

  Future<void> updateActiveTrack(String trackId);

  Future<void> updateDailyGoal(int dailyGoalQuestions);

  Future<void> updateRemindersEnabled(bool enabled) async {}

  Future<void> awardLocalXp(int delta) async {}

  Future<void> updateProfile(
      {required String name,
      required String surname,
      required String username});

  Future<void> updateAvatar(AvatarStyle style) async {}

  Future<void> logout();
}
