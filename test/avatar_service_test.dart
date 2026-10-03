import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/services/avatar_service.dart';

void main() {
  group('AvatarService', () {
    test('reads expiry from presigned MinIO URL', () {
      final expiry = AvatarService.presignedExpiry(
        'https://minio.example/bucket/a.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256'
        '&X-Amz-Date=20260928T101500Z&X-Amz-Expires=600&X-Amz-Signature=abc',
      );
      expect(
        expiry,
        DateTime.utc(2026, 9, 28, 10, 25).subtract(const Duration(seconds: 30)),
      );
    });

    test('returns null expiry for plain URLs', () {
      expect(
          AvatarService.presignedExpiry('https://cdn.example/a.jpg'), isNull);
    });

    test('rejects cluster-internal and plain-http presigned URLs', () {
      expect(
        AvatarService.isPubliclyReachable(
          'http://minio.platform.svc.cluster.local:9000/app-files/a.jpg?X-Amz-Expires=3600',
        ),
        isFalse,
      );
      expect(
        AvatarService.isPubliclyReachable(
          'https://minio.platform.svc.cluster.local/a.jpg',
        ),
        isFalse,
      );
      expect(
          AvatarService.isPubliclyReachable('https://10.0.0.5/a.jpg'), isFalse);
      expect(AvatarService.isPubliclyReachable('https://minio/a.jpg'), isFalse);
      expect(
        AvatarService.isPubliclyReachable('https://s3.hazirol.az/a.jpg'),
        isTrue,
      );
    });

    test('maps file extensions to allowed image types', () {
      expect(AvatarService.contentTypeFor('a.PNG'), 'image/png');
      expect(AvatarService.contentTypeFor('a.webp'), 'image/webp');
      expect(AvatarService.contentTypeFor('a.jpg'), 'image/jpeg');
      expect(AvatarService.contentTypeFor('image_picker_123'), 'image/jpeg');
    });
  });
}
