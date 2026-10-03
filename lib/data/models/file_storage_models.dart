import 'package:hazirol_mobile/data/models/json_read.dart';

/// `UploadFileResponseDto`.
class UploadedFile {
  final String fileId;
  final String? fileName;
  final String? filePath;
  final int fileSize;
  final String? fileType;

  const UploadedFile({
    required this.fileId,
    this.fileName,
    this.filePath,
    this.fileSize = 0,
    this.fileType,
  });

  factory UploadedFile.fromJson(Map<String, dynamic> json) => UploadedFile(
        fileId: jStr(json['fileId']) ?? '',
        fileName: jStr(json['fileName']),
        filePath: jStr(json['filePath']),
        fileSize: jInt(json['fileSize']),
        fileType: jStr(json['fileType']),
      );
}

/// `FileUrlResponseDto` — presigned, time-limited link.
class FileUrl {
  final String fileId;
  final String url;

  const FileUrl({required this.fileId, required this.url});

  factory FileUrl.fromJson(Map<String, dynamic> json) => FileUrl(
        fileId: jStr(json['fileId']) ?? '',
        url: jStr(json['url']) ?? '',
      );
}
