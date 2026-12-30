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
    this.diagnosticQuestionCount = 5,
  });
  final String id;
  final String code;
  final String name;
  final int ordinal;
  final int diagnosticQuestionCount;

  factory _CatalogTrackDto.fromJson(Map<String, dynamic> json) =>
      _CatalogTrackDto(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
        diagnosticQuestionCount: jIntOrNull(json['diagnosticQuestionCount']) ?? 5,
      );
}

class PublicDiagnosticItemResult {
  const PublicDiagnosticItemResult({
    required this.questionId,
    required this.subjectId,
    required this.correct,
    required this.correctLabel,
    required this.explanation,
    this.selectedLabel,
  });

  final String questionId;
  final String subjectId;
  final bool correct;
  final String? selectedLabel;
  final String correctLabel;
  final String explanation;

  factory PublicDiagnosticItemResult.fromJson(Map<String, dynamic> json) =>
      PublicDiagnosticItemResult(
        questionId: jStr(json['questionId']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        correct: jBool(json['correct']),
        selectedLabel: jStr(json['selectedLabel']),
        correctLabel: jStr(json['correctLabel']) ?? '',
        explanation: jStr(json['explanation']) ?? '',
      );
}

class PublicDiagnosticResult {
  const PublicDiagnosticResult({
    required this.trackId,
    required this.scorePercent,
    required this.correctCount,
    required this.totalCount,
    required this.results,
    this.recommendedSubjectId,
    this.recommendedTopicId,
  });

  final String trackId;
  final int scorePercent;
  final int correctCount;
  final int totalCount;
  final String? recommendedSubjectId;
  final String? recommendedTopicId;
  final List<PublicDiagnosticItemResult> results;

  factory PublicDiagnosticResult.fromJson(Map<String, dynamic> json) =>
      PublicDiagnosticResult(
        trackId: jStr(json['trackId']) ?? '',
        scorePercent: jInt(json['diagnosticScorePercent']),
        correctCount: jInt(json['correctCount']),
        totalCount: jInt(json['totalCount']),
        recommendedSubjectId: jStr(json['recommendedSubjectId']),
        recommendedTopicId: jStr(json['recommendedTopicId']),
        results: jList(json['results'], PublicDiagnosticItemResult.fromJson),
      );
}

class RegisteredDevice {
  const RegisteredDevice({
    required this.id,
    required this.deviceId,
    required this.platform,
    required this.name,
    this.registeredAt,
    this.lastSeenAt,
    this.current = false,
    this.hasCurrentFlag = false,
  });

  final String id;
  final String deviceId;
  final String platform;
  final String name;
  final DateTime? registeredAt;
  final DateTime? lastSeenAt;
  final bool current;
  final bool hasCurrentFlag;

  factory RegisteredDevice.fromJson(Map<String, dynamic> json) =>
      RegisteredDevice(
        id: jStr(json['id']) ?? '',
        deviceId: jStr(json['deviceId']) ?? '',
        platform: (jStr(json['platform']) ?? '').toUpperCase(),
        name: jStr(json['name']) ?? '',
        registeredAt: jDate(json['registeredAt']),
        lastSeenAt: jDate(json['lastSeenAt']),
        current: json['current'] == true,
        hasCurrentFlag: json.containsKey('current') && json['current'] is bool,
      );
}

class DevicesSnapshot {
  const DevicesSnapshot({
    this.limit,
    this.removalsLeft,
    this.devices = const [],
  });

  final int? limit;
  final int? removalsLeft;
  final List<RegisteredDevice> devices;

  factory DevicesSnapshot.fromJson(Map<String, dynamic> json) =>
      DevicesSnapshot(
        limit: jIntOrNull(json['limit']),
        removalsLeft: jIntOrNull(json['removalsLeft']),
        devices: jList(json['devices'], RegisteredDevice.fromJson),
      );
}
