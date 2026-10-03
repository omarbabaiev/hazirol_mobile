import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Remote catalog (`/catalog/*`). All endpoints require a signed-in account.
class CatalogService {
  CatalogService(this._repository, this._auth);

  final CatalogRepository _repository;
  final AuthService _auth;

  List<CatalogSubject> subjects = const [];
  final _topics = <String, List<CatalogTopic>>{};
  final _quizzes = <String, List<CatalogQuiz>>{};
  final _subjectMocks = <String, List<CatalogQuiz>>{};
  List<CatalogQuiz>? _generalMocks;

  bool get canUseRemote => _auth.hasAccount;

  /// Every topic loaded so far (across subjects).
  List<CatalogTopic> get topics => [for (final t in _topics.values) ...t];

  CatalogSubject? subjectById(String? id) {
    if (id == null) return null;
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  CatalogSubject? subjectByCode(String code) {
    final needle = code.toLowerCase();
    for (final s in subjects) {
      if (s.code.toLowerCase() == needle) return s;
    }
    return null;
  }

  CatalogTopic? topicById(String? id) {
    if (id == null) return null;
    for (final list in _topics.values) {
      for (final t in list) {
        if (t.id == id) return t;
      }
    }
    return null;
  }

  CatalogQuiz? quizById(String? id) {
    if (id == null) return null;
    final sources = [
      ..._quizzes.values,
      ..._subjectMocks.values,
      if (_generalMocks != null) _generalMocks!,
    ];
    for (final list in sources) {
      for (final q in list) {
        if (q.id == id) return q;
      }
    }
    return null;
  }

  List<CatalogTopic>? cachedTopics(String subjectId) => _topics[subjectId];

  List<CatalogQuiz>? cachedQuizzes(String topicId) => _quizzes[topicId];

  Future<List<CatalogSubject>> loadSubjects({bool force = false}) async {
    if (!canUseRemote) return subjects;
    if (subjects.isNotEmpty && !force) return subjects;
    subjects = await _repository.getSubjects();
    return subjects;
  }

  Future<List<CatalogTopic>> loadTopics(
    String subjectId, {
    bool force = false,
  }) async {
    if (!canUseRemote) return const [];
    final cached = _topics[subjectId];
    if (cached != null && !force) return cached;
    final list = await _repository.getTopics(subjectId);
    _topics[subjectId] = list;
    return list;
  }

  Future<List<CatalogQuiz>> loadQuizzes(
    String topicId, {
    bool force = false,
  }) async {
    if (!canUseRemote) return const [];
    final cached = _quizzes[topicId];
    if (cached != null && !force) return cached;
    final list = await _repository.getTopicQuizzes(topicId);
    _quizzes[topicId] = list;
    return list;
  }

  Future<List<CatalogQuiz>> loadSubjectMocks(
    String subjectId, {
    bool force = false,
  }) async {
    if (!canUseRemote) return const [];
    final cached = _subjectMocks[subjectId];
    if (cached != null && !force) return cached;
    final list = await _repository.getSubjectMocks(subjectId);
    _subjectMocks[subjectId] = list;
    return list;
  }

  Future<List<CatalogQuiz>> loadGeneralMocks({bool force = false}) async {
    if (!canUseRemote) return const [];
    final cached = _generalMocks;
    if (cached != null && !force) return cached;
    final list = await _repository.getGeneralMocks();
    _generalMocks = list;
    return list;
  }

  /// Drops cached access flags (after purchase / promo / plan change).
  void invalidate() {
    _topics.clear();
    _quizzes.clear();
    _subjectMocks.clear();
    _generalMocks = null;
  }

  void clear() {
    subjects = const [];
    invalidate();
  }
}
