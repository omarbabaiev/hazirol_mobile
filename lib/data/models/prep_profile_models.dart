import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';

enum ExamType {
  dim,
  buraxilis,
  magistratura,
  other,
}

enum PrepLevel {
  beginner,
  intermediate,
  advanced,
}

enum DailyCommitment {
  light, // 15 dəq · 10 sual
  steady, // 30 dəq · 20 sual
  focused, // 45 dəq · 30 sual
  intense, // 60 dəq · 40 sual
}

class ExamTypeOption {
  const ExamTypeOption({
    required this.type,
    required this.titleKey,
    required this.subtitleKey,
    required this.icon,
    required this.accent,
    this.enabled = true,
  });

  final ExamType type;
  final String titleKey;
  final String subtitleKey;
  final IconData icon;
  final Color accent;
  final bool enabled;
}

class SubjectOption {
  const SubjectOption({
    required this.id,
    required this.titleKey,
    required this.icon,
    required this.accent,
  });

  final String id;
  final String titleKey;
  final IconData icon;
  final Color accent;
}

class PrepLevelOption {
  const PrepLevelOption({
    required this.level,
    required this.titleKey,
    required this.subtitleKey,
    required this.icon,
    required this.accent,
  });

  final PrepLevel level;
  final String titleKey;
  final String subtitleKey;
  final IconData icon;
  final Color accent;
}

class DailyCommitmentOption {
  const DailyCommitmentOption({
    required this.commitment,
    required this.titleKey,
    required this.subtitleKey,
    required this.minutes,
    required this.questions,
  });

  final DailyCommitment commitment;
  final String titleKey;
  final String subtitleKey;
  final int minutes;
  final int questions;
}

class TopicStrengthOption {
  const TopicStrengthOption({
    required this.id,
    required this.titleKey,
    required this.subjectId,
    required this.icon,
    required this.accent,
  });

  final String id;
  final String titleKey;
  final String subjectId;
  final IconData icon;
  final Color accent;
}

class PrepProfile {
  const PrepProfile({
    this.examType,
    this.subjectIds = const [],
    this.level,
    this.examDateIso,
    this.dailyMinutes = 30,
    this.dailyQuestionGoal = 20,
    this.daysPerWeek = 5,
    this.targetScore,
    this.estimatedScore,
    this.strongTopicIds = const [],
    this.weakTopicIds = const [],
    this.attendedCourse,
    this.lastPracticeScore,
    this.diagnosticCompleted = false,
    this.setupCompleted = false,
  });

  final ExamType? examType;
  final List<String> subjectIds;
  final PrepLevel? level;
  final String? examDateIso;
  final int dailyMinutes;
  final int dailyQuestionGoal;
  final int daysPerWeek;
  final int? targetScore;
  final int? estimatedScore;
  final List<String> strongTopicIds;
  final List<String> weakTopicIds;
  final bool? attendedCourse;
  final int? lastPracticeScore;
  final bool diagnosticCompleted;
  final bool setupCompleted;

  DateTime? get examDate {
    final raw = examDateIso;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  int? get daysUntilExam {
    final date = examDate;
    if (date == null) return null;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final exam = DateTime(date.year, date.month, date.day);
    return exam.difference(start).inDays;
  }

  PrepProfile copyWith({
    ExamType? examType,
    List<String>? subjectIds,
    PrepLevel? level,
    String? examDateIso,
    int? dailyMinutes,
    int? dailyQuestionGoal,
    int? daysPerWeek,
    int? targetScore,
    int? estimatedScore,
    List<String>? strongTopicIds,
    List<String>? weakTopicIds,
    bool? attendedCourse,
    int? lastPracticeScore,
    bool? diagnosticCompleted,
    bool? setupCompleted,
    bool clearExamDate = false,
    bool clearTargetScore = false,
    bool clearEstimatedScore = false,
    bool clearAttendedCourse = false,
    bool clearLastPracticeScore = false,
  }) {
    return PrepProfile(
      examType: examType ?? this.examType,
      subjectIds: subjectIds ?? this.subjectIds,
      level: level ?? this.level,
      examDateIso: clearExamDate ? null : (examDateIso ?? this.examDateIso),
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      dailyQuestionGoal: dailyQuestionGoal ?? this.dailyQuestionGoal,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      targetScore: clearTargetScore ? null : (targetScore ?? this.targetScore),
      estimatedScore:
          clearEstimatedScore ? null : (estimatedScore ?? this.estimatedScore),
      strongTopicIds: strongTopicIds ?? this.strongTopicIds,
      weakTopicIds: weakTopicIds ?? this.weakTopicIds,
      attendedCourse:
          clearAttendedCourse ? null : (attendedCourse ?? this.attendedCourse),
      lastPracticeScore: clearLastPracticeScore
          ? null
          : (lastPracticeScore ?? this.lastPracticeScore),
      diagnosticCompleted: diagnosticCompleted ?? this.diagnosticCompleted,
      setupCompleted: setupCompleted ?? this.setupCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'exam_type': examType?.name,
        'subject_ids': subjectIds,
        'level': level?.name,
        'exam_date': examDateIso,
        'daily_minutes': dailyMinutes,
        'daily_question_goal': dailyQuestionGoal,
        'days_per_week': daysPerWeek,
        'target_score': targetScore,
        'estimated_score': estimatedScore,
        'strong_topic_ids': strongTopicIds,
        'weak_topic_ids': weakTopicIds,
        'attended_course': attendedCourse,
        'last_practice_score': lastPracticeScore,
        'diagnostic_completed': diagnosticCompleted,
        'setup_completed': setupCompleted,
      };

  /// Body for `PUT /api/v1/me/prep-profile` (`PrepProfileInput`).
  Map<String, dynamic> toApiJson() {
    const allowedSubjects = {'informatics', 'logic'};
    return {
      'subjectIds':
          subjectIds.where(allowedSubjects.contains).toList(growable: false),
      if (level != null) 'level': level!.name,
      'examDate': examDateIso,
      'dailyMinutes': dailyMinutes,
      'dailyQuestionGoal': dailyQuestionGoal,
      'daysPerWeek': daysPerWeek,
      if (targetScore != null) 'targetScore': targetScore,
      'weakTopicIds': weakTopicIds,
      'strongTopicIds': strongTopicIds,
    };
  }

  factory PrepProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PrepProfile();
    // Local snake_case + API camelCase.
    final examTypeRaw = (json['exam_type'] ?? json['examType']) as String?;
    final levelRaw = (json['level']) as String?;
    return PrepProfile(
      examType: ExamType.values.asNameMap()[examTypeRaw],
      subjectIds: ((json['subject_ids'] ?? json['subjectIds']) as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      level: PrepLevel.values.asNameMap()[levelRaw],
      examDateIso: (json['exam_date'] ?? json['examDate']) as String?,
      dailyMinutes:
          ((json['daily_minutes'] ?? json['dailyMinutes']) as num?)?.toInt() ??
              30,
      dailyQuestionGoal:
          ((json['daily_question_goal'] ?? json['dailyQuestionGoal']) as num?)
                  ?.toInt() ??
              20,
      daysPerWeek:
          ((json['days_per_week'] ?? json['daysPerWeek']) as num?)?.toInt() ??
              5,
      targetScore:
          ((json['target_score'] ?? json['targetScore']) as num?)?.toInt(),
      estimatedScore:
          ((json['estimated_score'] ?? json['estimatedScore']) as num?)
              ?.toInt(),
      strongTopicIds:
          ((json['strong_topic_ids'] ?? json['strongTopicIds']) as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
      weakTopicIds: ((json['weak_topic_ids'] ?? json['weakTopicIds']) as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      attendedCourse:
          (json['attended_course'] ?? json['attendedCourse']) as bool?,
      lastPracticeScore:
          ((json['last_practice_score'] ?? json['lastPracticeScore']) as num?)
              ?.toInt(),
      diagnosticCompleted: (json['diagnostic_completed'] ??
              json['diagnosticCompleted']) as bool? ??
          false,
      setupCompleted:
          (json['setup_completed'] ?? json['setupCompleted']) as bool? ?? false,
    );
  }
}

abstract class PrepCatalog {
  static const scoreMin = 0;
  static const scoreMax = 100;
  static const daysPerWeekOptions = [1, 2, 3, 4, 5, 6, 7];
  static const minutesPerDayOptions = [15, 30, 45, 60, 90];

  /// Onboarding diaqnostik sessiya identifikatoru.
  static const onboardingDiagnosticTopicId = 'onboarding_diagnostic';

  static const examTypes = [
    ExamTypeOption(
      type: ExamType.dim,
      titleKey: 'onboarding_exam_dim',
      subtitleKey: 'onboarding_exam_dim_desc',
      icon: AppIcons.school,
      accent: AppColors.primary,
      enabled: false,
    ),
    ExamTypeOption(
      type: ExamType.buraxilis,
      titleKey: 'onboarding_exam_buraxilis',
      subtitleKey: 'onboarding_exam_buraxilis_desc',
      icon: AppIcons.flag,
      accent: AppColors.secondary,
      enabled: false,
    ),
    ExamTypeOption(
      type: ExamType.magistratura,
      titleKey: 'onboarding_exam_magistratura',
      subtitleKey: 'onboarding_exam_magistratura_desc',
      icon: AppIcons.teacher,
      accent: AppColors.skyDark,
      enabled: true,
    ),
    ExamTypeOption(
      type: ExamType.other,
      titleKey: 'onboarding_exam_other',
      subtitleKey: 'onboarding_exam_other_desc',
      icon: AppIcons.document,
      accent: AppColors.sageDark,
      enabled: false,
    ),
  ];

  static const subjects = [
    SubjectOption(
      id: 'math',
      titleKey: 'onboarding_subject_math',
      icon: AppIcons.logic,
      accent: AppColors.primary,
    ),
    SubjectOption(
      id: 'azerbaijani',
      titleKey: 'onboarding_subject_az',
      icon: AppIcons.translate,
      accent: AppColors.secondary,
    ),
    SubjectOption(
      id: 'english',
      titleKey: 'onboarding_subject_en',
      icon: AppIcons.book,
      accent: AppColors.skyDark,
    ),
    SubjectOption(
      id: 'informatics',
      titleKey: 'onboarding_subject_inf',
      icon: AppIcons.code,
      accent: AppColors.sageDark,
    ),
    SubjectOption(
      id: 'physics',
      titleKey: 'onboarding_subject_physics',
      icon: AppIcons.lamp,
      accent: AppColors.secondaryDark,
    ),
    SubjectOption(
      id: 'chemistry',
      titleKey: 'onboarding_subject_chem',
      icon: AppIcons.cpu,
      accent: AppColors.roseDark,
    ),
    SubjectOption(
      id: 'history',
      titleKey: 'onboarding_subject_history',
      icon: AppIcons.document,
      accent: AppColors.sandDark,
    ),
    SubjectOption(
      id: 'logic',
      titleKey: 'onboarding_subject_logic',
      icon: AppIcons.hierarchy,
      accent: Color(0xFF7C6BC4),
    ),
  ];

  static const levels = [
    PrepLevelOption(
      level: PrepLevel.beginner,
      titleKey: 'onboarding_level_beginner',
      subtitleKey: 'onboarding_level_beginner_desc',
      icon: AppIcons.play,
      accent: AppColors.sageDark,
    ),
    PrepLevelOption(
      level: PrepLevel.intermediate,
      titleKey: 'onboarding_level_intermediate',
      subtitleKey: 'onboarding_level_intermediate_desc',
      icon: AppIcons.activity,
      accent: AppColors.primary,
    ),
    PrepLevelOption(
      level: PrepLevel.advanced,
      titleKey: 'onboarding_level_advanced',
      subtitleKey: 'onboarding_level_advanced_desc',
      icon: AppIcons.trendUp,
      accent: AppColors.secondary,
    ),
  ];

  static const commitments = [
    DailyCommitmentOption(
      commitment: DailyCommitment.light,
      titleKey: 'onboarding_daily_light',
      subtitleKey: 'onboarding_daily_light_desc',
      minutes: 15,
      questions: 10,
    ),
    DailyCommitmentOption(
      commitment: DailyCommitment.steady,
      titleKey: 'onboarding_daily_steady',
      subtitleKey: 'onboarding_daily_steady_desc',
      minutes: 30,
      questions: 20,
    ),
    DailyCommitmentOption(
      commitment: DailyCommitment.focused,
      titleKey: 'onboarding_daily_focused',
      subtitleKey: 'onboarding_daily_focused_desc',
      minutes: 45,
      questions: 30,
    ),
    DailyCommitmentOption(
      commitment: DailyCommitment.intense,
      titleKey: 'onboarding_daily_intense',
      subtitleKey: 'onboarding_daily_intense_desc',
      minutes: 60,
      questions: 40,
    ),
  ];

  static const topics = [
    TopicStrengthOption(
      id: 'algorithms',
      titleKey: 'onboarding_topic_algorithms',
      subjectId: 'informatics',
      icon: AppIcons.code,
      accent: AppColors.sageDark,
    ),
    TopicStrengthOption(
      id: 'programming_basics',
      titleKey: 'onboarding_topic_programming',
      subjectId: 'informatics',
      icon: AppIcons.cpu,
      accent: AppColors.primary,
    ),
    TopicStrengthOption(
      id: 'data_structures',
      titleKey: 'onboarding_topic_data_structures',
      subjectId: 'informatics',
      icon: AppIcons.hierarchy,
      accent: AppColors.skyDark,
    ),
    TopicStrengthOption(
      id: 'networks',
      titleKey: 'onboarding_topic_networks',
      subjectId: 'informatics',
      icon: AppIcons.flash,
      accent: AppColors.secondary,
    ),
    TopicStrengthOption(
      id: 'logic_reasoning',
      titleKey: 'onboarding_topic_logic',
      subjectId: 'logic',
      icon: AppIcons.logic,
      accent: Color(0xFF7C6BC4),
    ),
    TopicStrengthOption(
      id: 'verbal_logic',
      titleKey: 'onboarding_topic_verbal',
      subjectId: 'logic',
      icon: AppIcons.translate,
      accent: AppColors.roseDark,
    ),
    TopicStrengthOption(
      id: 'algebra',
      titleKey: 'onboarding_topic_algebra',
      subjectId: 'math',
      icon: AppIcons.activity,
      accent: AppColors.primary,
    ),
    TopicStrengthOption(
      id: 'geometry',
      titleKey: 'onboarding_topic_geometry',
      subjectId: 'math',
      icon: AppIcons.target,
      accent: AppColors.secondaryDark,
    ),
    TopicStrengthOption(
      id: 'english_grammar',
      titleKey: 'onboarding_topic_en_grammar',
      subjectId: 'english',
      icon: AppIcons.book,
      accent: AppColors.skyDark,
    ),
    TopicStrengthOption(
      id: 'english_vocab',
      titleKey: 'onboarding_topic_en_vocab',
      subjectId: 'english',
      icon: AppIcons.document,
      accent: AppColors.sageDark,
    ),
    TopicStrengthOption(
      id: 'az_grammar',
      titleKey: 'onboarding_topic_az_grammar',
      subjectId: 'azerbaijani',
      icon: AppIcons.translate,
      accent: AppColors.secondary,
    ),
    TopicStrengthOption(
      id: 'physics_mechanics',
      titleKey: 'onboarding_topic_mechanics',
      subjectId: 'physics',
      icon: AppIcons.lamp,
      accent: AppColors.sandDark,
    ),
  ];

  static List<TopicStrengthOption> topicsForSubjects(List<String> subjectIds) {
    if (subjectIds.isEmpty) return topics;
    final matched =
        topics.where((t) => subjectIds.contains(t.subjectId)).toList();
    return matched.isEmpty ? topics : matched;
  }

  static int questionsForMinutes(int minutes) {
    for (final option in commitments) {
      if (option.minutes == minutes) return option.questions;
    }
    if (minutes <= 15) return 10;
    if (minutes <= 30) return 20;
    if (minutes <= 45) return 30;
    if (minutes <= 60) return 40;
    return 50;
  }
}
