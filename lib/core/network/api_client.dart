import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/api_error.dart';

typedef TokenProvider = String? Function();

typedef TrackIdProvider = String? Function();

/// Returns `true` when a new access token was stored, `false` when the
/// session is definitively invalid. Throws on transient failures (timeout,
/// network) so the caller surfaces the error without ending the session.
typedef TokenRefresher = Future<bool> Function();

class ApiClient {
  ApiClient({
    required this.tokenProvider,
    this.trackIdProvider,
    this.tokenRefresher,
    this.onSessionExpired,
    this.onSessionReplaced,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final TokenProvider tokenProvider;
  final TrackIdProvider? trackIdProvider;
  TokenRefresher? tokenRefresher;
  VoidCallback? onSessionExpired;

  /// Another device signed in. Do not refresh — the session is dead.
  VoidCallback? onSessionReplaced;
  final http.Client _http;

  Future<bool>? _refreshInFlight;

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
  }) {
    return _request('POST', path, body: body, headers: headers, auth: auth);
  }

  Future<Map<String, dynamic>?> put(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) {
    return _request('PUT', path, body: body, auth: auth);
  }

  Future<Map<String, dynamic>?> patch(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) {
    return _request('PATCH', path, body: body, auth: auth);
  }

  Future<Map<String, dynamic>?> delete(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) {
    return _request(
      'DELETE',
      path,
      query: query,
      headers: headers,
      auth: auth,
    );
  }

  /// When response is a JSON array at the root.
  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? query,
    bool auth = false,
  }) async {
    final uri = _uri(path, query);
    final response = await _raw('GET', uri, auth: auth);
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
    final text = response.body.trim();
    if (text.startsWith('"') && text.endsWith('"')) {
      return jsonDecode(text) as String;
    }
    return text.replaceAll('"', '');
  }

  /// `multipart/form-data` upload of a single file under [field].
  Future<Map<String, dynamic>?> postMultipart(
    String path, {
    required List<int> bytes,
    required String filename,
    required String contentType,
    String field = 'file',
    bool auth = false,
  }) async {
    final uri = _uri(path);
    final response = await _rawMultipart(
      uri,
      field: field,
      bytes: bytes,
      filename: filename,
      contentType: contentType,
      auth: auth,
    );
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    final decoded = _decodeBody(response);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const ApiException(message: 'Gözlənilən JSON obyekt alınmadı');
  }

  Future<http.Response> _rawMultipart(
    Uri uri, {
    required String field,
    required List<int> bytes,
    required String filename,
    required String contentType,
    bool auth = false,
    bool isRetry = false,
  }) async {
    const method = 'POST';
    final request = http.MultipartRequest(method, uri)
      ..headers['Accept'] = 'application/json'
      ..files.add(http.MultipartFile.fromBytes(
        field,
        bytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      ));

    if (auth) {
      final token = tokenProvider();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      _applyContextHeaders(request.headers);
    }

    _logRequest(
      method,
      uri,
      request.headers,
      '[multipart $field: $filename, $contentType, ${bytes.length} bytes]',
    );

    try {
      final streamed =
          await _http.send(request).timeout(ApiConstants.uploadTimeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(ApiConstants.uploadTimeout);

      _logResponse(method, uri, response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      if (auth &&
          !isRetry &&
          response.statusCode == 401 &&
          _isSessionReplaced(response)) {
        onSessionReplaced?.call();
        throw _mapError(response);
      }

      if (auth && !isRetry && response.statusCode == 401) {
        final refreshed = await _refreshTokens();
        if (refreshed) {
          return _rawMultipart(
            uri,
            field: field,
            bytes: bytes,
            filename: filename,
            contentType: contentType,
            auth: auth,
            isRetry: true,
          );
        }
        onSessionExpired?.call();
      }

      throw _mapError(response);
    } on TimeoutException {
      _logError(method, uri, 'TIMEOUT');
      throw const ApiException(
        message: 'Bağlantı vaxtı bitdi. Yenidən cəhd edin.',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException catch (e) {
      _logError(method, uri, e.message);
      throw ApiException(message: e.message);
    } catch (e) {
      _logError(method, uri, e.toString());
      throw const ApiException(
        message: 'Şəbəkə xətası. İnterneti yoxlayın.',
      );
    }
  }

  /// Raw response bytes (file downloads).
  Future<Uint8List> getBytes(String path, {bool auth = false}) async {
    final response = await _raw(
      'GET',
      _uri(path),
      headers: const {'Accept': '*/*'},
      auth: auth,
    );
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final uri = _uri(path, query);
    final response = await _raw(
      method,
      uri,
      body: body,
      headers: headers,
      auth: auth,
    );

    if (response.statusCode == 204 || response.body.isEmpty) {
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
    bool isRetry = false,
  }) async {
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      ...?headers,
    };

    if (auth) {
      final token = tokenProvider();
      if (token != null && token.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $token';
      }
      _applyContextHeaders(requestHeaders);
    }

    final encoded = body == null ? null : jsonEncode(body);
    _logRequest(method, uri, requestHeaders, encoded);

    try {
      late http.Response response;

      switch (method) {
        case 'GET':
          response = await _http
              .get(uri, headers: requestHeaders)
              .timeout(ApiConstants.receiveTimeout);
        case 'POST':
          response = await _http
              .post(uri, headers: requestHeaders, body: encoded)
              .timeout(ApiConstants.receiveTimeout);
        case 'PUT':
          response = await _http
              .put(uri, headers: requestHeaders, body: encoded)
              .timeout(ApiConstants.receiveTimeout);
        case 'PATCH':
          response = await _http
              .patch(uri, headers: requestHeaders, body: encoded)
              .timeout(ApiConstants.receiveTimeout);
        case 'DELETE':
          response = await _http
              .delete(uri, headers: requestHeaders)
              .timeout(ApiConstants.receiveTimeout);
        default:
          throw ApiException(message: 'Unsupported HTTP method: $method');
      }

      _logResponse(method, uri, response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      if (auth &&
          !isRetry &&
          response.statusCode == 401 &&
          !_isRefreshRequest(uri) &&
          _isSessionReplaced(response)) {
        onSessionReplaced?.call();
        throw _mapError(response);
      }

      if (auth &&
          !isRetry &&
          response.statusCode == 401 &&
          !_isRefreshRequest(uri)) {
        final refreshed = await _refreshTokens();
        if (refreshed) {
          return _raw(
            method,
            uri,
            body: body,
            headers: headers,
            auth: auth,
            isRetry: true,
          );
        }
        onSessionExpired?.call();
      }

      throw _mapError(response);
    } on TimeoutException {
      _logError(method, uri, 'TIMEOUT');
      throw const ApiException(
        message: 'Bağlantı vaxtı bitdi. Yenidən cəhd edin.',
      );
    } on ApiException {
      rethrow;
    } on http.ClientException catch (e) {
      _logError(method, uri, e.message);
      throw ApiException(message: e.message);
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

  void _applyContextHeaders(Map<String, String> headers) {
    final trackId = trackIdProvider?.call();
    if (trackId != null && trackId.isNotEmpty) {
      headers.putIfAbsent('X-Track-Id', () => trackId);
    }
  }

  bool _isSessionReplaced(http.Response response) {
    if (response.body.isEmpty) return false;
    try {
      final decoded = jsonDecode(response.body);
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
    return Uri.parse('${ApiConstants.baseUrl}$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  dynamic _decodeBody(http.Response response) {
    if (response.body.isEmpty) return null;
    return jsonDecode(response.body);
  }

  ApiException _mapError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final error = ApiError.fromJson(decoded);
        final status = error.status != 0 ? error.status : response.statusCode;
        final code = decoded['code']?.toString();
        return ApiException(
          message: _isInternalMessage(status, error.message)
              ? _serverErrorMessage
              : error.message,
          status: status,
          code: code == null || code.isEmpty ? null : code,
        );
      }
    } catch (_) {}

    return ApiException(
      message: response.statusCode >= 500
          ? _serverErrorMessage
          : 'Xəta (${response.statusCode})',
      status: response.statusCode,
    );
  }

  static const _serverErrorMessage =
      'Serverdə xəta baş verdi. Bir az sonra yenidən cəhd edin.';

  /// Backend 500s may carry raw Spring/Java text that must not reach the UI.
  bool _isInternalMessage(int status, String message) {
    if (message.trim().isEmpty) return true;
    if (status >= 500) return true;
    return message.contains('org.springframework') ||
        message.contains('Exception') ||
        message.contains('com.hazirol.');
  }

  void _logRequest(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
  ) {
    if (!kDebugMode) return;
    debugPrint('┌── API REQUEST ──────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ headers: ${_redactHeaders(headers)}');
    debugPrint('│ body: ${body ?? '(empty)'}');
    debugPrint('└─────────────────────────────────────────────');
  }

  void _logResponse(String method, Uri uri, http.Response response) {
    if (!kDebugMode) return;
    debugPrint('┌── API RESPONSE ─────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ status: ${response.statusCode}');
    debugPrint('│ body: ${_describeBody(response)}');
    debugPrint('└─────────────────────────────────────────────');
  }

  void _logError(String method, Uri uri, String message) {
    if (!kDebugMode) return;
    debugPrint('┌── API ERROR ────────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ error: $message');
    debugPrint('└─────────────────────────────────────────────');
  }

  Map<String, String> _redactHeaders(Map<String, String> headers) {
    final copy = Map<String, String>.from(headers);
    final auth = copy['Authorization'];
    if (auth != null && auth.startsWith('Bearer ')) {
      final token = auth.substring(7);
      if (token.length <= 12) {
        copy['Authorization'] = 'Bearer ***';
      } else {
        copy['Authorization'] =
            'Bearer ${token.substring(0, 6)}…${token.substring(token.length - 4)}';
      }
    }
    final refresh = copy['Refresh-Token'];
    if (refresh != null && refresh.isNotEmpty) {
      copy['Refresh-Token'] = refresh.length <= 12
          ? '***'
          : '${refresh.substring(0, 6)}…${refresh.substring(refresh.length - 4)}';
    }
    return copy;
  }

  String _describeBody(http.Response response) {
    final type = response.headers['content-type'] ?? '';
    final isText = type.isEmpty ||
        type.contains('json') ||
        type.startsWith('text/') ||
        type.contains('xml');
    if (isText) return _truncate(response.body);
    return '[binary $type, ${response.bodyBytes.length} bytes]';
  }

  String _truncate(String body, {int max = 4000}) {
    if (body.isEmpty) return '(empty)';
    if (body.length <= max) return body;
    return '${body.substring(0, max)}… (+${body.length - max} chars)';
  }
}
