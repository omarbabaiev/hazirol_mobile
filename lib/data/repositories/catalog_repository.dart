import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class CatalogRepository {
  CatalogRepository(this._client);

  final ApiClient _client;

  Future<List<CatalogTrack>> getTracks() async {
    final list = await _client.getList(ApiConstants.catalogTracks, auth: true);
    return jList(list, CatalogTrack.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }

  Future<List<CatalogSubject>> getSubjects() async {
    final list = await _client.getList(ApiConstants.subjects, auth: true);
    return jList(list, CatalogSubject.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }

  Future<List<CatalogTopic>> getTopics(String subjectId) async {
    final list = await _client.getList(
      ApiConstants.subjectTopics(subjectId),
      auth: true,
    );
    return jList(list, CatalogTopic.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }

  Future<List<CatalogQuiz>> getTopicQuizzes(String topicId) async {
    final list = await _client.getList(
      ApiConstants.topicQuizzes(topicId),
      auth: true,
    );
    return _quizzes(list);
  }

  Future<List<CatalogQuiz>> getSubjectMocks(String subjectId) async {
    final list = await _client.getList(
      ApiConstants.subjectMocks(subjectId),
      auth: true,
    );
    return _quizzes(list);
  }

  Future<List<CatalogQuiz>> getGeneralMocks() async {
    final list = await _client.getList(ApiConstants.generalMocks, auth: true);
    return _quizzes(list);
  }

  List<CatalogQuiz> _quizzes(List<dynamic> list) {
    return jList(list, CatalogQuiz.fromJson)
      ..sort((a, b) {
        final byOrdinal = a.ordinal.compareTo(b.ordinal);
        return byOrdinal != 0
            ? byOrdinal
            : a.variantOrdinal.compareTo(b.variantOrdinal);
      });
  }
}
