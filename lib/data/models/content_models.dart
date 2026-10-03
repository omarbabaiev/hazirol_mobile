import 'package:hazirol_mobile/data/models/entitlement_models.dart';
import 'package:hazirol_mobile/data/models/exam_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

/// `SavedItemType`.
abstract class SavedTypes {
  static const question = 'QUESTION';
  static const topicQuiz = 'TOPIC_QUIZ';
  static const mock = 'MOCK';
}

/// `SavedItemResponse`.
class ContentSavedItem {
  final String type;
  final String targetId;
  final DateTime? savedAt;
  final String? subjectId;
  final String? topicId;
  final String title;
  final String? format;
  final List<ExamOption> options;
  final String? correctLabel;
  final String? explanation;
  final PaywallDecision? paywall;

  const ContentSavedItem({
    required this.type,
    required this.targetId,
    this.savedAt,
    this.subjectId,
    this.topicId,
    required this.title,
    this.format,
    this.options = const [],
    this.correctLabel,
    this.explanation,
    this.paywall,
  });

  factory ContentSavedItem.fromJson(Map<String, dynamic> json) =>
      ContentSavedItem(
        type: jStr(json['type']) ?? SavedTypes.question,
        targetId: jStr(json['targetId']) ?? '',
        savedAt: jDate(json['savedAt']),
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        title: jStr(json['title']) ?? '',
        format: jStr(json['format']),
        options: jList(json['options'], ExamOption.fromJson),
        correctLabel: jStr(json['correctLabel']),
        explanation: jStr(json['explanation']),
        paywall: PaywallDecision.tryParse(json['paywall']),
      );
}
