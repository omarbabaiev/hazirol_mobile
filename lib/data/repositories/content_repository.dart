import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/content_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class ContentRepository {
  ContentRepository(this._client);

  final ApiClient _client;

  Future<List<ContentSavedItem>> getSaved(
    String type, {
    int page = 0,
    int size = 50,
  }) async {
    final list = await _client.getList(
      ApiConstants.saved,
      auth: true,
      query: {'type': type, 'page': '$page', 'size': '$size'},
    );
    return jList(list, ContentSavedItem.fromJson);
  }

  Future<Set<String>> getSavedIds(String type) async {
    final list = await _client.getList(
      ApiConstants.savedIds,
      auth: true,
      query: {'type': type},
    );
    return jStrings(list).toSet();
  }

  Future<void> save({required String type, required String targetId}) async {
    await _client.post(
      ApiConstants.saved,
      auth: true,
      body: {'type': type, 'targetId': targetId},
    );
  }

  Future<void> unsave({required String type, required String targetId}) async {
    await _client.delete(ApiConstants.savedItem(type, targetId), auth: true);
  }

  Future<String?> getTopicNote(String topicId) async {
    final json = await _client.get(ApiConstants.topicNote(topicId), auth: true);
    if (json == null) return null;
    // Swagger: `Map<String, String>` without a documented key.
    final text = jStr(json['text']);
    if (text != null) return text;
    final values = json.values.whereType<String>().toList();
    return values.length == 1 ? values.first : null;
  }

  Future<void> saveTopicNote(String topicId, String text) async {
    await _client.put(
      ApiConstants.topicNote(topicId),
      auth: true,
      body: {'text': text},
    );
  }
}
