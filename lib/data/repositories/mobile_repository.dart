import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/data/models/json_read.dart';
import 'package:hazirol_mobile/data/models/mobile_models.dart';

class MobileRepository {
  MobileRepository(this._client);

  final ApiClient _client;

  Future<MobileHome> getHome() async {
    final json = await _client.get(ApiConstants.mobileHome, auth: true);
    return json == null ? const MobileHome() : MobileHome.fromJson(json);
  }

  /// [placement]: HOME_TOP | HOME_FEED | RESULT | PAYWALL
  Future<List<AppBanner>> getBanners(String placement) async {
    final list = await _client.getList(
      ApiConstants.mobileBanners,
      auth: true,
      query: {'placement': placement},
    );
    return jList(list, AppBanner.fromJson);
  }
}
