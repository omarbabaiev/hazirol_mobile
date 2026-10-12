import 'dart:typed_data';

import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/file_storage_models.dart';

class FileStorageRepository {
  FileStorageRepository(this._client);

  final ApiClient _client;

  /// Allowed: image/jpeg, image/png, image/webp, image/svg+xml.
  Future<UploadedFile> uploadImage({
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    final json = await _client.postMultipart(
      ApiConstants.fileImageUpload,
      bytes: bytes,
      filename: filename,
      contentType: contentType,
      auth: true,
    );
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    final file = UploadedFile.fromJson(json);
    if (file.fileId.isEmpty) {
      throw const ApiException(message: 'Fayl yüklənmədi');
    }
    return file;
  }

  Future<FileUrl> getUrl(String fileId) async {
    final json = await _client.get(ApiConstants.fileUrl(fileId), auth: true);
    if (json == null) {
      throw const ApiException(message: 'Boş cavab alındı');
    }
    return FileUrl.fromJson(json);
  }

  /// Streams the file through the backend (no presigned storage host).
  Future<Uint8List> download(String fileId) =>
      _client.getBytes(ApiConstants.fileDownload(fileId), auth: true);

  Future<void> delete(String fileId) async {
    await _client.delete(ApiConstants.fileDelete(fileId), auth: true);
  }
}
