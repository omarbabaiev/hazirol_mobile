import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';

class TrackRepository {
  TrackRepository(this._client);

  final ApiClient _client;

  Future<List<TrackEnrollment>> mine() async {
    final list = await _client.getList(ApiConstants.myTracks, auth: true);
    return jList(list, TrackEnrollment.fromJson);
  }

  /// First enrollment becomes the active track. Repeating is a no-op.
  Future<void> enroll(String trackId) async {
    await _client.post(ApiConstants.myTrack(trackId), auth: true);
  }

  Future<void> setActive(String trackId) async {
    await _client.put(ApiConstants.myTrackActive(trackId), auth: true);
  }

  Future<void> leave(String trackId) async {
    await _client.delete(ApiConstants.myTrack(trackId), auth: true);
  }
}
