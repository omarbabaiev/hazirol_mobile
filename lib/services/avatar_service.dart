import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/repositories/file_storage_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';

/// Profile photo upload and `fileId` → presigned URL resolution.
class AvatarService extends GetxService {
  AvatarService(this._auth, this._files);

  final AuthService _auth;
  final FileStorageRepository _files;

  static const _defaultTtl = Duration(minutes: 5);
  static const _expirySafety = Duration(seconds: 30);

  final _urls = <String, ({String url, DateTime expiresAt})>{};
  final _bytes = <String, Uint8List>{};
  final _inFlight = <String, Future<ImageProvider?>>{};

  /// After a local delete, ignore this id if leaderboard still echoes it.
  String? _suppressedPhotoFileId;

  /// Bumped whenever the signed-in user's photo id changes.
  final myPhotoVersion = 0.obs;

  String? get myPhotoFileId {
    myPhotoVersion.value;
    return _auth.profilePhotoFileId;
  }

  /// Adopts a photo id reported by the backend (e.g. leaderboard entry).
  Future<void> rememberMyPhoto(String? fileId) async {
    if (fileId == null || fileId.isEmpty) return;
    if (fileId == _suppressedPhotoFileId) return;
    if (fileId == _auth.profilePhotoFileId) return;
    _suppressedPhotoFileId = null;
    await _auth.saveProfilePhotoFileId(fileId);
    myPhotoVersion.value++;
  }

  /// Uploads the image and sets it as the user's profile photo.
  Future<String> uploadProfilePhoto({
    required List<int> bytes,
    required String filename,
  }) async {
    final uploaded = await _files.uploadImage(
      bytes: bytes,
      filename: filename,
      contentType: contentTypeFor(filename),
    );
    _suppressedPhotoFileId = null;
    await _auth.updateProfile(profilePhotoFileId: uploaded.fileId);
    _bytes[uploaded.fileId] = Uint8List.fromList(bytes);
    myPhotoVersion.value++;
    return uploaded.fileId;
  }

  /// Deletes the file in storage and clears the local profile photo id.
  Future<void> removeProfilePhoto() async {
    final fileId = _auth.profilePhotoFileId;
    if (fileId == null || fileId.isEmpty) return;

    try {
      await _files.delete(fileId);
    } on ApiException catch (e) {
      // Already gone — still clear local state.
      if (e.status != 404) rethrow;
    }

    _suppressedPhotoFileId = fileId;
    _urls.remove(fileId);
    _bytes.remove(fileId);
    await _auth.clearProfilePhotoFileId();
    myPhotoVersion.value++;
  }

  /// Image that can be shown right away without a request, if any.
  ImageProvider? cachedImage(String fileId) {
    final bytes = _bytes[fileId];
    if (bytes != null) return MemoryImage(bytes);
    final cached = _urls[fileId];
    if (cached == null) return null;
    if (DateTime.now().isAfter(cached.expiresAt)) {
      _urls.remove(fileId);
      return null;
    }
    return NetworkImage(cached.url);
  }

  /// Uses the presigned URL when the device can reach it; otherwise
  /// downloads the file through the backend (`/file-storage/{id}/download`).
  Future<ImageProvider?> resolveImage(String fileId) {
    final cached = cachedImage(fileId);
    if (cached != null) return Future.value(cached);
    if (!_auth.hasAccount) return Future.value(null);

    return _inFlight[fileId] ??= _load(fileId);
  }

  Future<ImageProvider?> _load(String fileId) async {
    try {
      final url = await _presignedUrl(fileId);
      if (url != null && isPubliclyReachable(url)) {
        _urls[fileId] = (
          url: url,
          expiresAt: presignedExpiry(url) ?? DateTime.now().add(_defaultTtl),
        );
        return NetworkImage(url);
      }
      final bytes = await _files.download(fileId);
      if (bytes.isEmpty) return null;
      _bytes[fileId] = bytes;
      return MemoryImage(bytes);
    } catch (_) {
      return null;
    } finally {
      _inFlight.remove(fileId);
    }
  }

  Future<String?> _presignedUrl(String fileId) async {
    try {
      final result = await _files.getUrl(fileId);
      return result.url.isEmpty ? null : result.url;
    } catch (_) {
      return null;
    }
  }

  void clearCache() {
    _urls.clear();
    _bytes.clear();
    myPhotoVersion.value++;
  }

  /// False for plain http (blocked by iOS ATS) and cluster-internal hosts
  /// such as `minio.platform.svc.cluster.local`.
  static bool isPubliclyReachable(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    if (!host.contains('.')) return false;
    return !(host.endsWith('.local') ||
        host.endsWith('.internal') ||
        host.contains('.svc.') ||
        host == 'localhost' ||
        RegExp(r'^(10|127|192\.168|172\.(1[6-9]|2\d|3[01]))\.').hasMatch(host));
  }

  /// Reads S3/MinIO `X-Amz-Date` + `X-Amz-Expires` from a presigned URL.
  static DateTime? presignedExpiry(String url) {
    final params = Uri.tryParse(url)?.queryParameters;
    if (params == null) return null;
    final seconds = int.tryParse(params['X-Amz-Expires'] ?? '');
    final date = params['X-Amz-Date'];
    if (seconds == null || date == null || date.length != 16) return null;
    final signed = DateTime.tryParse(
      '${date.substring(0, 8)}T${date.substring(9, 15)}Z',
    );
    if (signed == null) return null;
    return signed.add(Duration(seconds: seconds)).subtract(_expirySafety);
  }

  static String contentTypeFor(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'svg' => 'image/svg+xml',
      _ => 'image/jpeg',
    };
  }
}
