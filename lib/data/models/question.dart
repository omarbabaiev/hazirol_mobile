class AnswerOption {
  const AnswerOption({
    required this.id,
    required this.text,
    this.imageUrl,
  });

  /// Short option label such as 'A', 'B', 'C', 'D', 'E'.
  final String id;
  final String text;
  final String? imageUrl;
}

class Question {
  const Question({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctOptionId,
    required this.explanation,
    this.hint,
    this.imageUrl,
    this.explanationVisible = true,
  });

  final String id;
  final String prompt;
  final List<AnswerOption> options;
  final String correctOptionId;
  final String explanation;
  final String? hint;
  final String? imageUrl;
  final bool explanationVisible;

  bool get hasImmediateAnswer => correctOptionId.trim().isNotEmpty;
}
