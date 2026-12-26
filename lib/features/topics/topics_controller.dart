import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/topic.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';

abstract class PathController extends ChangeNotifier {
  bool newlyCompleted = false;
  bool unlockedTopic = false;
  TopicChest? newlyUnlockedChest;

  bool takeUnlockedTopic() {
    final value = unlockedTopic;
    unlockedTopic = false;
    return value;
  }

  bool takeNewlyCompleted() {
    final value = newlyCompleted;
    newlyCompleted = false;
    return value;
  }

  TopicChest? takeNewlyUnlockedChest() {
    final value = newlyUnlockedChest;
    newlyUnlockedChest = null;
    return value;
  }

  void resetUnlocks() {
    unlockedTopic = false;
    newlyCompleted = false;
    newlyUnlockedChest = null;
  }

  void detectUnlocks(String subjectId, List<Topic> previous, List<Topic> next) {
    if (previous.isNotEmpty && next.isNotEmpty) {
      final locked = {
        for (var i = 0; i < previous.length; i++)
          if (TopicsController.blocked(previous, i)) previous[i].id
      };
      unlockedTopic |= next.asMap().entries.any((e) =>
          locked.contains(e.value.id) &&
          !TopicsController.blocked(next, e.key));
      newlyCompleted |= previous.any((t) => !t.isCompleted) &&
          next.every((t) => t.isCompleted);
      if (newlyUnlockedChest == null) {
        for (var i = 2; i < next.length; i += 2) {
          final prevTopic = next[i - 1];
          final wasCompleted =
              previous.any((t) => t.id == prevTopic.id && t.isCompleted);
          if (!wasCompleted && prevTopic.isCompleted) {
            newlyUnlockedChest = (subjectId: subjectId, topicId: prevTopic.id);
            break;
          }
        }
      }
    }
  }
}

class TopicsController extends PathController {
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

  static bool blocked(List<Topic> items, int i) {
    if (items[i].status == TopicStatus.locked) return true;
    if (items[i].isCompleted) return false;
    return items
        .take(i)
        .any((t) => !t.isCompleted && t.status != TopicStatus.locked);
  }

  Future<void> load() async {
    final request = ++_request;
    _isLoading = _topics.isEmpty;
    _loadError = null;
    _safeNotify();

    try {
      final next = await _catalog.getTopics(subjectId);
      if (request != _request || _disposed) return;
      detectUnlocks(subjectId, _topics, next);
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
