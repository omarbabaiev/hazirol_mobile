import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hazirol_mobile/core/constants/storage_keys.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/models/support_models.dart';
import 'package:hazirol_mobile/data/repositories/support_repository.dart';
import 'package:hazirol_mobile/services/auth_service.dart';
import 'package:hazirol_mobile/services/storage_service.dart';

enum DeviceRegistration { ok, limitReached, failed }

/// Install id (`X-Device-Id`) and backend device registration.
class DeviceService extends GetxService {
  DeviceService(this._storage);

  final StorageService _storage;

  final devices = Rxn<UserDevices>();
  final isLoading = false.obs;

  /// Set when registration hit the device limit; home prompts removal.
  bool limitReached = false;

  SupportRepository get _repo => Get.find<SupportRepository>();
  AuthService get _auth => Get.find<AuthService>();

  late final String deviceId = _loadOrCreateId();

  String _loadOrCreateId() {
    final saved = _storage.read<String>(StorageKeys.deviceId);
    if (saved != null && saved.isNotEmpty) return saved;
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    _storage.write(StorageKeys.deviceId, id);
    return id;
  }

  String? get platform {
    if (kIsWeb) return 'WEB';
    if (Platform.isIOS) return 'IOS';
    if (Platform.isAndroid) return 'ANDROID';
    return null;
  }

  String get deviceName {
    if (kIsWeb) return 'Web';
    final os = Platform.isIOS
        ? 'iOS'
        : Platform.isAndroid
            ? 'Android'
            : Platform.operatingSystem;
    final version = Platform.operatingSystemVersion;
    final name = '$os $version'.trim();
    return name.length > 200 ? name.substring(0, 200) : name;
  }

  /// Called after login and on app open.
  Future<DeviceRegistration> register() async {
    if (!_auth.hasAccount) return DeviceRegistration.failed;
    try {
      devices.value = await _repo.registerDevice(
        deviceId: deviceId,
        platform: platform,
        name: deviceName,
      );
      limitReached = false;
      return DeviceRegistration.ok;
    } on ApiException catch (e) {
      if (e.status == 409) {
        limitReached = true;
        return DeviceRegistration.limitReached;
      }
      return DeviceRegistration.failed;
    } catch (_) {
      return DeviceRegistration.failed;
    }
  }

  Future<void> load() async {
    if (!_auth.hasAccount) return;
    isLoading.value = true;
    try {
      devices.value = await _repo.getDevices(currentDeviceId: deviceId);
    } finally {
      isLoading.value = false;
    }
  }

  /// Throws [ApiException] (429 when monthly removals are used up).
  Future<void> remove(UserDevice device) async {
    devices.value = await _repo.removeDevice(
      device.id,
      currentDeviceId: deviceId,
    );
  }

  void clear() {
    devices.value = null;
    limitReached = false;
  }
}
