import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

class TopicsController extends ChangeNotifier {
  TopicsController({
    required this.subjectId,
    required CatalogRepository catalogRepository,
    required ProgressRepository progressRepository,
  })  : _catalog = catalogRepository,
        _progress = progressRepository {
    _progress.changes.addListener(_onProgressChanged);
  }

  final String subjectId;
  final CatalogRepository _catalog;
  final ProgressRepository _progress;

  bool _isLoading = true;
  bool _disposed = false;
  bool newlyCompleted = false;
  bool unlockedTopic = false;
  int _request = 0;
  ApiException? _loadError;
  List<Topic> _topics = const [];

  bool get isLoading => _isLoading;
  ApiException? get loadError => _loadError;
  String? get errorMessage => _loadError?.message;
  List<Topic> get topics => _topics;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  int get completedCount => _topics.where((t) => t.isCompleted).length;

  int get earnedStars =>
      _topics.fold<int>(0, (sum, topic) => sum + topic.earnedStars);

  int get maxStars => _topics.length * 3;

  double get progress =>
      _topics.isEmpty ? 0 : (completedCount / _topics.length).clamp(0.0, 1.0);

  String? get activeTopicId {
    for (final topic in _topics) {
      if (!topic.isCompleted && topic.status != TopicStatus.locked) {
        return topic.id;
      }
    }
    return _topics.isEmpty ? null : _topics.first.id;
  }

  Future<void> load() async {
    final request = ++_request;
    _isLoading = _topics.isEmpty;
    _loadError = null;
    _safeNotify();

    try {
      final next = await _catalog.getTopics(subjectId);
      if (request != _request || _disposed) return;
      if (_topics.isNotEmpty && next.isNotEmpty) {
        final locked = _topics
            .where((t) => t.status == TopicStatus.locked)
            .map((t) => t.id)
            .toSet();
        unlockedTopic |= next.any(
            (t) => locked.contains(t.id) && t.status != TopicStatus.locked);
        newlyCompleted |= _topics.any((t) => !t.isCompleted) &&
            next.every((t) => t.isCompleted);
      }
      _topics = next;
      _loadError = null;
    } on ApiException catch (e) {
      if (request == _request) _loadError = e;
    } catch (_) {
      if (request == _request) {
        _loadError = const ApiException(
            message: 'Mövzular yüklənmədi. İnternet bağlantısını yoxla.');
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

  @override
  void dispose() {
    _disposed = true;
    _progress.changes.removeListener(_onProgressChanged);
    super.dispose();
  }
}
