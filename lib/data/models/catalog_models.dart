import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

/// `TrackResponse` — selectable exam direction.
class CatalogTrack {
  final String id;
  final String code;
  final String name;
  final int ordinal;

  const CatalogTrack({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });

  factory CatalogTrack.fromJson(Map<String, dynamic> json) => CatalogTrack(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}

/// `TrackEnrollmentView`.
class TrackEnrollment {
  final String trackId;
  final String code;
  final String name;
  final bool active;
  final DateTime? enrolledAt;

  const TrackEnrollment({
    required this.trackId,
    required this.code,
    required this.name,
    required this.active,
    this.enrolledAt,
  });

  factory TrackEnrollment.fromJson(Map<String, dynamic> json) =>
      TrackEnrollment(
        trackId: jStr(json['trackId']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        active: jBool(json['active']),
        enrolledAt: jDate(json['enrolledAt']),
      );
}

/// `QuizFormat`.
abstract class QuizFormats {
  static const topicQuiz = 'TOPIC_QUIZ';
  static const subjectMock = 'SUBJECT_MOCK';
  static const generalMock = 'GENERAL_MOCK';
  static const mistakeReview = 'MISTAKE_REVIEW';
  static const weakTopicReview = 'WEAK_TOPIC_REVIEW';
}

/// `SubjectResponse`.
class CatalogSubject {
  final String id;
  final String code;
  final String name;
  final int ordinal;

  const CatalogSubject({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });

  factory CatalogSubject.fromJson(Map<String, dynamic> json) => CatalogSubject(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}

/// `TopicResponse`.
class CatalogTopic {
  final String id;
  final String subjectId;
  final String name;
  final int ordinal;
  final bool accessible;
  final PaywallDecision? paywall;

  const CatalogTopic({
    required this.id,
    required this.subjectId,
    required this.name,
    required this.ordinal,
    required this.accessible,
    this.paywall,
  });

  factory CatalogTopic.fromJson(Map<String, dynamic> json) => CatalogTopic(
        id: jStr(json['id']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
        accessible: jBool(json['accessible'], true),
        paywall: PaywallDecision.tryParse(json['paywall']),
      );
}

/// `QuizResponse` (topic quiz variants, subject mocks, general mocks).
class CatalogQuiz {
  final String id;
  final String format;
  final String title;
  final int variantOrdinal;
  final int ordinal;
  final int questionCount;

  /// Null when the quiz has no timer.
  final int? durationMinutes;
  final bool accessible;
  final PaywallDecision? paywall;

  const CatalogQuiz({
    required this.id,
    required this.format,
    required this.title,
    required this.variantOrdinal,
    required this.ordinal,
    required this.questionCount,
    this.durationMinutes,
    required this.accessible,
    this.paywall,
  });

  factory CatalogQuiz.fromJson(Map<String, dynamic> json) => CatalogQuiz(
        id: jStr(json['id']) ?? '',
        format: jStr(json['format']) ?? QuizFormats.topicQuiz,
        title: jStr(json['title']) ?? '',
        variantOrdinal: jInt(json['variantOrdinal']),
        ordinal: jInt(json['ordinal']),
        questionCount: jInt(json['questionCount']),
        durationMinutes: jIntOrNull(json['durationMinutes']),
        accessible: jBool(json['accessible'], true),
        paywall: PaywallDecision.tryParse(json['paywall']),
      );
}
