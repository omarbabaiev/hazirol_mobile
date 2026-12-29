part of 'api_auth_repository.dart';

class _SavedPendingOtp {
  const _SavedPendingOtp({
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.trackId,
    this.diagnosticScorePercent,
  });

  final String? trackId;
  final int dailyGoalQuestions;
  final int? diagnosticScorePercent;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;

  _OnboardingPrefs toOnboardingPrefs() => _OnboardingPrefs(
        dailyGoalQuestions: dailyGoalQuestions,
        diagnosticScorePercent: diagnosticScorePercent,
        experienceLevel: experienceLevel,
        initialXp: initialXp,
        remindersEnabled: remindersEnabled,
      );
}

class _PendingRegistration {
  const _PendingRegistration({
    required this.name,
    required this.surname,
    required this.email,
    required this.password,
    required this.trackId,
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.diagnosticScorePercent,
  });

  final String name;
  final String surname;
  final String email;
  final String password;
  final String trackId;
  final int dailyGoalQuestions;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;
  final int? diagnosticScorePercent;
}

class _PendingLogin {
  const _PendingLogin({required this.email, required this.password});
  final String email;
  final String password;
}

class _OnboardingPrefs {
  const _OnboardingPrefs({
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.diagnosticScorePercent,
  });

  final int dailyGoalQuestions;
  final int? diagnosticScorePercent;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;
}

class _TrackEnrollmentDto {
  const _TrackEnrollmentDto({required this.trackId, required this.active});
  final String trackId;
  final bool active;

  factory _TrackEnrollmentDto.fromJson(Map<String, dynamic> json) =>
      _TrackEnrollmentDto(
        trackId: jStr(json['trackId']) ?? '',
        active: jBool(json['active']),
      );
}

class _CatalogTrackDto {
  const _CatalogTrackDto({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });
  final String id;
  final String code;
  final String name;
  final int ordinal;

  factory _CatalogTrackDto.fromJson(Map<String, dynamic> json) =>
      _CatalogTrackDto(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}
