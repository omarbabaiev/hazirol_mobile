import 'local_progress_repository.dart';
import 'exam_bank.dart';
import 'package:hazirol_mobile/data/mock/mock_seed_data.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository({required ProgressRepository progressRepository})
      : _progress = progressRepository;

  final ProgressRepository _progress;
  ProgressRepository get progress => _progress;

  @override
  List<ExamTrack> get cachedTracks => MockSeedData.tracks;

  @override
  ExamTrack? trackById(String trackId) {
    for (final t in MockSeedData.tracks) {
      if (t.id == trackId) return t;
    }
    return MockSeedData.tracks.isEmpty ? null : MockSeedData.tracks.first;
  }

  @override
  Future<List<ExamTrack>> getTracks() async => MockSeedData.tracks;

  @override
  Future<List<Subject>> getSubjects() async {
    final subjects = MockSeedData.subjects
        .where((s) => const {'INF', 'LOG', 'ENG'}.contains(s.code))
        .toList()
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

    return subjects.map(_mapSubject).toList();
  }

  @override
  Future<List<Topic>> getTopics(String subjectId) async {
    final topics = MockSeedData.topics
        .where((t) => t.subjectId == subjectId)
        .toList()
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));

    return topics.map(_mapTopic).toList();
  }

  @override
  Future<RecommendedStudy?> getRecommendedStudy() async {
    final subjects = await getSubjects();
    if (subjects.isEmpty) return null;

    final lastSubjectId = _progress.getLastSubjectId();
    final lastTopicId = _progress.getLastTopicId();
    RecommendedStudy? review;
    for (final subject in [
      ...subjects.where((s) => s.id == lastSubjectId),
      ...subjects.where((s) => s.id != lastSubjectId),
    ]) {
      for (final topic in await getTopics(subject.id)) {
        if (topic.status == TopicStatus.locked) continue;
        final candidate = RecommendedStudy(subject: subject, topic: topic);
        if (!topic.isCompleted) return candidate;
        if (review == null || topic.id == lastTopicId) review = candidate;
      }
    }
    return review;
  }

  Subject _mapSubject(SeedSubject seed) {
    final seedTopics = MockSeedData.topics
        .where((t) => t.subjectId == seed.id)
        .map(_mapTopic)
        .toList();
    final completed = seedTopics.where((t) => t.isCompleted).length;
    final earnedStars =
        seedTopics.fold<int>(0, (sum, t) => sum + t.earnedStars);

    return Subject(
      id: seed.id,
      code: seed.code,
      name: seed.name,
      description: seed.description,
      accentKey: seed.accentKey,
      iconKey: seed.iconKey,
      ordinal: seed.ordinal,
      topicCount: seedTopics.length,
      completedTopics: completed,
      earnedStars: earnedStars,
      maxStars: seedTopics.length * 3,
    );
  }

  Topic _mapTopic(SeedTopic seed) {
    final lessons = [
      ...seed.quizzes,
      ...ExamBank.drills.values.where((q) => q.topicId == seed.id)
    ];
    final mappedQuizzes = lessons.map((q) {
      final record = _progress.getQuizProgress(q.id);
      return QuizSummary(
        id: q.id,
        topicId: q.topicId,
        title: q.title,
        questionCount: q.questions.length,
        estimatedMinutes: q.estimatedMinutes,
        bestScorePercent: record?.bestScorePercent,
        earnedStars: record?.earnedStars ?? 0,
      );
    }).toList();

    final attemptedCount = mappedQuizzes.where((q) => q.isAttempted).length;
    final allPassed = Topic.allPassed(mappedQuizzes);

    final progress = _progress;
    final legacy = progress is LocalProgressRepository &&
        seed.quizzes.isNotEmpty &&
        seed.quizzes.every((q) => progress.passedBeforeChecks(q.id));
    final status = allPassed || legacy
        ? TopicStatus.completed
        : (attemptedCount > 0 ? TopicStatus.inProgress : TopicStatus.open);

    final bestScore = mappedQuizzes
        .map((q) => q.bestScorePercent)
        .whereType<int>()
        .fold<int?>(null, (best, v) => best == null || v > best ? v : best);

    final earnedStars = Topic.averageStars(legacy && !allPassed
        ? mappedQuizzes.take(seed.quizzes.length).toList()
        : mappedQuizzes);

    return Topic(
      id: seed.id,
      subjectId: seed.subjectId,
      title: seed.title,
      subtitle: seed.subtitle,
      ordinal: seed.ordinal,
      quizzes: mappedQuizzes,
      status: status,
      bestScorePercent: bestScore,
      earnedStars: earnedStars,
    );
  }
}
