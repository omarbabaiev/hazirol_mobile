import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:hazirol_mobile/core/constants/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/api_error.dart';

typedef TokenProvider = String? Function();

class ApiClient {
  ApiClient({
    http.Client? client,
    this.tokenProvider,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final TokenProvider? tokenProvider;

  Future<Map<String, dynamic>?> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final response = await _send(
      method: 'POST',
      path: path,
      body: body,
      headers: headers,
      auth: auth,
    );
    return _decodeMap(response);
  }

  Future<Map<String, dynamic>?> getJson(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final response = await _send(
      method: 'GET',
      path: path,
      query: query,
      headers: headers,
      auth: auth,
    );
    return _decodeMap(response);
  }

  Future<String?> postRaw(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final response = await _send(
      method: 'POST',
      path: path,
      body: body,
      headers: headers,
      auth: auth,
    );
    final trimmed = response.body.trim();
    if (trimmed.isEmpty) return null;
    // Enum string responses may be quoted JSON or plain text.
    if (trimmed.startsWith('"') && trimmed.endsWith('"')) {
      return jsonDecode(trimmed) as String;
    }
    return trimmed.replaceAll('"', '');
  }

  Future<void> postEmpty(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    await _send(
      method: 'POST',
      path: path,
      body: body,
      headers: headers,
      auth: auth,
    );
  }

  Future<http.Response> _send({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path').replace(
      queryParameters: query,
    );

    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      ...?headers,
    };

    if (auth) {
      final token = tokenProvider?.call();
      if (token != null && token.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $token';
      }
    }

    _logRequest(
      method: method,
      uri: uri,
      headers: requestHeaders,
      body: body,
    );

    try {
      late final http.Response response;
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: requestHeaders)
              .timeout(ApiConstants.receiveTimeout);
        case 'POST':
          response = await _client
              .post(
                uri,
                headers: requestHeaders,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(ApiConstants.receiveTimeout);
        default:
          throw ApiException(message: 'Unsupported HTTP method: $method');
      }

      _logResponse(method: method, uri: uri, response: response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }

      throw _mapError(response);
    } on TimeoutException catch (e) {
      _logError(method: method, uri: uri, error: e);
      throw const ApiException(message: 'Bağlantı vaxtı bitdi. Yenidən cəhd edin.');
    } on ApiException catch (e) {
      _logError(method: method, uri: uri, error: e);
      rethrow;
    } on http.ClientException catch (e) {
      _logError(method: method, uri: uri, error: e);
      throw ApiException(message: e.message);
    } catch (e) {
      _logError(method: method, uri: uri, error: e);
      throw const ApiException(message: 'Şəbəkə xətası. İnterneti yoxlayın.');
    }
  }

  void _logRequest({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) {
    if (!kDebugMode) return;

    debugPrint('┌── API REQUEST ──────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ Headers: ${_prettyJson(headers)}');
    if (body != null) {
      debugPrint('│ Body: ${_prettyJson(body)}');
    }
    debugPrint('└─────────────────────────────────────────────');
  }

  void _logResponse({
    required String method,
    required Uri uri,
    required http.Response response,
  }) {
    if (!kDebugMode) return;

    final body = response.body.trim();
    debugPrint('┌── API RESPONSE ─────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ Status: ${response.statusCode}');
    debugPrint('│ Body: ${body.isEmpty ? '<empty>' : body}');
    debugPrint('└─────────────────────────────────────────────');
  }

  void _logError({
    required String method,
    required Uri uri,
    required Object error,
  }) {
    if (!kDebugMode) return;

    debugPrint('┌── API ERROR ────────────────────────────────');
    debugPrint('│ $method $uri');
    debugPrint('│ Error: $error');
    debugPrint('└─────────────────────────────────────────────');
  }

  String _prettyJson(Object value) {
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  ApiException _mapError(http.Response response) {
    final body = response.body.trim();
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final error = ApiError.fromJson(decoded);
          return ApiException(
            statusCode: error.status ?? response.statusCode,
            message: error.message,
          );
        }
      } catch (_) {
        // Fall through to status-based message.
      }
    }

    return ApiException(
      statusCode: response.statusCode,
      message: _fallbackMessage(response.statusCode),
    );
  }

  String _fallbackMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Yanlış sorğu';
      case 401:
        return 'Giriş məlumatları yanlışdır';
      case 403:
        return 'İcazə yoxdur';
      case 404:
        return 'Tapılmadı';
      case 409:
        return 'Bu məlumat artıq mövcuddur';
      case 500:
        return 'Server xətası. Bir az sonra yenidən cəhd edin.';
      default:
        return 'Xəta baş verdi ($statusCode)';
    }
  }

  Map<String, dynamic>? _decodeMap(http.Response response) {
    final body = response.body.trim();
    if (body.isEmpty) return null;
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    return null;
  }

  void dispose() => _client.close();
}
