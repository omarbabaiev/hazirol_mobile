import 'package:get/get.dart';
import 'package:hazirol_mobile/app/routes/app_routes.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/data/models/catalog_models.dart';
import 'package:hazirol_mobile/data/repositories/catalog_repository.dart';
import 'package:hazirol_mobile/data/repositories/track_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

/// Exam directions (`/catalog/tracks`, `/users/me/tracks`).
class TrackService extends GetxService {
  TrackService(this._storage, this._auth, this._tracks, this._catalog);

  final StorageService _storage;
  final AuthService _auth;
  final TrackRepository _tracks;
  final CatalogRepository _catalog;

  final enrollments = <TrackEnrollment>[].obs;
  final catalog = <CatalogTrack>[].obs;

  /// True after a successful `GET /users/me/tracks`.
  final loaded = false.obs;

  TrackEnrollment? get active {
    for (final item in enrollments) {
      if (item.active) return item;
    }
    return null;
  }

  bool get needsSelection =>
      _auth.hasAccount && loaded.value && enrollments.isEmpty;

  List<CatalogTrack> get availableToAdd {
    final owned = enrollments.map((e) => e.trackId).toSet();
    return catalog.where((t) => !owned.contains(t.id)).toList();
  }

  /// Account users always pick a track (Netflix-style); guests go home.
  static void openNext() {
    final tracks = Get.find<TrackService>();
    if (tracks._auth.hasAccount) {
      Get.offAllNamed(AppRoutes.trackSelect);
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  Future<void> refresh() async {
    if (!_auth.hasAccount) return;
    final list = await _tracks.mine();
    enrollments.assignAll(list);
    loaded.value = true;
    await _persistActive();
  }

  Future<void> loadCatalog() async {
    if (!_auth.hasAccount) return;
    final list = await _catalog.getTracks();
    catalog.assignAll(list);
  }

  Future<void> enroll(String trackId) async {
    await _tracks.enroll(trackId);
    await refresh();
  }

  Future<void> setActive(String trackId) async {
    if (active?.trackId == trackId) return;
    await _tracks.setActive(trackId);
    await refresh();
  }

  Future<void> leave(String trackId) async {
    await _tracks.leave(trackId);
    await refresh();
  }

  void clear() {
    enrollments.clear();
    catalog.clear();
    loaded.value = false;
    _storage.remove(StorageKeys.activeTrackId);
  }

  Future<void> _persistActive() async {
    final id = active?.trackId;
    if (id == null || id.isEmpty) {
      await _storage.remove(StorageKeys.activeTrackId);
      return;
    }
    await _storage.write(StorageKeys.activeTrackId, id);
  }
}
