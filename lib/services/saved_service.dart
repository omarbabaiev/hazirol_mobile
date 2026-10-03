import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/repositories/content_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Saved questions / quizzes / mocks and topic notes (`/content/*`).
class SavedService extends GetxService {
  SavedService(this._auth, this._content);

  final AuthService _auth;
  final ContentRepository _content;

  /// Saved target ids keyed by type (QUESTION | TOPIC_QUIZ | MOCK).
  final savedIds = <String, Set<String>>{}.obs;

  bool get _canUseRemote => _auth.hasAccount;

  bool isSaved(String type, String targetId) =>
      savedIds[type]?.contains(targetId) ?? false;

  Future<void> syncIds() async {
    if (!_canUseRemote) return;
    for (final type in const [
      SavedTypes.question,
      SavedTypes.topicQuiz,
      SavedTypes.mock,
    ]) {
      try {
        savedIds[type] = await _content.getSavedIds(type);
      } on ApiException {
        // Keep last known ids.
      } catch (_) {}
    }
    savedIds.refresh();
  }

  Future<List<ContentSavedItem>> load(String type, {int page = 0}) async {
    if (!_canUseRemote) return const [];
    return _content.getSaved(type, page: page);
  }

  /// Returns the new saved state.
  Future<bool> toggle(String type, String targetId) async {
    final saved = isSaved(type, targetId);
    if (saved) {
      await unsave(type, targetId);
    } else {
      await save(type, targetId);
    }
    return !saved;
  }

  Future<void> save(String type, String targetId) async {
    await _content.save(type: type, targetId: targetId);
    savedIds[type] = {...?savedIds[type], targetId};
    savedIds.refresh();
  }

  Future<void> unsave(String type, String targetId) async {
    await _content.unsave(type: type, targetId: targetId);
    savedIds[type] = {...?savedIds[type]}..remove(targetId);
    savedIds.refresh();
  }

  /// topicId → note text; a missing key means "not loaded yet".
  final topicNotes = <String, String>{}.obs;

  Future<String?> loadTopicNote(String topicId) async {
    final text = (await _content.getTopicNote(topicId))?.trim() ?? '';
    topicNotes[topicId] = text;
    return text;
  }

  Future<void> saveTopicNote(String topicId, String text) async {
    await _content.saveTopicNote(topicId, text);
    topicNotes[topicId] = text;
  }

  void clear() {
    savedIds.clear();
    topicNotes.clear();
  }
}
