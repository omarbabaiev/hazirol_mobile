import 'package:hazirol_mobile/data/api/api_quiz_repository.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/features/topics/topics_controller.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/subject.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

/// Loads active subjects, per-subject topic paths, and recommended next lesson
/// for the home learning path.
class SubjectsController extends PathController {
  SubjectsController({
    required CatalogRepository catalogRepository,
    required ProgressRepository progressRepository,
    this.preferences,
    this.quiz,
    AuthRepository? authRepository,
  })  : _catalog = catalogRepository,
        _progress = progressRepository,
        _auth = authRepository {
    preferences?.pathChanges.addListener(load);
    _lastTrackId = _auth?.currentUser?.activeTrackId;
    _progress.changes.addListener(_onProgressChanged);
    _auth?.changes.addListener(_onAuthChanged);
  }

  final ApiQuizRepository? quiz;
  int _activeRequest = 0;
  List<ActiveAttempt> _attempts = const [];
  List<ActiveAttempt> get attempts => _attempts;

  Future<void> refreshAttempts() async {
    final repo = quiz;
    final request = ++_activeRequest;
    if (repo == null || _auth?.currentUser == null) return;
    try {
      final active = await repo.activeAttempts();
      if (_disposed || request != _activeRequest) return;
      _attempts = active;
      _safeNotify();
    } catch (_) {
      // An unavailable attempt list must not block the lesson path.
    }
  }

  final StudyPreferences? preferences;
  final CatalogRepository _catalog;
  final ProgressRepository _progress;
  final AuthRepository? _auth;

  bool _isLoading = true;
  bool _disposed = false;
  int _request = 0;
  ApiException? _loadError;
  String? _lastTrackId;
  String? _lastUserId;
  List<Subject> _subjects = const [];
  Map<String, List<Topic>> _topicsBySubject = const {};
  RecommendedStudy? _recommended;

  bool get isLoading => _isLoading;
  ApiException? get loadError => _loadError;
  String? get errorMessage => _loadError?.message;
  List<Subject> get subjects => _subjects;
  Map<String, List<Topic>> get topicsBySubject => _topicsBySubject;
  RecommendedStudy? get recommended => _recommended;
  int get dailySolvedCount => _progress.getDailySolvedCount();

  List<Topic> topicsFor(String subjectId) =>
      _topicsBySubject[subjectId] ?? const [];

  /// Returns the recommended active topic id across the home path.
  String? get primaryActiveTopicId {
    final rec = _recommended;
    if (rec != null && rec.topic.status != TopicStatus.locked) {
      return rec.topic.id;
    }
    for (final subject in _subjects) {
      final topics = topicsFor(subject.id);
      for (final topic in topics) {
        if (!topic.isCompleted && topic.status != TopicStatus.locked) {
          return topic.id;
        }
      }
    }
    for (final subject in _subjects) {
      final topics = topicsFor(subject.id);
      if (topics.isNotEmpty) return topics.first.id;
    }
    return null;
  }

  /// First uncompleted unlocked topic id within [subjectId], or first unlocked
  /// topic if all are completed.
  String? activeTopicIdFor(String subjectId) {
    final topics = topicsFor(subjectId);
    for (final topic in topics) {
      if (!topic.isCompleted && topic.status != TopicStatus.locked) {
        return topic.id;
      }
    }
    for (final topic in topics) {
      if (topic.status != TopicStatus.locked) {
        return topic.id;
      }
    }
    return null;
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<List<Topic>> _safeGetTopics(String subjectId) async {
    try {
      return await _catalog.getTopics(subjectId);
    } catch (_) {
      if (!_topicsBySubject.containsKey(subjectId)) rethrow;
      return _topicsBySubject[subjectId]!;
    }
  }

  Future<void> load() async {
    final request = ++_request;
    _lastUserId ??= _auth?.currentUser?.id;
    _lastTrackId ??= _auth?.currentUser?.activeTrackId;
    _isLoading = _subjects.isEmpty;
    _loadError = null;
    _safeNotify();

    try {
      final all = await _catalog.getSubjects();
      if (_disposed || request != _request) return;
      final user = _auth?.currentUser;
      final hidden = user == null ? null : preferences?.hiddenSubjects(user);
      final visible = all.where((s) => hidden?.contains(s.id) != true).toList();
      final fetchedSubjects = visible.isEmpty ? all : visible;

      final topicEntries = await Future.wait(
        fetchedSubjects
            .map((s) async => MapEntry(s.id, await _safeGetTopics(s.id))),
      );
      if (_disposed || request != _request) return;

      RecommendedStudy? nextRecommended = _recommended;
      try {
        nextRecommended = await _catalog.getRecommendedStudy();
      } catch (_) {}
      if (_disposed || request != _request) return;

      for (final entry in topicEntries) {
        detectUnlocks(entry.key, topicsFor(entry.key), entry.value);
      }
      _subjects = fetchedSubjects;
      _topicsBySubject = {
        for (final entry in topicEntries) entry.key: entry.value,
      };
      _recommended = _topicsBySubject.containsKey(nextRecommended?.subject.id)
          ? nextRecommended
          : null;
      _loadError = null;
    } on ApiException catch (e) {
      if (request == _request) _loadError = e;
    } catch (_) {
      if (request == _request) {
        _loadError = const ApiException(
            message: 'Fənlər yüklənmədi. İnternet bağlantısını yoxla.');
      }
    } finally {
      if (request == _request) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void _onProgressChanged() {
    load();
  }

  void _onAuthChanged() {
    final nextUser = _auth?.currentUser?.id;
    final nextTrack = _auth?.currentUser?.activeTrackId;
    if (nextUser == _lastUserId && nextTrack == _lastTrackId) return;
    _lastUserId = nextUser;
    _lastTrackId = nextTrack;
    _attempts = const [];
    refreshAttempts();
    resetUnlocks();
    _subjects = const [];
    _topicsBySubject = const {};
    _recommended = null;
    load();
  }

  @override
  void dispose() {
    _disposed = true;
    preferences?.pathChanges.removeListener(load);
    _progress.changes.removeListener(_onProgressChanged);
    _auth?.changes.removeListener(_onAuthChanged);
    super.dispose();
  }
}
