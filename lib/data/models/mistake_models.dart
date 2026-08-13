class MistakeItem {
  final String questionId;
  final String topicId;
  final String topicTitle;
  final String questionText;
  final String? selectedOptionId;
  final String correctOptionId;
  final String createdAtIso;
  final String subject;
  final int questionNumber;
  final bool isCorrected;

  const MistakeItem({
    required this.questionId,
    required this.topicId,
    required this.topicTitle,
    required this.questionText,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.createdAtIso,
    this.subject = 'logic',
    this.questionNumber = 1,
    this.isCorrected = false,
  });

  MistakeItem copyWith({
    String? questionId,
    String? topicId,
    String? topicTitle,
    String? questionText,
    String? selectedOptionId,
    String? correctOptionId,
    String? createdAtIso,
    String? subject,
    int? questionNumber,
    bool? isCorrected,
  }) {
    return MistakeItem(
      questionId: questionId ?? this.questionId,
      topicId: topicId ?? this.topicId,
      topicTitle: topicTitle ?? this.topicTitle,
      questionText: questionText ?? this.questionText,
      selectedOptionId: selectedOptionId ?? this.selectedOptionId,
      correctOptionId: correctOptionId ?? this.correctOptionId,
      createdAtIso: createdAtIso ?? this.createdAtIso,
      subject: subject ?? this.subject,
      questionNumber: questionNumber ?? this.questionNumber,
      isCorrected: isCorrected ?? this.isCorrected,
    );
  }

  Map<String, dynamic> toJson() => {
        'questionId': questionId,
        'topicId': topicId,
        'topicTitle': topicTitle,
        'questionText': questionText,
        'selectedOptionId': selectedOptionId,
        'correctOptionId': correctOptionId,
        'createdAtIso': createdAtIso,
        'subject': subject,
        'questionNumber': questionNumber,
        'isCorrected': isCorrected,
      };

  factory MistakeItem.fromJson(Map<String, dynamic> json) {
    return MistakeItem(
      questionId: json['questionId'] as String? ?? '',
      topicId: json['topicId'] as String? ?? '',
      topicTitle: json['topicTitle'] as String? ?? '',
      questionText: json['questionText'] as String? ?? '',
      selectedOptionId: json['selectedOptionId'] as String?,
      correctOptionId: json['correctOptionId'] as String? ?? '',
      createdAtIso: json['createdAtIso'] as String? ?? '',
      subject: json['subject'] as String? ?? 'logic',
      questionNumber: json['questionNumber'] as int? ?? 1,
      isCorrected: json['isCorrected'] as bool? ?? false,
    );
  }
}
