import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';

/// Generates a random RFC-4122 v4 UUID suitable for `Idempotency-Key` headers.
String newIdempotencyKey() {
  final rng = math.Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  return '${bytes.sublist(0, 4).map(hex).join()}-'
      '${bytes.sublist(4, 6).map(hex).join()}-'
      '${bytes.sublist(6, 8).map(hex).join()}-'
      '${bytes.sublist(8, 10).map(hex).join()}-'
      '${bytes.sublist(10, 16).map(hex).join()}';
}

typedef TokenProvider = String? Function();
typedef TrackIdProvider = String? Function();
typedef DeviceIdProvider = String? Function();

/// Prepares/refreshes auth credentials before an authenticated request if needed.
typedef TokenPreparer = Future<void> Function();

/// Returns `true` when a new access token was stored, `false` when the
/// session is definitively invalid. Throws on transient failures so the caller
/// surfaces the error without ending the session.
typedef TokenRefresher = Future<bool> Function();

class ApiClient {
  ApiClient({
    required this.tokenProvider,
    this.trackIdProvider,
    this.deviceIdProvider,
    this.tokenPreparer,
    this.tokenRefresher,
    this.onSessionExpired,
    this.onSessionReplaced,
    this.onAccountBlocked,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _headerControlChars = RegExp(r'[\r\n\t\x00-\x1f\x7f]');

  final TokenProvider tokenProvider;
  final TrackIdProvider? trackIdProvider;
  final DeviceIdProvider? deviceIdProvider;
  TokenPreparer? tokenPreparer;
  TokenRefresher? tokenRefresher;
  VoidCallback? onSessionExpired;
  VoidCallback? onSessionReplaced;
  void Function(ApiException error)? onAccountBlocked;
  final http.Client _http;

  Future<bool>? _refreshInFlight;
  Duration _clockSkew = Duration.zero;

  /// Approximate offset `deviceNow - serverNow` learned from HTTP `Date` headers.
  Duration get clockSkew => _clockSkew;

  Future<Map<String, dynamic>?> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) {
    return _request(
      'GET',
      path,
      query: query,
      headers: headers,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>?> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
    Duration? timeout,
  }) {
    return _request(
      'POST',
      path,
      body: body,
      headers: headers,
      auth: auth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>?> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
  }) {
    return _request('PUT', path, body: body, headers: headers, auth: auth);
  }

  Future<Map<String, dynamic>?> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
  }) {
    return _request('PATCH', path, body: body, headers: headers, auth: auth);
  }

  Future<Map<String, dynamic>?> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
    Duration? timeout,
  }) {
    return _request(
      'DELETE',
      path,
      body: body,
      query: query,
      headers: headers,
      auth: auth,
      timeout: timeout,
    );
  }

  /// Uploads a binary file as `multipart/form-data` and decodes the JSON object.
  Future<Map<String, dynamic>?> postMultipart(
    String path, {
    required String fieldName,
    required Uint8List bytes,
    required String filename,
    required MediaType contentType,
    Map<String, String>? headers,
    bool auth = true,
    Duration? timeout,
  }) async {
    final uri = _uri(path);
    final effectiveTimeout = timeout ?? ApiConstants.uploadTimeout;
    final response = await _sendWithAuthRetry(
      'POST',
      uri,
      headers: headers,
      auth: auth,
      send: (requestHeaders) async {
        final req = http.MultipartRequest('POST', uri)
          ..headers.addAll(requestHeaders)
          ..files.add(
            http.MultipartFile.fromBytes(
              fieldName,
              bytes,
              filename: filename,
              contentType: contentType,
            ),
          );
        final streamed = await _http.send(req).timeout(effectiveTimeout);
        return http.Response.fromStream(streamed).timeout(effectiveTimeout);
      },
    );
    return _decodeJsonMap(response);
  }

  /// When response is a JSON array at the root.
  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final uri = _uri(path, query);
    final response = await _raw('GET', uri, headers: headers, auth: auth);
    final decoded = _decodeBody(response);
    if (decoded == null) return const [];
    if (decoded is List) return decoded;
    throw const ApiException(message: 'Gözlənilən siyahı cavabı alınmadı');
  }

  /// POST request whose response is a JSON array at the root.
  Future<List<dynamic>> postList(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final uri = _uri(path, query);
    final response =
        await _raw('POST', uri, body: body, headers: headers, auth: auth);
    final decoded = _decodeBody(response);
    if (decoded == null) return const [];
    if (decoded is List) return decoded;
    throw const ApiException(message: 'Gözlənilən siyahı cavabı alınmadı');
  }

  /// When response is a raw JSON string (e.g. OTP status).
  Future<String> postRawString(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    final uri = _uri(path);
    final response = await _raw(
      'POST',
      uri,
      body: body,
      auth: auth,
    );
    final text = utf8.decode(response.bodyBytes).trim();
    if (text.startsWith('"') && text.endsWith('"')) {
      return jsonDecode(text) as String;
    }
    return text.replaceAll('"', '');
  }

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
    Duration? timeout,
  }) async {
    final uri = _uri(path, query);
    final response = await _raw(
      method,
      uri,
      body: body,
      headers: headers,
      auth: auth,
      timeout: timeout,
    );

    return _decodeJsonMap(response);
  }

  Map<String, dynamic>? _decodeJsonMap(http.Response response) {
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      return null;
    }

    final decoded = _decodeBody(response);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const ApiException(message: 'Gözlənilən JSON obyekt alınmadı');
  }

  Future<http.Response> _raw(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
    Duration? timeout,
  }) {
    final effectiveTimeout = timeout ?? ApiConstants.receiveTimeout;
    final encoded = body == null ? null : jsonEncode(body);
    return _sendWithAuthRetry(
      method,
      uri,
      headers: {
        if (body != null) 'Content-Type': 'application/json',
        ...?headers,
      },
      auth: auth,
      send: (requestHeaders) async {
        switch (method) {
          case 'GET':
            return _http
                .get(uri, headers: requestHeaders)
                .timeout(effectiveTimeout);
          case 'POST':
            return _http
                .post(uri, headers: requestHeaders, body: encoded)
                .timeout(effectiveTimeout);
          case 'PUT':
            return _http
                .put(uri, headers: requestHeaders, body: encoded)
                .timeout(effectiveTimeout);
          case 'PATCH':
            return _http
                .patch(uri, headers: requestHeaders, body: encoded)
                .timeout(effectiveTimeout);
          case 'DELETE':
            return _http
                .delete(uri, headers: requestHeaders, body: encoded)
                .timeout(effectiveTimeout);
          default:
            throw ApiException(message: 'Unsupported HTTP method: $method');
        }
      },
    );
  }

  Future<http.Response> _sendWithAuthRetry(
    String method,
    Uri uri, {
    required Future<http.Response> Function(Map<String, String> headers) send,
    Map<String, String>? headers,
    bool auth = false,
    bool retriedWithNewerToken = false,
    bool hasRefreshed = false,
  }) async {
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      ...?headers,
    };
    _applyDeviceHeader(requestHeaders);

    String? sentToken;
    if (auth) {
      if (!retriedWithNewerToken &&
          !hasRefreshed &&
          !_isRefreshRequest(uri) &&
          tokenPreparer != null) {
        await tokenPreparer!();
      }
      sentToken = tokenProvider();
      if (sentToken != null && sentToken.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $sentToken';
      }
      _applyTrackHeader(requestHeaders);
    }

    _logRequest(method, uri, requestHeaders, null);

    try {
      final response = await send(requestHeaders);

      _logResponse(method, uri, response);
      _updateClockSkew(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      if (auth &&
          response.statusCode == 401 &&
          !_isRefreshRequest(uri) &&
          _isSessionReplaced(response)) {
        if (_isCurrentToken(sentToken)) {
          onSessionReplaced?.call();
        }
        throw _mapError(response);
      }

      if (auth && response.statusCode == 403 && !_isRefreshRequest(uri)) {
        final mapped = _mapError(response);
        if (mapped.isAccountBlocked && _isCurrentToken(sentToken)) {
          onAccountBlocked?.call(mapped);
        }
        throw mapped;
      }

      if (auth && response.statusCode == 401 && !_isRefreshRequest(uri)) {
        if (!retriedWithNewerToken) {
          final latestToken = tokenProvider();
          if (latestToken != null &&
              latestToken.isNotEmpty &&
              latestToken != sentToken) {
            return _sendWithAuthRetry(
              method,
              uri,
              send: send,
              headers: headers,
              auth: auth,
              retriedWithNewerToken: true,
              hasRefreshed: hasRefreshed,
            );
          }
        }

        if (!hasRefreshed) {
          final refreshed = await _refreshTokens();
          if (refreshed) {
            return _sendWithAuthRetry(
              method,
              uri,
              send: send,
              headers: headers,
              auth: auth,
              retriedWithNewerToken: true,
              hasRefreshed: true,
            );
          }
        }
        if (_isCurrentToken(sentToken)) {
          onSessionExpired?.call();
        }
      }

      throw _mapError(response);
    } on TimeoutException {
      _logError(method, uri, 'TIMEOUT');
      throw const ApiException.connection(
        message: 'Bağlantı vaxtı bitdi. Yenidən cəhd edin.',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException catch (e) {
      _logError(method, uri, e.message);
      throw const ApiException.connection(
        message: 'Şəbəkə xətası. İnterneti yoxlayın.',
      );
    } catch (e) {
      _logError(method, uri, e.toString());
      throw const ApiException(
        message: 'Şəbəkə xətası. İnterneti yoxlayın.',
      );
    }
  }

  Future<bool> _refreshTokens() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;

    final refresher = tokenRefresher;
    if (refresher == null) return Future.value(false);

    final future = refresher();
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  bool _isCurrentToken(String? sentToken) {
    final latest = tokenProvider();
    if (sentToken == null || sentToken.isEmpty) {
      return latest == null || latest.isEmpty;
    }
    return latest == sentToken;
  }

  void _applyDeviceHeader(Map<String, String> headers) {
    final raw = deviceIdProvider?.call();
    if (raw == null) return;
    final deviceId = raw.trim();
    if (deviceId.isNotEmpty &&
        deviceId.length <= 128 &&
        !_headerControlChars.hasMatch(deviceId)) {
      headers.putIfAbsent('X-Device-Id', () => deviceId);
    }
  }

  void _applyTrackHeader(Map<String, String> headers) {
    final trackId = trackIdProvider?.call();
    if (trackId != null && _uuidRegex.hasMatch(trackId)) {
      headers.putIfAbsent('X-Track-Id', () => trackId);
    }
  }

  bool _isSessionReplaced(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map && decoded['code']?.toString() == 'SESSION_REPLACED';
    } catch (_) {
      return false;
    }
  }

  bool _isRefreshRequest(Uri uri) {
    return uri.path.endsWith(ApiConstants.refresh) ||
        uri.path.contains('/auth/refresh');
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    var base = ApiConstants.baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$normalizedPath').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw const ApiException(
        message: 'Təhlükəsiz olmayan ünvan rədd edildi.',
      );
    }
    if (kReleaseMode && uri.scheme.toLowerCase() != 'https') {
      throw const ApiException(
        message: 'Təhlükəsiz olmayan bağlantı rədd edildi.',
      );
    }
    return uri;
  }

  dynamic _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  ApiException _mapError(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final error = ApiError.fromJson(decoded);
        final status = error.status != 0 ? error.status : response.statusCode;
        return ApiException(
          message: _isInternalMessage(status, error.message)
              ? _fallbackMessageForStatus(status)
              : error.message,
          status: status,
          code: error.code,
          paywall: error.paywall,
        );
      }
    } catch (_) {}

    return ApiException(
      message: _fallbackMessageForStatus(response.statusCode),
      status: response.statusCode,
    );
  }

  static const _serverErrorMessage =
      'Serverdə xəta baş verdi. Bir az sonra yenidən cəhd edin.';

  String _fallbackMessageForStatus(int status) {
    return switch (status) {
      402 => 'Bu xüsusiyyət mövcud planınıza daxil deyil.',
      403 => 'Bu əməliyyata icazəniz yoxdur.',
      429 => 'Çox tez sorğu göndərildi. Bir az gözləyib yenidən cəhd edin.',
      503 => 'Xidmət müvəqqəti əlçatan deyil. Bir az sonra yenidən cəhd edin.',
      _ when status >= 500 => _serverErrorMessage,
      _ => 'Xəta ($status)',
    };
  }

  bool _isInternalMessage(int status, String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return true;
    if (status >= 500) return true;
    final lower = trimmed.toLowerCase();
    return lower.contains('org.springframework') ||
        lower.contains('com.hazirol.') ||
        lower.contains('java.') ||
        lower.contains('jakarta.') ||
        lower.contains('hibernate') ||
        lower.contains('sql') ||
        trimmed.contains('Exception');
  }

  void _updateClockSkew(http.Response response) {
    final raw = response.headers['date'];
    if (raw == null || raw.isEmpty) return;
    final parsed = _parseHttpDate(raw);
    if (parsed != null) {
      _clockSkew = DateTime.now().toUtc().difference(parsed);
    }
  }

  static DateTime? _parseHttpDate(String raw) {
    // Handles IMF-fixdate / RFC 1123: "Mon, 14 Dec 2026 16:30:00 GMT"
    final match = RegExp(
      r'^[A-Za-z]{3},\s+(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})\s+GMT$',
    ).firstMatch(raw.trim());
    if (match == null) return null;
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final month = months[match.group(2)!.toLowerCase()];
    if (month == null) return null;
    return DateTime.utc(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
  }

  void _logRequest(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
  ) {
    if (!kDebugMode) return;
    debugPrint(
      'API $method ${_redactUri(uri)} headers=${_redactHeaders(headers)}',
    );
  }

  void _logResponse(String method, Uri uri, http.Response response) {
    if (!kDebugMode) return;
    debugPrint('API $method ${_redactUri(uri)} -> ${response.statusCode}');
  }

  void _logError(String method, Uri uri, String message) {
    if (!kDebugMode) return;
    debugPrint('API ERR $method ${_redactUri(uri)} -> $message');
  }

  Uri _redactUri(Uri uri) {
    if (uri.queryParameters.isEmpty) return uri;
    const sensitiveParams = {
      'token',
      'refreshtoken',
      'code',
      'otp',
      'password',
      'secret',
    };
    var changed = false;
    final redacted = <String, String>{};
    for (final entry in uri.queryParameters.entries) {
      if (sensitiveParams.contains(entry.key.toLowerCase())) {
        redacted[entry.key] = '***';
        changed = true;
      } else {
        redacted[entry.key] = entry.value;
      }
    }
    return changed ? uri.replace(queryParameters: redacted) : uri;
  }

  Map<String, String> _redactHeaders(Map<String, String> headers) {
    final copy = <String, String>{};
    for (final entry in headers.entries) {
      final lower = entry.key.toLowerCase();
      if (lower == 'authorization' ||
          lower == 'refresh-token' ||
          lower == 'cookie' ||
          lower == 'set-cookie' ||
          lower == 'x-api-key' ||
          lower == 'x-auth-token' ||
          lower == 'x-access-token' ||
          lower == 'x-device-id') {
        copy[entry.key] = '***';
      } else {
        copy[entry.key] = entry.value;
      }
    }
    return copy;
  }
}
