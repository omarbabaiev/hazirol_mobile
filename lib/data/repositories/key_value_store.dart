import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';

/// Abstraction over lightweight key-value persistence.
///
/// Using an interface allows production to persist sensitive auth state in
/// platform-encrypted storage while automated tests run against
/// [MemoryKeyValueStore] with zero disk side effects.
abstract class KeyValueStore {
  T? read<T>(String key);
  Future<void> write(String key, dynamic value);
  Future<void> remove(String key);
}

class GetStorageKeyValueStore implements KeyValueStore {
  GetStorageKeyValueStore([GetStorage? storage])
      : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  @override
  T? read<T>(String key) => _storage.read<T>(key);

  @override
  Future<void> write(String key, dynamic value) => _storage.write(key, value);

  @override
  Future<void> remove(String key) => _storage.remove(key);
}

/// Encrypts auth secrets & session identity keys in iOS Keychain / Android
/// Keystore via [FlutterSecureStorage] while storing non-sensitive UI/pref
/// entries in [GetStorage]. Automatically migrates legacy plaintext tokens.
class SecureHybridKeyValueStore implements KeyValueStore {
  SecureHybridKeyValueStore({
    GetStorage? storage,
    FlutterSecureStorage? secureStorage,
  })  : _storage = storage ?? GetStorage(),
        _secure = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const Set<String> sensitiveKeys = {
    'api_access_token',
    'api_refresh_token',
    'api_active_track_id',
    'api_user_profile',
    'api_device_id',
    'api_fcm_token',
    'api_pending_otp',
  };

  final GetStorage _storage;
  final FlutterSecureStorage _secure;
  final Map<String, dynamic> _secureCache = <String, dynamic>{};

  Future<void> init() async {
    for (final key in sensitiveKeys) {
      try {
        final rawSecure = await _secure.read(key: key);
        if (rawSecure != null) {
          _secureCache[key] = _decodeSecureValue(rawSecure);
        }
      } catch (_) {}

      // One-time migration: move any legacy plaintext values into encrypted
      // storage and erase the plaintext copies from GetStorage.
      final legacy = _storage.read<dynamic>(key);
      if (legacy != null) {
        _secureCache.putIfAbsent(key, () => legacy);
        try {
          if (await _secure.read(key: key) == null) {
            await _secure.write(key: key, value: _encodeSecureValue(legacy));
          }
          await _storage.remove(key);
        } catch (_) {}
      }
    }
  }

  @override
  T? read<T>(String key) {
    if (sensitiveKeys.contains(key)) {
      final value = _secureCache[key];
      return value is T ? value : null;
    }
    return _storage.read<T>(key);
  }

  @override
  Future<void> write(String key, dynamic value) async {
    if (!sensitiveKeys.contains(key)) {
      await _storage.write(key, value);
      return;
    }
    if (value == null) {
      await remove(key);
      return;
    }
    _secureCache[key] = value;
    try {
      await _secure.write(key: key, value: _encodeSecureValue(value));
    } catch (_) {}
  }

  @override
  Future<void> remove(String key) async {
    if (!sensitiveKeys.contains(key)) {
      await _storage.remove(key);
      return;
    }
    _secureCache.remove(key);
    try {
      await _secure.delete(key: key);
    } catch (_) {}
    await _storage.remove(key);
  }

  String _encodeSecureValue(dynamic value) {
    if (value is String) return 'str:$value';
    return 'json:${jsonEncode(value)}';
  }

  dynamic _decodeSecureValue(String raw) {
    if (raw.startsWith('str:')) return raw.substring(4);
    if (raw.startsWith('json:')) {
      try {
        return jsonDecode(raw.substring(5));
      } catch (_) {
        return null;
      }
    }
    return raw;
  }
}

class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, dynamic> _data = <String, dynamic>{};

  @override
  T? read<T>(String key) {
    final value = _data[key];
    return value is T ? value : null;
  }

  @override
  Future<void> write(String key, dynamic value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}
