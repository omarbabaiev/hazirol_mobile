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
  });

  final String id;
  final String code;
  final String name;
  final String subtitle;
  final String accentKey;
  final String iconKey;
  final int ordinal;
}
