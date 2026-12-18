/// Academic subject with user progress summary.
class Subject {
  const Subject({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.accentKey,
    required this.iconKey,
    required this.ordinal,
    required this.topicCount,
    this.completedTopics = 0,
    this.earnedStars = 0,
    this.maxStars = 0,
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final String accentKey;
  final String iconKey;
  final int ordinal;
  final int topicCount;
  final int completedTopics;
  final int earnedStars;
  final int maxStars;

  double get progress =>
      topicCount == 0 ? 0 : (completedTopics / topicCount).clamp(0.0, 1.0);

  int get progressPercent => (progress * 100).round();
}
