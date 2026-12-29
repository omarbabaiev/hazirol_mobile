/// Exam track / preparation goal selectable during onboarding and profile.
class ExamTrack {
  const ExamTrack({
    required this.id,
    required this.code,
    required this.name,
    required this.subtitle,
    required this.accentKey,
    required this.iconKey,
    required this.ordinal,
    this.diagnosticQuestionCount = 3,
  });

  final String id;
  final String code;
  final String name;
  final String subtitle;
  final String accentKey;
  final String iconKey;
  final int ordinal;
  final int diagnosticQuestionCount;
}
