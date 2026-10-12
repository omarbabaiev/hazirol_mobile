import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiClient', () {
    test('sends bearer token on auth requests', () async {
      late http.Request captured;
      final client = ApiClient(
        tokenProvider: () => 'access-1',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('{"ok":true}', 200);
        }),
      );

      await client.get('/api/v1/catalog/subjects', auth: true);

      expect(captured.headers['Authorization'], 'Bearer access-1');
      expect(captured.headers.containsKey('X-Device-Id'), isFalse);
    });

    test('sends X-Track-Id when an active track is stored', () async {
      late http.Request captured;
      final client = ApiClient(
        tokenProvider: () => 'access-1',
        trackIdProvider: () => 'track-1',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('{"ok":true}', 200);
        }),
      );

      await client.get('/api/v1/mobile/home', auth: true);

      expect(captured.headers['X-Track-Id'], 'track-1');
    });

    test('SESSION_REPLACED logs out without refresh', () async {
      var refreshCalls = 0;
      var replaced = false;
      final client = ApiClient(
        tokenProvider: () => 'access-1',
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({
                'status': 401,
                'message': 'Signed in on another device',
                'code': 'SESSION_REPLACED',
              }),
              401,
            )),
      );
      client.tokenRefresher = () async {
        refreshCalls++;
        return true;
      };
      client.onSessionReplaced = () => replaced = true;

      await expectLater(
        client.get('/api/v1/mobile/home', auth: true),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isSessionReplaced, 'replaced', isTrue),
        ),
      );
      expect(refreshCalls, 0);
      expect(replaced, isTrue);
    });

    test('public requests carry no auth header', () async {
      late http.Request captured;
      final client = ApiClient(
        tokenProvider: () => 'access-1',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('[]', 200);
        }),
      );

      await client.getList('/api/v1/public/support/faqs');

      expect(captured.headers.containsKey('Authorization'), isFalse);
    });

    test('401 refreshes once and retries with the new token', () async {
      var token = 'expired';
      var refreshCalls = 0;
      final seenTokens = <String?>[];
      final client = ApiClient(
        tokenProvider: () => token,
        httpClient: MockClient((request) async {
          seenTokens.add(request.headers['Authorization']);
          if (request.headers['Authorization'] == 'Bearer expired') {
            return http.Response('', 401);
          }
          return http.Response('{"value":1}', 200);
        }),
      );
      client.tokenRefresher = () async {
        refreshCalls++;
        token = 'fresh';
        return true;
      };

      final result = await client.get('/api/v1/mobile/home', auth: true);

      expect(result, {'value': 1});
      expect(refreshCalls, 1);
      expect(seenTokens, ['Bearer expired', 'Bearer fresh']);
    });

    test('concurrent 401s share a single refresh', () async {
      var token = 'expired';
      var refreshCalls = 0;
      final client = ApiClient(
        tokenProvider: () => token,
        httpClient: MockClient((request) async {
          if (request.headers['Authorization'] == 'Bearer expired') {
            return http.Response('', 401);
          }
          return http.Response('{}', 200);
        }),
      );
      client.tokenRefresher = () async {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        token = 'fresh';
        return true;
      };

      await Future.wait([
        client.get('/a', auth: true),
        client.get('/b', auth: true),
        client.get('/c', auth: true),
      ]);

      expect(refreshCalls, 1);
    });

    test('failed refresh expires the session and throws 401', () async {
      var expired = false;
      final client = ApiClient(
        tokenProvider: () => 'expired',
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({'status': 401, 'message': 'Unauthorized'}),
              401,
            )),
      );
      client.tokenRefresher = () async => false;
      client.onSessionExpired = () => expired = true;

      await expectLater(
        client.get('/api/v1/mobile/home', auth: true),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
      );
      expect(expired, isTrue);
    });

    test('transient refresh failure keeps the session', () async {
      var expired = false;
      final client = ApiClient(
        tokenProvider: () => 'expired',
        httpClient: MockClient((_) async => http.Response('', 401)),
      );
      client.tokenRefresher = () async =>
          throw const ApiException(message: 'Bağlantı vaxtı bitdi.');
      client.onSessionExpired = () => expired = true;

      await expectLater(
        client.get('/api/v1/mobile/home', auth: true),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', null)),
      );
      expect(expired, isFalse);
    });

    test('maps backend ApiError body to ApiException', () async {
      final client = ApiClient(
        tokenProvider: () => 't',
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({'status': 409, 'message': 'Limit dolub'}),
              409,
            )),
      );

      await expectLater(
        client.post('/api/v1/billing/purchases', auth: true, body: {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 409)
              .having((e) => e.message, 'message', 'Limit dolub'),
        ),
      );
    });

    test('hides raw backend 500 messages', () async {
      final client = ApiClient(
        tokenProvider: () => null,
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({
                'status': 500,
                'message': 'An error occurred: Validation failed for argument '
                    '[0] in public org.springframework.http.ResponseEntity',
              }),
              500,
            )),
      );

      await expectLater(
        client.post('/api/v1/auth/refresh', body: {}),
        throwsA(
          isA<ApiException>().having((e) => e.status, 'status', 500).having(
              (e) => e.message, 'message', isNot(contains('springframework'))),
        ),
      );
    });

    test('postMultipart sends file field with bearer token', () async {
      late http.Request captured;
      final client = ApiClient(
        tokenProvider: () => 'access-1',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response('{"fileId":"f-1"}', 200);
        }),
      );

      final result = await client.postMultipart(
        '/api/v1/file-storage/image/upload',
        bytes: [1, 2, 3],
        filename: 'photo.jpg',
        contentType: 'image/jpeg',
        auth: true,
      );

      expect(result, {'fileId': 'f-1'});
      expect(captured.method, 'POST');
      expect(captured.headers['Authorization'], 'Bearer access-1');
      expect(captured.headers['content-type'],
          startsWith('multipart/form-data; boundary='));
      final body = latin1.decode(captured.bodyBytes);
      expect(body, contains('name="file"; filename="photo.jpg"'));
      expect(body, contains('content-type: image/jpeg'));
    });

    test('postMultipart refreshes on 401 and resends the file', () async {
      var token = 'expired';
      final bodies = <int>[];
      final client = ApiClient(
        tokenProvider: () => token,
        httpClient: MockClient((request) async {
          bodies.add(request.bodyBytes.length);
          if (request.headers['Authorization'] == 'Bearer expired') {
            return http.Response('', 401);
          }
          return http.Response('{"fileId":"f-2"}', 200);
        }),
      );
      client.tokenRefresher = () async {
        token = 'fresh';
        return true;
      };

      final result = await client.postMultipart(
        '/api/v1/file-storage/image/upload',
        bytes: List.filled(10, 7),
        filename: 'a.png',
        contentType: 'image/png',
        auth: true,
      );

      expect(result, {'fileId': 'f-2'});
      expect(bodies, hasLength(2));
      expect(bodies.first, bodies.last);
    });

    test('getList returns empty list on empty body', () async {
      final client = ApiClient(
        tokenProvider: () => null,
        httpClient: MockClient((_) async => http.Response('', 200)),
      );
      expect(await client.getList('/x'), isEmpty);
    });
  });
}
