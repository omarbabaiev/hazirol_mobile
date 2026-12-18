import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';

class RecommendedStudy {
  const RecommendedStudy({
    required this.subject,
    required this.topic,
  });

  final Subject subject;
  final Topic topic;
}

/// Contract for loading exam tracks, subjects, and topic learning paths.
abstract class CatalogRepository {
  List<ExamTrack> get cachedTracks;
  ExamTrack? trackById(String trackId);
  Future<List<ExamTrack>> getTracks();
  Future<List<Subject>> getSubjects();
  Future<List<Topic>> getTopics(String subjectId);
  Future<RecommendedStudy?> getRecommendedStudy();
}
