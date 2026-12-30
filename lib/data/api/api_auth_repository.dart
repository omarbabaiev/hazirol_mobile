import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/core/network/jwt_claims.dart';
import 'package:hazirol_mobile/data/models/exam_track.dart';
import 'package:hazirol_mobile/data/models/question.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_view.dart';

part 'api_auth_dtos.dart';

typedef GoogleIdTokenFetcher = Future<String?> Function();
typedef AvatarPngRenderer = Future<Uint8List> Function(AvatarStyle style);

class ApiAuthRepository extends ChangeNotifier implements AuthRepository {
  ApiAuthRepository({
    required KeyValueStore store,
    GoogleIdTokenFetcher? googleIdTokenFetcher,
    AvatarPngRenderer? avatarPngRenderer,
    http.Client? httpClient,
    DateTime Function()? now,
    this.syncPostLoginWithServer = true,
  })  : _store = store,
        _googleIdTokenFetcher = googleIdTokenFetcher,
        _avatarPngRenderer = avatarPngRenderer ?? renderAvatarPng,
        _now = now ?? DateTime.now {
    _deviceId = _loadOrCreateDeviceId();
    _client = ApiClient(
      tokenProvider: () => _accessToken,
      trackIdProvider: () => _currentUser?.activeTrackId,
      deviceIdProvider: () => _deviceId,
      tokenPreparer: _prepareAccessToken,
      tokenRefresher: _refreshTokens,
      onSessionExpired: _handleSessionExpired,
      onSessionReplaced: _handleSessionReplaced,
      onAccountBlocked: _handleAccountBlocked,
      httpClient: httpClient,
    );
    _restoreSession();
  }

  static const sessionReplacedMessage =
      'Hesabınıza başqa cihazdan daxil olundu.';
  static const defaultAccountBlockedMessage =
      'Hesabınız müvəqqəti olaraq dayandırılıb. Dəstək ilə əlaqə saxlayın.';
  static const defaultDeviceLimitMessage =
      'Bu hesab başqa cihazda aktivdir. Eyni anda yalnız bir cihazdan istifadə edə bilərsiniz.';
  static const _sessionCheckMinInterval = Duration(seconds: 10);

  static const _defaultLocalTrackId = 'track_mag';
  static const _proactiveRefreshLeeway = Duration(seconds: 45);

  static const _accessTokenKey = 'api_access_token';
  static const _refreshTokenKey = 'api_refresh_token';
  static const _activeTrackKey = 'api_active_track_id';
  static const _userKey = 'api_user_profile';
  static const _localNamesKey = 'api_local_names';
  static const _deviceIdKey = 'api_device_id';
  static const _fcmTokenKey = 'api_fcm_token';
  static const _pendingOtpKey = 'api_pending_otp';
  static const pendingDiagnosticKey = 'pending_onboarding_diagnostic_v1';

  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final KeyValueStore _store;
  final GoogleIdTokenFetcher? _googleIdTokenFetcher;
  final AvatarPngRenderer _avatarPngRenderer;
  final DateTime Function() _now;
  final bool syncPostLoginWithServer;
  late final ApiClient _client;
  late final String _deviceId;
  bool _deviceIdPersisted = false;

  String? _accessToken;
  String? _refreshToken;
  DateTime? _accessTokenExpiresAt;
  bool _expiryUsesServerClock = false;
  bool _pendingTokenPersist = false;
  UserProfile? _currentUser;
  String? _sessionMessage;
  bool _requiresSessionAlert = false;
  _PendingRegistration? _pendingRegistration;
  _PendingLogin? _pendingLogin;
  Future<bool>? _refreshInFlight;
  Future<void>? _sessionCheckInFlight;
  DateTime? _lastSessionCheckAt;
  ({int epoch, Future<void> future})? _pushTokenSync;
  final Map<Future<void>, String> _pushRegistrations = {};
  Completer<void>? _bootstrapCompleter;
  final ChangeNotifier _tokenChanges = ChangeNotifier();
  bool _disposed = false;
  int _sessionEpoch = 0;
  ({int epoch, String track, int xp, String label, int? threshold})? _rank;
  ({int epoch, String track, String tier})? _leagueTier;
  ({String label, int? threshold})? get currentRank {
    final rank = _rank;
    if (rank == null ||
        rank.epoch != _sessionEpoch ||
        rank.track != _currentUser?.activeTrackId ||
        rank.xp != _currentUser?.xpPoints) {
      return null;
    }
    return (label: rank.label, threshold: rank.threshold);
  }

  String? get currentLeagueTier {
    final tier = _leagueTier;
    if (tier == null ||
        tier.epoch != _sessionEpoch ||
        tier.track != _currentUser?.activeTrackId) {
      return null;
    }
    return tier.tier;
  }

  int _preferencesSeq = 0;

  ApiClient get client => _client;
  String? get accessToken => _accessToken;
  bool get hasRefreshToken => _refreshToken?.isNotEmpty == true;
  Listenable get tokenChanges => _tokenChanges;
  String? get cachedFcmToken => _store.read<String>(_fcmTokenKey);

  @override
  void dispose() {
    _disposed = true;
    _tokenChanges.dispose();
    super.dispose();
  }

  void _notifyTokenChanged() {
    if (!_disposed) {
      _tokenChanges.notifyListeners();
    }
  }

  DateTime nowUtc() => _now().toUtc();

  DateTime _referenceNow() => _expiryUsesServerClock
      ? _now().toUtc().subtract(_client.clockSkew)
      : _now().toUtc();

  void _setTokenExpiry(String accessToken, {int? expiresInSeconds}) {
    if (expiresInSeconds != null && expiresInSeconds > 0) {
      _accessTokenExpiresAt =
          _now().toUtc().add(Duration(seconds: expiresInSeconds));
      _expiryUsesServerClock = false;
      return;
    }
    _accessTokenExpiresAt = JwtClaims.tryParse(accessToken)?.expiresAt?.toUtc();
    _expiryUsesServerClock = true;
  }

  /// Whether the current access token is missing or within the proactive
  /// refresh window before expiry.
  bool get isAccessTokenExpiringSoon {
    final token = _accessToken;
    if (token == null || token.isEmpty) return true;
    final exp = _accessTokenExpiresAt;
    if (exp == null) return false;
    return !exp.isAfter(_referenceNow().add(_proactiveRefreshLeeway));
  }

  bool get _isAccessTokenAlreadyExpired {
    final token = _accessToken;
    if (token == null || token.isEmpty) return true;
    final exp = _accessTokenExpiresAt;
    if (exp == null) return false;
    return !exp.isAfter(_referenceNow());
  }

  /// UTC timestamp when the current access token should be proactively refreshed.
  DateTime? get nextProactiveRefreshAt {
    final exp = _accessTokenExpiresAt;
    if (!hasRefreshToken || exp == null) return null;
    final target = exp.subtract(_proactiveRefreshLeeway);
    return _expiryUsesServerClock ? target.add(_client.clockSkew) : target;
  }

  @override
  bool get supportsAppleSignIn => false;

  Future<void> waitUntilBootstrapped() =>
      _bootstrapCompleter?.future ?? Future.value();

  @override
  Listenable get changes => this;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  bool get isAuthenticated =>
      _currentUser != null &&
      (_refreshToken?.isNotEmpty == true || _accessToken?.isNotEmpty == true);

  @override
  String? get demoOtpHint => null;

  @override
  String? takeSessionMessage() {
    final msg = _sessionMessage;
    _sessionMessage = null;
    return msg;
  }

  /// One-shot flag indicating whether the last session termination was a
  /// security enforcement event (e.g. second device login, device limit, or
  /// account block) that warrants a blocking modal alert.
  bool takeSessionAlertFlag() {
    final flag = _requiresSessionAlert;
    _requiresSessionAlert = false;
    return flag;
  }

  String _loadOrCreateDeviceId() {
    final existing = _store.read<String>(_deviceIdKey);
    if (existing != null &&
        existing.isNotEmpty &&
        existing.length <= 128 &&
        _uuidRegex.hasMatch(existing)) {
      _deviceIdPersisted = true;
      return existing;
    }
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final generated = '${bytes.sublist(0, 4).map(hex).join()}-'
        '${bytes.sublist(4, 6).map(hex).join()}-'
        '${bytes.sublist(6, 8).map(hex).join()}-'
        '${bytes.sublist(8, 10).map(hex).join()}-'
        '${bytes.sublist(10, 16).map(hex).join()}';
    _deviceIdPersisted = false;
    unawaited(_persistDeviceId(generated));
    return generated;
  }

  Future<void> _persistDeviceId([String? id]) async {
    final value = id ?? _deviceId;
    try {
      await _store.write(_deviceIdKey, value);
      _deviceIdPersisted = true;
    } catch (e) {
      logIgnoredError('api_auth_repository.persist_device_id', e);
    }
  }

  Future<void> _ensureDeviceIdPersisted() async {
    if (_deviceIdPersisted) return;
    await _persistDeviceId();
  }

  void _restoreSession() {
    _accessToken = _store.read<String>(_accessTokenKey);
    _refreshToken = _store.read<String>(_refreshTokenKey);
    if ((_accessToken == null || _accessToken!.isEmpty) &&
        (_refreshToken == null || _refreshToken!.isEmpty)) {
      return;
    }
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      _setTokenExpiry(_accessToken!);
    }

    final savedUserRaw = _store.read<Map<dynamic, dynamic>>(_userKey);
    if (savedUserRaw != null) {
      var restored =
          UserProfile.fromJson(Map<String, dynamic>.from(savedUserRaw));
      if (!syncPostLoginWithServer) {
        final localTrack = _resolveLocalTrackId(restored.activeTrackId);
        restored =
            _applySavedPrefs(restored).copyWith(activeTrackId: localTrack);
      }
      _currentUser = restored;
    } else if (_accessToken != null && _accessToken!.isNotEmpty) {
      _currentUser = _buildUserFromClaims(
        accessToken: _accessToken!,
        provider: AuthProviderType.email,
        activeTrackId: syncPostLoginWithServer
            ? (_store.read<String>(_activeTrackKey) ?? '')
            : _resolveLocalTrackId(_store.read<String>(_activeTrackKey)),
      );
    }

    if (_currentUser != null ||
        (_refreshToken != null && _refreshToken!.isNotEmpty)) {
      _bootstrapCompleter = Completer<void>();
      unawaited(_bootstrapSession());
    }
  }

  void _completeBootstrap() {
    final c = _bootstrapCompleter;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  Future<void> _bootstrapSession() async {
    final epoch = _sessionEpoch;
    try {
      if (_accessToken == null ||
          _accessToken!.isEmpty ||
          _accessTokenExpiresAt == null ||
          isAccessTokenExpiringSoon) {
        final refreshed = await _refreshTokens();
        if (epoch != _sessionEpoch) return;
        if (!refreshed) {
          await _clearLocalSession();
          return;
        }
        if (_currentUser == null &&
            _accessToken != null &&
            _accessToken!.isNotEmpty) {
          _currentUser = _buildUserFromClaims(
            accessToken: _accessToken!,
            provider: AuthProviderType.email,
            activeTrackId: _store.read<String>(_activeTrackKey) ?? '',
          );
          await _store.write(_userKey, _currentUser!.toJson());
          if (epoch != _sessionEpoch) return;
          notifyListeners();
        }
      }
      if (epoch != _sessionEpoch) return;
      if (!syncPostLoginWithServer) {
        if (_currentUser != null) {
          final resolvedLocal =
              _resolveLocalTrackId(_currentUser!.activeTrackId);
          if (_currentUser!.activeTrackId != resolvedLocal) {
            await _store.write(_activeTrackKey, resolvedLocal);
            _currentUser = _currentUser!.copyWith(activeTrackId: resolvedLocal);
            await _store.write(_userKey, _currentUser!.toJson());
            notifyListeners();
          }
        }
        _completeBootstrap();
        return;
      }
      final resolvedTrack = await _syncTracks();
      if (epoch == _sessionEpoch &&
          resolvedTrack != null &&
          _currentUser != null &&
          _currentUser!.activeTrackId != resolvedTrack) {
        await _store.write(_activeTrackKey, resolvedTrack);
        _currentUser = _currentUser!.copyWith(activeTrackId: resolvedTrack);
        await _store.write(_userKey, _currentUser!.toJson());
        notifyListeners();
      }
      _completeBootstrap();
      if (epoch != _sessionEpoch) return;
      await _registerDevice();
      if (epoch != _sessionEpoch) return;
      await fetchMe(epoch: epoch);
      if (epoch != _sessionEpoch) return;
      await fetchOnboarding(epoch: epoch);
      if (epoch != _sessionEpoch) return;
      await _syncGamificationSnapshot(epoch: epoch);
      if (epoch != _sessionEpoch) return;
      unawaited(_pullNotificationPreferences(epoch: epoch));
      unawaited(syncPushToken());
    } catch (_) {
      // Transient network issues must not drop an active session on startup.
    } finally {
      _completeBootstrap();
    }
  }

  /// Ensures a valid access token is ready when a refresh token is available.
  ///
  /// Refreshes proactively before expiry (or waits on an active refresh) without
  /// throwing on transient network errors. Returns `true` when an access token
  /// is ready to use, `false` when the session is unauthenticated or expired.
  Future<bool> ensureValidAccessToken() async {
    if (!isAuthenticated) return false;
    await _flushPendingTokenWrites();
    final existing = _refreshInFlight;
    if (existing != null) {
      try {
        return await existing;
      } catch (_) {
        return _accessToken != null &&
            _accessToken!.isNotEmpty &&
            !_isAccessTokenAlreadyExpired;
      }
    }
    if (!hasRefreshToken) {
      return _accessToken != null && _accessToken!.isNotEmpty;
    }
    if (!isAccessTokenExpiringSoon) return true;
    try {
      final ok = await _refreshTokens();
      if (!ok && isAuthenticated) {
        _handleSessionExpired();
      }
      return ok;
    } catch (_) {
      return _accessToken != null &&
          _accessToken!.isNotEmpty &&
          !_isAccessTokenAlreadyExpired;
    }
  }

  Future<void> _prepareAccessToken() async {
    if (!isAuthenticated) return;
    await _flushPendingTokenWrites();
    final epoch = _sessionEpoch;
    final existing = _refreshInFlight;
    if (existing != null) {
      try {
        final ok = await existing;
        if (epoch != _sessionEpoch) {
          if (isAuthenticated) return;
          throw _expiredSessionException();
        }
        if (!ok) {
          if (isAuthenticated) _handleSessionExpired();
          throw _expiredSessionException();
        }
        return;
      } on ApiException {
        if (epoch != _sessionEpoch && isAuthenticated) return;
        if (!_isAccessTokenAlreadyExpired) return;
        rethrow;
      }
    }

    if (!hasRefreshToken || !isAccessTokenExpiringSoon) return;

    try {
      final refreshed = await _refreshTokens();
      if (epoch != _sessionEpoch) {
        if (isAuthenticated) return;
        throw _expiredSessionException();
      }
      if (!refreshed) {
        if (isAuthenticated) _handleSessionExpired();
        throw _expiredSessionException();
      }
    } on ApiException {
      if (epoch != _sessionEpoch && isAuthenticated) return;
      if (!_isAccessTokenAlreadyExpired) return;
      rethrow;
    }
  }

  ApiException _expiredSessionException() {
    if (_sessionMessage == sessionReplacedMessage) {
      return const ApiException(
        status: 401,
        code: 'SESSION_REPLACED',
        message: sessionReplacedMessage,
      );
    }
    return const ApiException(
      status: 401,
      message: 'Sessiya bitdi. Yenidən daxil olun.',
    );
  }

  Future<bool> _refreshTokens() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;

    final future = _performRefreshTokens(_sessionEpoch);
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<bool> _performRefreshTokens(int epoch) async {
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final json = await _client.post(
        ApiConstants.refresh,
        body: {'refreshToken': refresh},
      );
      if (epoch != _sessionEpoch || json == null) return false;
      final nextAccess =
          jStr(json['accessToken']) ?? jStr(json['access_token']);
      final nextRefresh =
          jStr(json['refreshToken']) ?? jStr(json['refresh_token']) ?? refresh;
      if (nextAccess == null || nextAccess.isEmpty) return false;
      if (epoch != _sessionEpoch) return false;

      _accessToken = nextAccess;
      _refreshToken = nextRefresh;
      _setTokenExpiry(
        nextAccess,
        expiresInSeconds: jIntOrNull(json['expiresIn']),
      );
      await _persistTokens(
        epoch: epoch,
        accessToken: nextAccess,
        refreshToken: nextRefresh,
      );
      if (epoch != _sessionEpoch) return false;
      _notifyTokenChanged();
      return true;
    } on ApiException catch (e) {
      if (epoch != _sessionEpoch) return false;
      if (e.isSessionReplaced) {
        _handleSessionReplaced();
        return false;
      }
      if (e.status == 400 || e.status == 401 || e.status == 403) {
        return false;
      }
      rethrow;
    }
  }

  Future<void> _persistTokens({
    required int epoch,
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await _store.write(_accessTokenKey, accessToken);
      if (epoch != _sessionEpoch) {
        if (!isAuthenticated) {
          await _store.remove(_accessTokenKey);
        }
        return;
      }
      await _store.write(_refreshTokenKey, refreshToken);
      if (epoch != _sessionEpoch) {
        if (!isAuthenticated) {
          await _store.remove(_accessTokenKey);
          await _store.remove(_refreshTokenKey);
        }
        return;
      }
      _pendingTokenPersist = false;
    } catch (_) {
      if (epoch == _sessionEpoch) {
        _pendingTokenPersist = true;
      }
    }
  }

  Future<void> _flushPendingTokenWrites() async {
    if (!_pendingTokenPersist || !isAuthenticated) return;
    final access = _accessToken;
    final refresh = _refreshToken;
    if (access == null || access.isEmpty) return;
    await _persistTokens(
      epoch: _sessionEpoch,
      accessToken: access,
      refreshToken: refresh ?? '',
    );
  }

  void _handleSessionExpired() {
    if (!isAuthenticated || _sessionMessage != null) return;
    _sessionMessage = 'Sessiya bitdi. Yenidən daxil olun.';
    _requiresSessionAlert = false;
    unawaited(_clearLocalSession());
  }

  void _handleSessionReplaced() {
    if (!isAuthenticated && _sessionMessage == sessionReplacedMessage) {
      return;
    }
    if (_currentUser == null && _accessToken == null && _refreshToken == null) {
      return;
    }
    _sessionMessage = sessionReplacedMessage;
    _requiresSessionAlert = true;
    unawaited(_clearLocalSession());
  }

  void _handleAccountBlocked(ApiException error) {
    final msg = error.message.trim().isNotEmpty &&
            error.message != 'Bu əməliyyata icazəniz yoxdur.' &&
            !error.message.startsWith('Xəta (')
        ? error.message
        : defaultAccountBlockedMessage;
    if (!isAuthenticated && _sessionMessage == msg) return;
    _sessionMessage = msg;
    _requiresSessionAlert = true;
    unawaited(_clearLocalSession());
  }

  String _deviceLimitMessage(ApiException error) {
    final raw = error.message.trim();
    if (raw.isNotEmpty && !raw.startsWith('Xəta (')) return raw;
    return defaultDeviceLimitMessage;
  }

  void _handleDeviceLimitReached(
    ApiException error, {
    bool requiresAlert = true,
  }) {
    final msg = _deviceLimitMessage(error);
    _sessionMessage = msg;
    _requiresSessionAlert = requiresAlert;
    unawaited(_revokeCurrentTokensBestEffort());
    unawaited(_clearLocalSession());
  }

  Future<void> _revokeCurrentTokensBestEffort() async {
    final access = _accessToken;
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) return;
    try {
      await _client.post(
        ApiConstants.logout,
        headers: {
          if (access != null && access.isNotEmpty)
            'Authorization': 'Bearer $access',
          'X-Device-Id': _deviceId,
          'Refresh-Token': refresh,
        },
        auth: false,
        timeout: const Duration(seconds: 5),
      );
    } catch (_) {}
  }

  @override
  Future<String?> registerWithEmail({
    required String name,
    required String surname,
    required String email,
    required String password,
    required String trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();
    final trimmedSurname = surname.trim();
    final username = _generateUsername(normalizedEmail);

    try {
      await _client.post(
        ApiConstants.register,
        body: {
          'name': trimmedName,
          'surname': trimmedSurname,
          'username': username,
          'email': normalizedEmail,
          'password': password,
          'rePassword': password,
          'profilePhotoFileId': null,
        },
      );

      _pendingRegistration = _PendingRegistration(
        name: trimmedName,
        surname: trimmedSurname,
        email: normalizedEmail,
        password: password,
        trackId: trackId,
        diagnosticScorePercent: diagnosticScorePercent,
        dailyGoalQuestions: dailyGoalQuestions ?? 10,
        experienceLevel: experienceLevel ?? ExperienceLevel.beginner,
        initialXp: initialXp ?? 0,
        remindersEnabled: remindersEnabled ?? false,
      );
      await _store.write(_pendingOtpKey, {
        'email': normalizedEmail,
        'trackId': trackId,
        'dailyGoalQuestions': dailyGoalQuestions ?? 10,
        'diagnosticScorePercent': diagnosticScorePercent,
        'experienceLevel': (experienceLevel ?? ExperienceLevel.beginner).name,
        'initialXp': initialXp ?? 0,
        'remindersEnabled': remindersEnabled ?? false,
      });
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Qeydiyyat zamanı xəta baş verdi. Yenidən cəhd edin.';
    }
  }

  @override
  Future<bool> verifyOtp({
    required String email,
    required String code,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final status = await _client.postRawString(
      ApiConstants.checkOtp,
      body: {'email': normalizedEmail, 'otp': code.trim()},
    );

    switch (status.toUpperCase()) {
      case 'VERIFIED':
        break;
      case 'INVALID':
        return false;
      case 'REJECTED':
        throw const ApiException(
          message: 'Təsdiq cəhdi limiti dolub. Yeni kod göndərin.',
        );
      default:
        return false;
    }

    final pending = _pendingRegistration;
    if (pending != null && pending.email == normalizedEmail) {
      final err = await _loginWithCredentials(
        login: normalizedEmail,
        password: pending.password,
        provider: AuthProviderType.email,
        preferredTrackId: pending.trackId,
        applyPreferredToExisting: true,
        fallbackName: pending.name,
        fallbackSurname: pending.surname,
        onboardingPrefs: _OnboardingPrefs(
          dailyGoalQuestions: pending.dailyGoalQuestions,
          diagnosticScorePercent: pending.diagnosticScorePercent,
          experienceLevel: pending.experienceLevel,
          initialXp: pending.initialXp,
          remindersEnabled: pending.remindersEnabled,
        ),
      );
      if (err != null) {
        throw ApiException(message: err);
      }
      _pendingRegistration = null;
      await _store.remove(_pendingOtpKey);
      return true;
    }

    final pendingLogin = _pendingLogin;
    if (pendingLogin != null && pendingLogin.email == normalizedEmail) {
      final err = await _loginWithCredentials(
        login: normalizedEmail,
        password: pendingLogin.password,
        provider: AuthProviderType.email,
      );
      if (err != null) {
        throw ApiException(message: err);
      }
      _pendingLogin = null;
      await _store.remove(_pendingOtpKey);
      return true;
    }

    throw OtpVerifiedLoginRequiredException(email: normalizedEmail);
  }

  @override
  Future<void> resendOtp(String email) async {
    await _client.post(
      ApiConstants.resendOtp,
      body: {'email': email.trim().toLowerCase()},
    );
  }

  @override
  Future<String?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    final loginValue = trimmed.contains('@') ? trimmed.toLowerCase() : trimmed;
    return _loginWithCredentials(
      login: loginValue,
      password: password,
      provider: AuthProviderType.email,
    );
  }

  Future<String?> _loginWithCredentials({
    required String login,
    required String password,
    required AuthProviderType provider,
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
    String? fallbackName,
    String? fallbackSurname,
    _OnboardingPrefs? onboardingPrefs,
  }) async {
    try {
      final json = await _client.post(
        ApiConstants.login,
        body: {'login': login, 'password': password},
      );
      if (json == null) return 'Serverdən cavab alınmadı.';

      final status = jStr(json['status'])?.toUpperCase() ?? 'ACTIVE';
      final isVerified = jBool(json['isVerified'], true);

      if (status == 'DELETED_BY_USER') {
        return 'Bu hesab silinib.';
      }

      if (!isVerified) {
        final otpTarget = login.contains('@') ? login : '';
        if (otpTarget.isNotEmpty) {
          _pendingLogin = _PendingLogin(email: otpTarget, password: password);
          try {
            await resendOtp(otpTarget);
          } catch (_) {}
          throw UnverifiedAccountException(email: otpTarget);
        }
        return 'Hesabınız hələ təsdiqlənməyib. Zəhmət olmasa e-poçt ünvanınızla daxil olub OTP kodu təsdiqləyin.';
      }

      if (status != 'ACTIVE') {
        return 'Hesab aktiv deyil.';
      }

      final accessToken =
          jStr(json['accessToken']) ?? jStr(json['access_token']) ?? '';
      final refreshToken =
          jStr(json['refreshToken']) ?? jStr(json['refresh_token']) ?? '';
      final expiresInSeconds = jIntOrNull(json['expiresIn']);
      if (accessToken.isEmpty) {
        return 'Giriş tokeni alınmadı.';
      }

      final storedPending = _readPendingOtpFor(login);
      final resolvedTrackPref = preferredTrackId ?? storedPending?.trackId;
      final resolvedPrefs =
          onboardingPrefs ?? storedPending?.toOnboardingPrefs();

      await _completeLogin(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresInSeconds: expiresInSeconds,
        provider: provider,
        fallbackEmail: login.contains('@') ? login : '',
        fallbackName: fallbackName,
        fallbackSurname: fallbackSurname,
        preferredTrackId: resolvedTrackPref,
        applyPreferredToExisting:
            applyPreferredToExisting || storedPending != null,
        registeredAt:
            storedPending != null || _pendingRegistration?.email == login
                ? DateTime.now()
                : null,
        onboardingPrefs: resolvedPrefs,
      );
      return null;
    } on UnverifiedAccountException {
      rethrow;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Giriş zamanı xəta baş verdi. İnternet bağlantısını yoxlayın.';
    }
  }

  @override
  Future<void> signInWithGoogle({
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) async {
    final idToken = await _fetchGoogleIdToken();
    if (idToken == null || idToken.isEmpty) {
      return;
    }

    final json = await _client.post(
      ApiConstants.googleMobile,
      body: {'idToken': idToken},
    );
    if (json == null) {
      throw const ApiException(message: 'Google girişi tamamlanmadı.');
    }

    final status = jStr(json['status'])?.toUpperCase() ?? 'ACTIVE';
    if (status == 'DELETED_BY_USER') {
      throw const ApiException(message: 'Bu hesab silinib.');
    }
    if (status != 'ACTIVE') {
      throw const ApiException(message: 'Hesab aktiv deyil.');
    }

    final accessToken =
        jStr(json['accessToken']) ?? jStr(json['access_token']) ?? '';
    final refreshToken =
        jStr(json['refreshToken']) ?? jStr(json['refresh_token']) ?? '';
    final expiresInSeconds = jIntOrNull(json['expiresIn']);
    if (accessToken.isEmpty) {
      throw const ApiException(message: 'Giriş tokeni alınmadı.');
    }

    await _completeLogin(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresInSeconds: expiresInSeconds,
      provider: AuthProviderType.google,
      preferredTrackId: trackId,
      applyPreferredToExisting: false,
      onboardingPrefs: (dailyGoalQuestions != null ||
              diagnosticScorePercent != null ||
              experienceLevel != null ||
              initialXp != null ||
              remindersEnabled != null)
          ? _OnboardingPrefs(
              dailyGoalQuestions: dailyGoalQuestions ?? 10,
              diagnosticScorePercent: diagnosticScorePercent,
              experienceLevel: experienceLevel ?? ExperienceLevel.beginner,
              initialXp: initialXp ?? 0,
              remindersEnabled: remindersEnabled ?? false,
            )
          : null,
    );
  }

  Future<String?> _fetchGoogleIdToken() async {
    final fetcher = _googleIdTokenFetcher;
    if (fetcher != null) {
      return fetcher();
    }

    try {
      final iosClientId = ApiConstants.googleIosClientId;
      final google = GoogleSignIn(
        scopes: const ['email', 'profile', 'openid'],
        serverClientId: kIsWeb ? null : ApiConstants.googleServerClientId,
        clientId: !kIsWeb && Platform.isIOS && iosClientId.isNotEmpty
            ? iosClientId
            : null,
      );

      try {
        await google.signOut();
      } catch (_) {}

      final account = await google.signIn();
      if (account == null) return null;

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          message: 'Google ID token alınmadı. Yenidən cəhd edin.',
        );
      }
      return idToken;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'Google girişi baş tutmadı. Yenidən cəhd edin.',
      );
    }
  }

  /// Exchanges a native Apple `identityToken` for a backend session via
  /// `POST /api/v1/auth/apple/mobile`.
  Future<void> signInWithAppleToken({
    required String identityToken,
    String? authorizationCode,
    String? givenName,
    String? familyName,
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) async {
    final token = identityToken.trim();
    if (token.isEmpty) {
      throw const ApiException(message: 'Apple tokeni boşdur.');
    }
    final json = await _client.post(
      ApiConstants.appleMobile,
      body: {
        'identityToken': token,
        if (authorizationCode != null && authorizationCode.trim().isNotEmpty)
          'authorizationCode': authorizationCode.trim(),
        if ((givenName != null && givenName.trim().isNotEmpty) ||
            (familyName != null && familyName.trim().isNotEmpty))
          'fullName': {
            if (givenName != null && givenName.trim().isNotEmpty)
              'givenName': givenName.trim(),
            if (familyName != null && familyName.trim().isNotEmpty)
              'familyName': familyName.trim(),
          },
        'deviceId': _deviceId,
      },
    );
    if (json == null) {
      throw const ApiException(message: 'Apple girişi tamamlanmadı.');
    }
    final status = jStr(json['status'])?.toUpperCase() ?? 'ACTIVE';
    if (status == 'DELETED_BY_USER') {
      throw const ApiException(message: 'Bu hesab silinib.');
    }
    if (status != 'ACTIVE') {
      throw const ApiException(message: 'Hesab aktiv deyil.');
    }
    final accessToken =
        jStr(json['accessToken']) ?? jStr(json['access_token']) ?? '';
    final refreshToken =
        jStr(json['refreshToken']) ?? jStr(json['refresh_token']) ?? '';
    final expiresInSeconds = jIntOrNull(json['expiresIn']);
    if (accessToken.isEmpty) {
      throw const ApiException(message: 'Giriş tokeni alınmadı.');
    }
    await _completeLogin(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresInSeconds: expiresInSeconds,
      provider: AuthProviderType.apple,
      preferredTrackId: trackId,
      applyPreferredToExisting: false,
      onboardingPrefs: (dailyGoalQuestions != null ||
              diagnosticScorePercent != null ||
              experienceLevel != null ||
              initialXp != null ||
              remindersEnabled != null)
          ? _OnboardingPrefs(
              dailyGoalQuestions: dailyGoalQuestions ?? 10,
              diagnosticScorePercent: diagnosticScorePercent,
              experienceLevel: experienceLevel ?? ExperienceLevel.beginner,
              initialXp: initialXp ?? 0,
              remindersEnabled: remindersEnabled ?? false,
            )
          : null,
    );
  }

  /// Lists registered devices for the signed-in account via `GET /api/v1/users/devices`.
  Future<Map<String, dynamic>?> fetchDevices() async {
    if (!isAuthenticated) return null;
    return _client.get(
      ApiConstants.devices,
      auth: true,
      headers: {'X-Device-Id': _deviceId},
    );
  }

  /// Removes a registered device via `DELETE /api/v1/users/devices/{id}`.
  Future<Map<String, dynamic>?> removeDevice(String id) async {
    if (!isAuthenticated || id.trim().isEmpty) return null;
    return _client.delete(
      ApiConstants.myDevice(id),
      auth: true,
      headers: {'X-Device-Id': _deviceId},
    );
  }

  @override
  Future<void> signInWithApple({
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) async {
    throw const ApiException(
      message: 'Apple ilə giriş tezliklə aktiv olacaq.',
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _client.post(
      ApiConstants.forgotPassword,
      body: {'email': email.trim().toLowerCase()},
    );
  }

  @override
  Future<void> updateActiveTrack(String trackId) async {
    final user = _currentUser;
    if (user == null || trackId.isEmpty) return;
    final epoch = _sessionEpoch;

    if (!syncPostLoginWithServer) {
      final localId = _resolveLocalTrackId(trackId);
      if (user.activeTrackId == localId) return;
      final updated = user.copyWith(activeTrackId: localId);
      await _store.write(_activeTrackKey, localId);
      await _saveOnboardingPrefs(updated);
      await _persistUser(updated);
      return;
    }

    final resolvedId = await _resolveBackendTrackId(trackId);
    if (epoch != _sessionEpoch) return;
    if (resolvedId == null) {
      throw const ApiException(message: 'Seçilmiş istiqamət tapılmadı.');
    }
    if (user.activeTrackId == resolvedId) return;

    final enrollments = await _fetchMyTracks();
    if (epoch != _sessionEpoch) return;
    final alreadyEnrolled = enrollments.any((e) => e.trackId == resolvedId);
    if (!alreadyEnrolled) {
      await _client.post(ApiConstants.myTrack(resolvedId), auth: true);
    }
    if (epoch != _sessionEpoch) return;
    await _client.put(ApiConstants.myTrackActive(resolvedId), auth: true);
    if (epoch != _sessionEpoch) return;

    await _store.write(_activeTrackKey, resolvedId);
    await _persistUser(user.copyWith(activeTrackId: resolvedId));
    await _syncGamificationSnapshot(epoch: epoch);
  }

  @override
  Future<void> updateDailyGoal(int dailyGoalQuestions) async {
    final user = _currentUser;
    if (user == null || user.dailyGoalQuestions == dailyGoalQuestions) return;
    final epoch = _sessionEpoch;
    if (syncPostLoginWithServer) {
      await _client.put(
        ApiConstants.mePreferences,
        auth: true,
        body: {'dailyGoalQuestions': dailyGoalQuestions},
      );
      if (epoch != _sessionEpoch || _currentUser?.id != user.id) return;
    }
    final latest = _currentUser ?? user;
    final updated = latest.copyWith(dailyGoalQuestions: dailyGoalQuestions);
    await _saveOnboardingPrefs(updated);
    await _persistUser(updated);
  }

  @override
  Future<void> updateRemindersEnabled(bool enabled) async {
    final user = _currentUser;
    if (user == null) return;
    _preferencesSeq++;
    final updated = user.copyWith(remindersEnabled: enabled);
    await _saveOnboardingPrefs(updated);
    await _persistUser(updated);
    if (!syncPostLoginWithServer) return;
    await Future.wait([
      _syncNotificationPreferences(enabled),
      updatePreferences({'remindersEnabled': enabled}).catchError((Object e) =>
          logIgnoredError('api_auth_repository.update_reminders_pref', e)),
    ]);
  }

  Future<Map<String, dynamic>?> fetchPreferences() async {
    if (!syncPostLoginWithServer || !isAuthenticated) return null;
    return _client.get(ApiConstants.mePreferences, auth: true);
  }

  Future<void> updatePreferences(Map<String, dynamic> patch) async {
    if (!syncPostLoginWithServer || !isAuthenticated || patch.isEmpty) return;
    await _client.put(
      ApiConstants.mePreferences,
      auth: true,
      body: patch,
    );
  }

  Future<void> refreshProfile() async {
    final epoch = _sessionEpoch;
    final track = _currentUser?.activeTrackId;
    try {
      await fetchMe(epoch: epoch, strict: true);
    } finally {
      if (epoch == _sessionEpoch && _currentUser?.activeTrackId == track) {
        await _syncGamificationSnapshot(epoch: epoch, strict: true);
      }
    }
  }

  String? _resolveServerUserId(String currentId, String? serverId) {
    if (serverId == null || serverId.isEmpty || serverId == currentId) {
      return currentId;
    }
    final jwtSub = JwtClaims.tryParse(_accessToken)?.subject;
    if (currentId == jwtSub || (jwtSub == null && currentId.startsWith('usr_'))) {
      return serverId;
    }
    return null;
  }

  Future<void> fetchMe({int? epoch, bool strict = false}) async {
    if (!syncPostLoginWithServer || !isAuthenticated) return;
    final activeEpoch = epoch ?? _sessionEpoch;
    try {
      final json = await _client.get(ApiConstants.me, auth: true);
      final serverId = jStr(json?['id']);
      final currentId = _currentUser?.id;
      final resolvedId = currentId == null
          ? null
          : _resolveServerUserId(currentId, serverId);
      if (strict && (json == null || serverId == null || resolvedId == null)) {
        throw const FormatException('Incomplete profile');
      }
      if (activeEpoch != _sessionEpoch ||
          json == null ||
          _currentUser == null) {
        return;
      }
      final id = resolvedId;
      if (id == null) {
        logIgnoredError(
          'auth.fetch_me_id_mismatch',
          'expected=${_currentUser!.id} got=$serverId',
        );
        return;
      }
      if (json['hasPassword'] case final bool hasPassword) {
        await _store.write('profile.passwordSet.$id', hasPassword);
        if (activeEpoch != _sessionEpoch ||
            (_currentUser?.id != currentId && _currentUser?.id != id)) {
          return;
        }
      }
      final latest = _currentUser!;
      final nextName = jStr(json['name']) ?? latest.name;
      final nextSurname = json['surname'] is String
          ? json['surname'] as String
          : latest.surname;
      final nextUsername = jStr(json['username']) ?? latest.username;
      final nextPhoto =
          jStr(json['profilePhotoFileId']) ?? jStr(json['photoFileId']);
      final nextAvatar = AvatarStyle.tryParse(json['avatar']);
      final nextRegisteredAt = jDate(json['registeredAt']);
      final nextFollowers = jIntOrNull(json['followerCount']);
      final nextFollowing = jIntOrNull(json['followingCount']);
      final updated = latest.copyWith(
        id: id,
        name: nextName,
        surname: nextSurname,
        username: nextUsername,
        profilePhotoFileId: nextPhoto,
        avatar: nextAvatar,
        registeredAt: nextRegisteredAt,
        followerCount: nextFollowers,
        followingCount: nextFollowing,
      );
      await _persistUser(updated);
    } catch (_) {
      if (strict) rethrow;
    }
  }

  Future<void> fetchOnboarding({int? epoch}) async {
    if (!syncPostLoginWithServer || !isAuthenticated) return;
    final activeEpoch = epoch ?? _sessionEpoch;
    try {
      final json = await _client.get(ApiConstants.meOnboarding, auth: true);
      if (activeEpoch != _sessionEpoch ||
          json == null ||
          _currentUser == null) {
        return;
      }
      final latest = _currentUser!;
      final goal = jIntOrNull(json['dailyGoalQuestions']);
      final diagnostic = jIntOrNull(json['diagnosticScorePercent']);
      final rawLevel = jStr(json['experienceLevel'])?.toLowerCase();
      final level = rawLevel == null
          ? null
          : ExperienceLevel.values.where((e) => e.name == rawLevel).firstOrNull;
      final reminders = json['remindersEnabled'] is bool
          ? json['remindersEnabled'] as bool
          : null;
      final updated = latest.copyWith(
        dailyGoalQuestions: goal != null && goal > 0 ? goal : null,
        diagnosticScorePercent: diagnostic,
        experienceLevel: level,
        remindersEnabled: reminders,
      );
      await _saveOnboardingPrefs(updated);
      await _persistUser(updated);
    } catch (_) {}
  }

  Future<void> saveOnboarding({
    String? activeTrackId,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? diagnosticScorePercent,
    int? initialXp,
    String? recommendedSubjectId,
    String? recommendedTopicId,
    bool? remindersEnabled,
    String? reminderTime,
  }) async {
    if (!syncPostLoginWithServer || !isAuthenticated) return;
    try {
      await _client.put(
        ApiConstants.meOnboarding,
        auth: true,
        body: {
          if (activeTrackId != null && _uuidRegex.hasMatch(activeTrackId))
            'activeTrackId': activeTrackId,
          if (dailyGoalQuestions != null)
            'dailyGoalQuestions': dailyGoalQuestions,
          if (experienceLevel != null)
            'experienceLevel': experienceLevel.name.toUpperCase(),
          if (diagnosticScorePercent != null)
            'diagnosticScorePercent': diagnosticScorePercent,
          if (initialXp != null && initialXp > 0) 'initialXp': initialXp,
          if (recommendedSubjectId != null &&
              _uuidRegex.hasMatch(recommendedSubjectId))
            'recommendedSubjectId': recommendedSubjectId,
          if (recommendedTopicId != null &&
              _uuidRegex.hasMatch(recommendedTopicId))
            'recommendedTopicId': recommendedTopicId,
          if (remindersEnabled != null) 'remindersEnabled': remindersEnabled,
          if (reminderTime != null && reminderTime.isNotEmpty)
            'reminderTime': reminderTime,
        },
      );
    } catch (_) {}
  }

  /// Fetches published tracks before login using the public onboarding API.
  Future<List<ExamTrack>> fetchPublicOnboardingTracks() async {
    final list = await _client.getList(
      ApiConstants.publicOnboardingTracks,
      auth: false,
    );
    final dtos = jList(list, _CatalogTrackDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
    return [
      for (final dto in dtos)
        _mapPublicTrack(dto),
    ];
  }

  static ExamTrack _mapPublicTrack(_CatalogTrackDto dto) {
    final code = dto.code.toUpperCase();
    final (subtitle, accentKey, iconKey) = switch (code) {
      'MAGISTRATURA' => (
          'Məntiq, İnformatika və Xarici dil üzrə sürətli hazırlıq',
          'general',
          'graduation',
        ),
      'DOVLET_QULLUGU' => (
          'Qanunvericilik, məntiq, informatika və Azərbaycan dili',
          'logic',
          'shapes',
        ),
      'ABITURIYENT' => (
          'Buraxılış və blok imtahanlarına addım-addım hazırlıq',
          'azerbaijani',
          'book',
        ),
      'MIQ' => (
          'Kurikulum, metodika və məntiqi təfəkkür məşqləri',
          'english',
          'language',
        ),
      'SURUCULUK' => (
          'Yol hərəkəti qaydaları və imtahan məşqləri',
          'informatics',
          'shapes',
        ),
      _ => (
          'İmtahana sistemli və sürətli hazırlıq',
          'general',
          'graduation',
        ),
    };
    return ExamTrack(
      id: dto.id,
      code: dto.code,
      name: dto.name,
      subtitle: subtitle,
      accentKey: accentKey,
      iconKey: iconKey,
      ordinal: dto.ordinal,
      diagnosticQuestionCount: dto.diagnosticQuestionCount,
    );
  }

  /// Fetches randomized diagnostic questions from the public onboarding API.
  Future<List<Question>> fetchPublicDiagnosticQuestions(String trackId) async {
    final json = await _client.get(
      ApiConstants.publicOnboardingDiagnostic,
      auth: false,
      query: {'trackId': trackId},
    );
    if (json == null) return const [];
    final rawQuestions = json['questions'];
    if (rawQuestions is! List) return const [];
    final parsed = <Question>[];
    for (final item in rawQuestions) {
      if (item is! Map) continue;
      final q = Map<String, dynamic>.from(item);
      final id = jStr(q['questionId']) ?? jStr(q['id']) ?? '';
      if (id.isEmpty) continue;
      final rawOptions = q['options'];
      final options = <AnswerOption>[];
      if (rawOptions is List) {
        for (final opt in rawOptions) {
          if (opt is! Map) continue;
          final o = Map<String, dynamic>.from(opt);
          final label = jStr(o['label']) ?? '';
          if (label.isEmpty) continue;
          options.add(
            AnswerOption(
              id: label,
              text: jStr(o['text']) ?? '',
              imageUrl: jStr(o['imageUrl']),
            ),
          );
        }
      }
      parsed.add(
        Question(
          id: id,
          prompt: jStr(q['text']) ?? '',
          imageUrl: jStr(q['imageUrl']),
          hint: jStr(q['hint']),
          options: options,
          correctOptionId: '',
          explanation: '',
        ),
      );
    }
    return parsed;
  }

  /// Grades diagnostic answers before login without persisting or granting XP.
  Future<PublicDiagnosticResult> checkPublicDiagnostic({
    required String trackId,
    required List<({String questionId, String selectedLabel})> answers,
  }) async {
    final json = await _client.post(
      ApiConstants.publicOnboardingDiagnosticCheck,
      auth: false,
      body: {
        'trackId': trackId,
        'answers': [
          for (final a in answers)
            {
              'questionId': a.questionId,
              'selectedLabel': a.selectedLabel,
            },
        ],
      },
    );
    if (json == null) {
      throw const ApiException(message: 'Diaqnostika nəticəsi alınmadı.');
    }
    return PublicDiagnosticResult.fromJson(json);
  }

  /// Fetches server-authored diagnostic questions for [trackId].
  Future<Map<String, dynamic>?> fetchDiagnosticQuestions(String trackId) async {
    if (!syncPostLoginWithServer || !isAuthenticated) return null;
    final resolvedTrack = await _resolveBackendTrackId(trackId);
    if (resolvedTrack == null || !_uuidRegex.hasMatch(resolvedTrack)) {
      return null;
    }
    return _client.get(
      ApiConstants.meOnboardingDiagnostic,
      auth: true,
      query: {'trackId': resolvedTrack},
    );
  }

  Future<Map<String, dynamic>?> submitDiagnostic({
    String? trackId,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    bool? remindersEnabled,
    String? reminderTime,
    required List<({String questionId, String selectedLabel})> answers,
  }) async {
    if (!syncPostLoginWithServer || !isAuthenticated) return null;
    final resolvedTrack =
        trackId != null ? await _resolveBackendTrackId(trackId) : null;
    return _client.post(
      ApiConstants.meOnboardingDiagnostic,
      auth: true,
      body: {
        if (resolvedTrack != null && _uuidRegex.hasMatch(resolvedTrack))
          'trackId': resolvedTrack,
        if (dailyGoalQuestions != null)
          'dailyGoalQuestions': dailyGoalQuestions,
        if (experienceLevel != null)
          'experienceLevel': experienceLevel.name.toUpperCase(),
        if (remindersEnabled != null) 'remindersEnabled': remindersEnabled,
        if (reminderTime != null) 'reminderTime': reminderTime,
        'answers': [
          for (final a in answers)
            {
              'questionId': a.questionId,
              'selectedLabel': a.selectedLabel,
            },
        ],
      },
    );
  }

  // Never retry a sensitive operation using another session's access token.
  Future<Map<String, String>> _accountHeaders(int epoch) async {
    await _prepareAccessToken();
    final token = _accessToken;
    final user = _currentUser;
    if (epoch != _sessionEpoch ||
        user == null ||
        token == null ||
        token.isEmpty) {
      throw _expiredSessionException();
    }
    return {
      'Authorization': 'Bearer $token',
      if (_uuidRegex.hasMatch(user.activeTrackId))
        'X-Track-Id': user.activeTrackId,
    };
  }

  bool get hasLocalPassword {
    final user = _currentUser;
    if (user == null) return false;
    return _store.read<bool>('profile.passwordSet.${user.id}') ??
        (user.provider == AuthProviderType.email);
  }

  Future<void> savePassword({
    String? currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final epoch = _sessionEpoch;
    final user = _currentUser;
    if (user == null) throw _expiredSessionException();
    if (newPassword.trim().length < 8 || newPassword != confirmPassword) {
      throw const ApiException(message: 'Yeni şifrəni və təkrarını yoxla.');
    }
    if ((hasLocalPassword && currentPassword == null) ||
        (currentPassword != null && currentPassword.isEmpty)) {
      throw const ApiException(message: 'Cari şifrəni yaz.');
    }
    await _client.post(
      currentPassword == null
          ? ApiConstants.setPassword
          : ApiConstants.changePassword,
      headers: await _accountHeaders(epoch),
      body: {
        if (currentPassword != null) 'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
    if (_sessionEpoch != epoch) throw _expiredSessionException();
    await _store.write('profile.passwordSet.${user.id}', true).catchError(
        (Object e) => logIgnoredError('api_auth_repository.password_flag', e));
    if (_sessionEpoch == epoch && !_disposed) notifyListeners();
  }

  ({String? url})? _subscriptionNotice;

  ({String? url})? takeSubscriptionNotice() {
    final notice = _subscriptionNotice;
    _subscriptionNotice = null;
    return notice;
  }

  static String pendingReferralKey(String id) => 'pending_referral_link.$id';

  Future<void> _purgeDeletedProfile(UserProfile user) async {
    final id = user.id;
    final account = user.accountKey;
    final tracks = {
      user.activeTrackId,
      ...?_store.read<List>('course_history_$id')?.whereType<String>(),
    };
    final names = _store.read<Map>(_localNamesKey);
    await Future.wait([
      if (names != null && names.containsKey(id))
        _store.write(_localNamesKey, Map.of(names)..remove(id)),
      for (final key in {
        _prefsKey(id),
        AvatarStyle.key(id),
        StudyPreferences.key(id),
        studyPushKey(id),
        offersPushKey(id),
        pendingReferralKey(id),
        'social.visibility.$id',
        'profile.passwordSet.$id',
        'profile.registeredAt.$id',
        'profile.hiddenSuggestions.$id',
        'profile.following.$id',
        'api_rewards_cache_$id',
        'course_history_$id',
        'v1_energy_$account',
        'achievements_v1_$account',
        for (final track in tracks) ...{
          'api_progress_cache_$id:$track',
          'api_catalog_cache_$id:$track',
          'weekly_changes:$account|$track',
          'league_changes:$account|$track',
        },
      })
        _store.remove(key),
    ]);
  }

  /// Permanently deletes the signed-in user's account via `DELETE /api/v1/users/me`.
  Future<({bool deleted, bool hasActiveSubscription, String? manageUrl})>
      deleteAccount({String? reason}) async {
    final user = _currentUser;
    if (user == null) throw _expiredSessionException();
    final epoch = _sessionEpoch;
    final json = await _client.delete(
      ApiConstants.me,
      headers: await _accountHeaders(epoch),
      body: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'confirm': true,
      },
    );
    if (_sessionEpoch != epoch || _currentUser?.id != user.id) {
      throw _expiredSessionException();
    }
    final deleted = json?['deleted'] == true;
    final hasSub = jBool(json?['hasActiveSubscription']);
    final manageUrl = jStr(json?['manageSubscriptionUrl']);
    if (deleted) {
      _sessionMessage = hasSub
          ? 'Hesab silindi. Aktiv abunəliyin davam edir. Onu mağazada ayrıca ləğv et.'
          : 'Hesab silindi.';
      if (hasSub) _subscriptionNotice = (url: manageUrl);
      await _clearLocalSession(deletedUser: user);
    }
    return (
      deleted: deleted,
      hasActiveSubscription: hasSub,
      manageUrl: manageUrl,
    );
  }

  @override
  Future<void> awardLocalXp(int delta) async {
    final user = _currentUser;
    if (user == null || delta <= 0) return;
    final updated = user.copyWith(xpPoints: user.xpPoints + delta);
    final epoch = _sessionEpoch;
    await _saveOnboardingPrefs(updated);
    if (epoch != _sessionEpoch || _currentUser?.accountKey != user.accountKey) {
      return;
    }
    await _persistUser(_currentUser!.copyWith(xpPoints: updated.xpPoints));
  }

  @override
  Future<void> updateProfile(
      {required String name,
      required String surname,
      required String username}) async {
    final user = _currentUser;
    if (user == null) return;
    final epoch = _sessionEpoch;
    Map<String, dynamic>? updatedJson;
    if (syncPostLoginWithServer) {
      updatedJson =
          await _client.put(ApiConstants.updateUser, auth: true, body: {
        if (name != user.name) 'name': name,
        if (surname != user.surname) 'surname': surname,
        if (username != user.username) 'username': username,
      });
    } else {
      await _store.write(_localNamesKey, {
        ...?_store.read<Map>(_localNamesKey),
        user.id: {'name': name, 'surname': surname, 'username': username},
      });
    }
    final latest = _currentUser;
    if (epoch != _sessionEpoch || latest == null || latest.id != user.id) {
      return;
    }
    await _persistUser(latest.copyWith(
      name: jStr(updatedJson?['name']) ?? name,
      surname: jStr(updatedJson?['surname']) ?? surname,
      username: jStr(updatedJson?['username']) ?? username,
      profilePhotoFileId: jStr(updatedJson?['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(updatedJson?['avatar']),
      registeredAt: jDate(updatedJson?['registeredAt']),
      followerCount: jIntOrNull(updatedJson?['followerCount']),
      followingCount: jIntOrNull(updatedJson?['followingCount']),
    ));
  }

  @override
  Future<void> updateAvatar(AvatarStyle style) async {
    final user = _currentUser;
    if (user == null) return;
    final epoch = _sessionEpoch;

    if (!syncPostLoginWithServer) {
      if (user.avatar == style) return;
      await _persistUser(user.copyWith(avatar: style));
      return;
    }

    final pngBytes = await _avatarPngRenderer(style);
    if (epoch != _sessionEpoch || _currentUser?.id != user.id) return;

    final uploadJson = await _client.postMultipart(
      ApiConstants.fileImageUpload,
      fieldName: 'file',
      bytes: pngBytes,
      filename: 'avatar_${user.id}.png',
      contentType: MediaType('image', 'png'),
      auth: true,
      timeout: ApiConstants.uploadTimeout,
    );
    if (epoch != _sessionEpoch || _currentUser?.id != user.id) return;

    final fileId = jStr(uploadJson?['fileId']);
    if (fileId == null || fileId.isEmpty) {
      throw const ApiException(
        message: 'Avatar şəkli yüklənmədi. Yenidən cəhd edin.',
      );
    }

    final updatedJson = await _client.put(
      ApiConstants.updateUser,
      auth: true,
      body: {
        'avatar': style.toBackendJson(),
        'profilePhotoFileId': fileId,
      },
    );
    if (epoch != _sessionEpoch || _currentUser?.id != user.id) return;

    final savedAvatar = AvatarStyle.tryParse(updatedJson?['avatar']) ?? style;
    final savedFileId = jStr(updatedJson?['profilePhotoFileId']) ??
        jStr(updatedJson?['photoFileId']) ??
        fileId;

    final latest = _currentUser;
    if (latest == null || latest.id != user.id) return;
    await _persistUser(
      latest.copyWith(
        avatar: savedAvatar,
        profilePhotoFileId: savedFileId,
      ),
    );
  }

  /// Syncs XP and streak from server GamificationProfile into [currentUser].
  void updateGamificationStats({
    required int xpPoints,
    required int streakDays,
  }) {
    final user = _currentUser;
    if (user == null) return;
    final normalizedStreak = streakDays < 0 ? 0 : streakDays;
    if (user.xpPoints == xpPoints && user.streakDays == normalizedStreak) {
      return;
    }
    unawaited(
      _persistUser(
        user.copyWith(xpPoints: xpPoints, streakDays: normalizedStreak),
      ),
    );
  }

  Future<void> refreshGamificationSnapshot() => _syncGamificationSnapshot();

  @override
  Future<void> logout() async {
    final access = _accessToken;
    final refresh = _refreshToken;
    final fcmToken = _store.read<String>(_fcmTokenKey);
    final registrations = Map<Future<void>, String>.of(_pushRegistrations);
    final activeTrackId = _currentUser?.activeTrackId;

    // Clear session atomically first so the UI transitions immediately and no
    // in-flight refresh can resurrect credentials while cleanup runs.
    await _clearLocalSession();

    final baseHeaders = <String, String>{
      if (access != null && access.isNotEmpty)
        'Authorization': 'Bearer $access',
      'X-Device-Id': _deviceId,
      if (activeTrackId != null && _uuidRegex.hasMatch(activeTrackId))
        'X-Track-Id': activeTrackId,
    };
    const logoutTimeout = Duration(seconds: 5);

    // A registration already sent to the server must finish before removal.
    // Also invalidate the Firebase token so a failed network cleanup cannot
    // keep delivering pushes to this installation.
    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      try {
        await FirebaseMessaging.instance
            .setAutoInitEnabled(false)
            .timeout(logoutTimeout);
      } catch (_) {}
      try {
        await FirebaseMessaging.instance.deleteToken().timeout(logoutTimeout);
      } catch (_) {}
    }
    try {
      await Future.wait(registrations.keys).timeout(logoutTimeout);
    } catch (_) {}
    final tokens = <String>{
      if (fcmToken != null && fcmToken.isNotEmpty) fcmToken,
      ...registrations.values,
    };
    if (access != null && access.isNotEmpty) {
      for (final token in tokens) {
        try {
          await _client.delete(
            ApiConstants.pushTokens,
            query: {'token': token},
            headers: baseHeaders,
            auth: false,
            timeout: logoutTimeout,
          );
        } catch (_) {}
      }
    }
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await _client.post(
          ApiConstants.logout,
          headers: {
            ...baseHeaders,
            'Refresh-Token': refresh,
          },
          auth: false,
          timeout: logoutTimeout,
        );
      } catch (_) {}
    }
  }

  Future<void> _completeLogin({
    DateTime? registeredAt,
    required String accessToken,
    required String refreshToken,
    int? expiresInSeconds,
    required AuthProviderType provider,
    String fallbackEmail = '',
    String? fallbackName,
    String? fallbackSurname,
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
    _OnboardingPrefs? onboardingPrefs,
  }) async {
    final epoch = ++_sessionEpoch;
    _sessionMessage = null;
    _requiresSessionAlert = false;
    _lastSessionCheckAt = null;
    _pendingRegistration = null;
    _pendingLogin = null;
    await _ensureDeviceIdPersisted();
    await _store.remove(_pendingOtpKey);
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _pendingTokenPersist = false;
    _setTokenExpiry(accessToken, expiresInSeconds: expiresInSeconds);
    await _store.write(_accessTokenKey, accessToken);
    if (epoch != _sessionEpoch) return;
    await _store.write(_refreshTokenKey, refreshToken);
    if (epoch != _sessionEpoch) return;
    _notifyTokenChanged();

    var profile = _buildUserFromClaims(
      accessToken: accessToken,
      provider: provider,
      activeTrackId: '',
      fallbackEmail: fallbackEmail,
      fallbackName: fallbackName,
      fallbackSurname: fallbackSurname,
    );

    final registrationKey = 'profile.registeredAt.${profile.id}';
    if (registeredAt != null) {
      await _store.write(registrationKey, registeredAt.toIso8601String());
      if (epoch != _sessionEpoch) return;
    }
    profile = profile.copyWith(
        registeredAt: registeredAt ??
            DateTime.tryParse(_store.read<String>(registrationKey) ?? ''));

    if (!syncPostLoginWithServer) {
      final names = _store.read<Map>(_localNamesKey)?[profile.id];
      if (names is Map) {
        profile = profile.copyWith(
            name: names['name'],
            surname: names['surname'],
            username: names['username']);
      }
      final savedPrefs = _applySavedPrefs(profile);
      final localTrack = _resolveLocalTrackId(
        preferredTrackId ??
            (savedPrefs.activeTrackId.isNotEmpty
                ? savedPrefs.activeTrackId
                : _store.read<String>(_activeTrackKey)),
      );
      if (onboardingPrefs != null &&
          _store.read<Map>(_prefsKey(profile.id)) == null) {
        profile = savedPrefs.copyWith(
          activeTrackId: localTrack,
          dailyGoalQuestions: onboardingPrefs.dailyGoalQuestions,
          diagnosticScorePercent: onboardingPrefs.diagnosticScorePercent,
          experienceLevel: onboardingPrefs.experienceLevel,
          xpPoints: savedPrefs.xpPoints > 0
              ? savedPrefs.xpPoints
              : onboardingPrefs.initialXp,
          remindersEnabled: onboardingPrefs.remindersEnabled,
        );
      } else {
        profile = savedPrefs.copyWith(activeTrackId: localTrack);
      }
      await _store.write(_activeTrackKey, localTrack);
      await _saveOnboardingPrefs(profile);
      _currentUser = profile;
      await _store.write(_userKey, profile.toJson());
      notifyListeners();
      return;
    }

    if (onboardingPrefs != null) {
      profile = profile.copyWith(
        dailyGoalQuestions: onboardingPrefs.dailyGoalQuestions,
        diagnosticScorePercent: onboardingPrefs.diagnosticScorePercent,
        experienceLevel: onboardingPrefs.experienceLevel,
        remindersEnabled: onboardingPrefs.remindersEnabled,
      );
      await _saveOnboardingPrefs(profile);
    } else {
      profile = _applySavedPrefs(profile);
    }

    _currentUser = profile;
    await _store.write(_userKey, profile.toJson());
    if (epoch != _sessionEpoch) return;

    await _syncAfterAuth(
      preferredTrackId: preferredTrackId,
      applyPreferredToExisting: applyPreferredToExisting,
      onboardingPrefs: onboardingPrefs,
      epoch: epoch,
    );
    if (epoch != _sessionEpoch) return;
    notifyListeners();
  }

  Future<void> _syncAfterAuth({
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
    _OnboardingPrefs? onboardingPrefs,
    int? epoch,
  }) async {
    final activeEpoch = epoch ?? _sessionEpoch;
    final registered = await _registerDevice(strict: true, epoch: activeEpoch);
    if (!registered || activeEpoch != _sessionEpoch) return;

    final resolvedTrack = await _syncTracks(
      preferredTrackId: preferredTrackId,
      applyPreferredToExisting: applyPreferredToExisting,
    );
    if (activeEpoch != _sessionEpoch) return;
    if (resolvedTrack != null &&
        _currentUser != null &&
        _currentUser!.activeTrackId != resolvedTrack) {
      await _store.write(_activeTrackKey, resolvedTrack);
      _currentUser = _currentUser!.copyWith(activeTrackId: resolvedTrack);
      await _store.write(_userKey, _currentUser!.toJson());
      notifyListeners();
    }

    await fetchMe(epoch: activeEpoch);
    if (activeEpoch != _sessionEpoch) return;

    if (onboardingPrefs != null) {
      unawaited(
        _syncOnboardingAfterAuth(
          resolvedTrack: resolvedTrack ?? _currentUser?.activeTrackId,
          onboardingPrefs: onboardingPrefs,
        ),
      );
    } else {
      await fetchOnboarding(epoch: activeEpoch);
      if (activeEpoch != _sessionEpoch) return;
    }

    await _syncGamificationSnapshot(epoch: activeEpoch);
    if (activeEpoch != _sessionEpoch) return;

    final remindersEnabled = onboardingPrefs?.remindersEnabled;
    if (remindersEnabled != null) {
      unawaited(_syncNotificationPreferences(remindersEnabled).then((_) {
        if (_sessionEpoch == activeEpoch) {
          return _pullNotificationPreferences(epoch: activeEpoch);
        }
      }));
    } else {
      unawaited(_pullNotificationPreferences(epoch: activeEpoch));
    }
    unawaited(syncPushToken());
  }

  Future<void> _syncOnboardingAfterAuth({
    required String? resolvedTrack,
    required _OnboardingPrefs onboardingPrefs,
  }) async {
    final pendingRaw = _store.read<Map<dynamic, dynamic>>(pendingDiagnosticKey);
    if (pendingRaw != null) {
      final pendingTrack = jStr(pendingRaw['trackId']);
      final rawAnswers = pendingRaw['answers'];
      final answers = <({String questionId, String selectedLabel})>[];
      if (rawAnswers is List) {
        for (final entry in rawAnswers) {
          if (entry is! Map) continue;
          final qId = jStr(entry['questionId']);
          final label = jStr(entry['selectedLabel']);
          if (qId != null && qId.isNotEmpty && label != null) {
            answers.add((questionId: qId, selectedLabel: label));
          }
        }
      }
      if (answers.length >= 3 &&
          (resolvedTrack == null ||
              pendingTrack == null ||
              pendingTrack == resolvedTrack)) {
        try {
          final result = await submitDiagnostic(
            trackId: resolvedTrack ?? pendingTrack,
            dailyGoalQuestions: onboardingPrefs.dailyGoalQuestions,
            experienceLevel: onboardingPrefs.experienceLevel,
            remindersEnabled: onboardingPrefs.remindersEnabled,
            answers: answers,
          );
          await _store.remove(pendingDiagnosticKey);
          if (result != null && _currentUser != null) {
            final serverScore = jIntOrNull(result['diagnosticScorePercent']);
            final awardedXp = jIntOrNull(result['awardedXp']) ?? 0;
            final updated = _currentUser!.copyWith(
              diagnosticScorePercent:
                  serverScore ?? _currentUser!.diagnosticScorePercent,
              xpPoints: _currentUser!.xpPoints + awardedXp,
            );
            await _saveOnboardingPrefs(updated);
            await _persistUser(updated);
          }
          return;
        } catch (_) {
          // If diagnostic pool changed before auth, fall back to saving onboarding prefs.
          await _store.remove(pendingDiagnosticKey);
        }
      }
    }
    await saveOnboarding(
      activeTrackId: resolvedTrack,
      dailyGoalQuestions: onboardingPrefs.dailyGoalQuestions,
      experienceLevel: onboardingPrefs.experienceLevel,
      diagnosticScorePercent: onboardingPrefs.diagnosticScorePercent,
      initialXp: onboardingPrefs.initialXp,
      remindersEnabled: onboardingPrefs.remindersEnabled,
    );
  }

  static String studyPushKey(String id) => 'serverStudyPush.$id';

  static String offersPushKey(String id) => 'serverOffersPush.$id';

  Future<void> updateStudyPush(bool enabled) =>
      updatePushSettings(study: enabled);

  Future<void> updatePushSettings(
      {bool? study, bool? offers, bool? streak}) async {
    final user = _currentUser;
    if (user == null) return;
    final epoch = _sessionEpoch;
    final seq = ++_preferencesSeq;
    bool current() =>
        epoch == _sessionEpoch &&
        seq == _preferencesSeq &&
        _currentUser?.id == user.id;
    final patch = {
      if (study != null) 'study': study,
      if (offers != null) 'offers': offers,
      if (streak != null) 'streak': streak,
    };
    if (patch.isEmpty) return;
    if (syncPostLoginWithServer) {
      final result = await _client.put(ApiConstants.notificationPreferences,
          auth: true, body: patch);
      if (patch.entries.any((entry) => result?[entry.key] != entry.value)) {
        throw StateError('Push preferences were not confirmed');
      }
    }
    if (!current()) return;
    if (study != null) await _store.write(studyPushKey(user.id), study);
    if (!current()) return;
    if (offers != null) await _store.write(offersPushKey(user.id), offers);
    if (!current()) return;
    if (streak != null) {
      final updated = _currentUser!.copyWith(remindersEnabled: streak);
      await _saveOnboardingPrefs(updated);
      if (current()) await _persistUser(updated);
    } else {
      notifyListeners();
    }
    if (current() && patch.containsValue(true)) unawaited(syncPushToken());
  }

  Future<void> _pullNotificationPreferences({int? epoch}) async {
    final activeEpoch = epoch ?? _sessionEpoch;
    final prefSeq = _preferencesSeq;
    try {
      final json = await _client.get(
        ApiConstants.notificationPreferences,
        auth: true,
      );
      if (activeEpoch != _sessionEpoch ||
          prefSeq != _preferencesSeq ||
          json == null ||
          _currentUser == null) {
        return;
      }
      final study = json['study'];
      final offers = json['offers'];
      if (study is bool || offers is bool) {
        final id = _currentUser!.id;
        await Future.wait([
          if (study is bool) _store.write(studyPushKey(id), study),
          if (offers is bool) _store.write(offersPushKey(id), offers),
        ]);
        if (activeEpoch != _sessionEpoch ||
            prefSeq != _preferencesSeq ||
            _currentUser == null) {
          return;
        }
        notifyListeners();
      }
      final enabled = jBool(json['streak'], _currentUser!.remindersEnabled);
      if (enabled != _currentUser!.remindersEnabled) {
        final updated = _currentUser!.copyWith(remindersEnabled: enabled);
        await _saveOnboardingPrefs(updated);
        if (activeEpoch == _sessionEpoch && prefSeq == _preferencesSeq) {
          await _persistUser(updated);
        }
      }
    } catch (_) {}
  }

  Future<String?> _syncTracks({
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
  }) async {
    try {
      var enrollments = await _fetchMyTracks();
      String? targetTrackId;

      if (preferredTrackId != null && preferredTrackId.isNotEmpty) {
        targetTrackId = await _resolveBackendTrackId(preferredTrackId);
      }

      if (enrollments.isEmpty) {
        targetTrackId ??= await _firstCatalogTrackId();
        if (targetTrackId != null) {
          await _client.post(ApiConstants.myTrack(targetTrackId), auth: true);
          enrollments = await _fetchMyTracks();
        }
      } else if (applyPreferredToExisting && targetTrackId != null) {
        final enrolled = enrollments.any((e) => e.trackId == targetTrackId);
        if (!enrolled) {
          await _client.post(ApiConstants.myTrack(targetTrackId), auth: true);
        }
        final activeNow = enrollments.where((e) => e.active).firstOrNull;
        if (activeNow?.trackId != targetTrackId) {
          await _client.put(
            ApiConstants.myTrackActive(targetTrackId),
            auth: true,
          );
          enrollments = await _fetchMyTracks();
        }
      }

      final active = enrollments.where((e) => e.active).firstOrNull ??
          enrollments.firstOrNull;
      if (active != null && !active.active) {
        try {
          await _client.put(ApiConstants.myTrackActive(active.trackId),
              auth: true);
        } catch (_) {}
      }
      return active?.trackId;
    } catch (_) {
      return _currentUser?.activeTrackId;
    }
  }

  Future<List<_TrackEnrollmentDto>> _fetchMyTracks() async {
    final list = await _client.getList(ApiConstants.myTracks, auth: true);
    return jList(list, _TrackEnrollmentDto.fromJson);
  }

  Future<String?> _firstCatalogTrackId() async {
    final list = await _client.getList(ApiConstants.catalogTracks, auth: true);
    final tracks = jList(list, _CatalogTrackDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
    return tracks.firstOrNull?.id;
  }

  Future<String?> _resolveBackendTrackId(String rawTrackId) async {
    if (_uuidRegex.hasMatch(rawTrackId)) return rawTrackId;

    final list = await _client.getList(ApiConstants.catalogTracks, auth: true);
    final tracks = jList(list, _CatalogTrackDto.fromJson)
      ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
    if (tracks.isEmpty) return null;

    final aliasKeywords = switch (rawTrackId) {
      'track_mag' => const ['magistratura', 'magistr', 'master'],
      'track_dq' => const [
          'dovlet_qullugu',
          'dovlet qullugu',
          'dövlət qulluğu',
          'dq',
          'civil',
        ],
      'track_abit' => const [
          'abituriyent',
          'bakalavr',
          'dim',
          'bachelor',
        ],
      'track_miq' => const ['miq', 'muellim', 'müəllim', 'teacher'],
      _ => [rawTrackId.toLowerCase()],
    };

    for (final t in tracks) {
      final code = t.code.toLowerCase();
      if (aliasKeywords.any((kw) => code == kw)) return t.id;
    }

    for (final t in tracks) {
      final code = t.code.toLowerCase();
      final name = t.name.toLowerCase();
      if (aliasKeywords.any((kw) => code.contains(kw) || name.contains(kw))) {
        return t.id;
      }
    }
    return null;
  }

  Future<void> _syncGamificationSnapshot(
      {int? epoch, bool strict = false}) async {
    final track = _currentUser?.activeTrackId;
    final activeEpoch = epoch ?? _sessionEpoch;
    try {
      final json =
          await _client.get(ApiConstants.gamificationProfile, auth: true);
      if (track != _currentUser?.activeTrackId) return;
      final serverId = jStr(json?['userId']);
      final currentId = _currentUser?.id;
      final resolvedId = currentId == null
          ? null
          : _resolveServerUserId(currentId, serverId);
      if (strict &&
          (json == null || json['totalXp'] is! num || resolvedId == null)) {
        throw const FormatException('Incomplete gamification profile');
      }
      if (activeEpoch != _sessionEpoch ||
          json == null ||
          _currentUser == null) {
        return;
      }
      if (resolvedId == null) {
        logIgnoredError(
          'auth.gamification_id_mismatch',
          'expected=${_currentUser!.id} got=$serverId',
        );
        return;
      }
      final totalXp = jInt(json['totalXp'], _currentUser!.xpPoints);
      final label = jStr(json['rankLabel'])?.trim();
      final nextRank = label == null || label.isEmpty
          ? null
          : (
              epoch: activeEpoch,
              track: _currentUser!.activeTrackId,
              xp: totalXp,
              label: label,
              threshold: jIntOrNull(json['nextThreshold'])
            );
      final rawTier = (jStr(json['rankTier']) ??
              jStr(json['leagueTier']) ??
              jStr(json['tier']))
          ?.trim();
      final nextLeagueTier = rawTier == null || rawTier.isEmpty
          ? null
          : (
              epoch: activeEpoch,
              track: _currentUser!.activeTrackId,
              tier: rawTier,
            );
      final rankChanged = _rank != nextRank || _leagueTier != nextLeagueTier;
      _rank = nextRank;
      _leagueTier = nextLeagueTier;
      final streak = jInt(json['currentStreak'], _currentUser!.streakDays);
      final normalizedStreak = streak < 0 ? 0 : streak;
      final longest = jInt(json['longestStreak'], _currentUser!.longestStreak);
      final serverAvatar = AvatarStyle.tryParse(json['avatar']);
      final serverPhotoFileId =
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']);
      final registeredAt = DateTime.tryParse(jStr(json['registeredAt']) ?? '');
      final followers =
          jInt(json['followerCount'] ?? json['followersCount'], -1);
      if (resolvedId != _currentUser!.id ||
          rankChanged ||
          (registeredAt != null &&
              registeredAt != _currentUser!.registeredAt) ||
          (followers >= 0 && followers != _currentUser!.followerCount) ||
          longest != _currentUser!.longestStreak ||
          totalXp != _currentUser!.xpPoints ||
          normalizedStreak != _currentUser!.streakDays ||
          (serverAvatar != null && serverAvatar != _currentUser!.avatar) ||
          (serverPhotoFileId != null &&
              serverPhotoFileId != _currentUser!.profilePhotoFileId)) {
        _currentUser = _currentUser!.copyWith(
          id: resolvedId,
          registeredAt: registeredAt,
          followerCount: followers >= 0 ? followers : null,
          xpPoints: totalXp,
          longestStreak: longest,
          streakDays: normalizedStreak,
          avatar: serverAvatar,
          profilePhotoFileId: serverPhotoFileId,
        );
        await _store.write(_userKey, _currentUser!.toJson());
        if (activeEpoch == _sessionEpoch) {
          notifyListeners();
        }
      }
    } catch (_) {
      if (strict) rethrow;
    }
  }

  /// Lists parsed devices snapshot for the signed-in account.
  Future<DevicesSnapshot?> fetchDevicesSnapshot() async {
    final json = await fetchDevices();
    if (json == null) return null;
    return DevicesSnapshot.fromJson(json);
  }

  /// Verifies the active session with the backend to detect second-device
  /// logins (`401 SESSION_REPLACED`), device limit violations (`409`), device
  /// revocations, or blocked accounts (`403 ACCOUNT_BLOCKED`).
  Future<void> verifyActiveSession({
    bool registerDevice = false,
    bool force = false,
  }) {
    if (!syncPostLoginWithServer || !isAuthenticated) return Future.value();
    final existing = _sessionCheckInFlight;
    if (existing != null) return existing;
    final now = _now();
    if (!force &&
        _lastSessionCheckAt != null &&
        now.difference(_lastSessionCheckAt!) < _sessionCheckMinInterval) {
      return Future.value();
    }
    _lastSessionCheckAt = now;
    final epoch = _sessionEpoch;
    final future = _performActiveSessionCheck(
      epoch: epoch,
      registerDevice: registerDevice,
    );
    _sessionCheckInFlight = future;
    return future.whenComplete(() {
      if (identical(_sessionCheckInFlight, future)) {
        _sessionCheckInFlight = null;
      }
    });
  }

  Future<void> _performActiveSessionCheck({
    required int epoch,
    required bool registerDevice,
  }) async {
    try {
      await _ensureDeviceIdPersisted();
      if (epoch != _sessionEpoch || !isAuthenticated) return;
      if (registerDevice && !kIsWeb) {
        await _registerDevice(strict: false, epoch: epoch);
        return;
      }
      final json = await _client.get(
        ApiConstants.devices,
        auth: true,
        headers: {'X-Device-Id': _deviceId},
      );
      if (epoch != _sessionEpoch || json == null) return;
      _validateDevicesResponse(json, epoch: epoch);
    } on ApiException catch (e) {
      if (epoch != _sessionEpoch) return;
      if (e.isSessionReplaced) {
        _handleSessionReplaced();
      } else if (e.isAccountBlocked) {
        _handleAccountBlocked(e);
      } else if (e.status == 409) {
        _handleDeviceLimitReached(e);
      }
    } catch (_) {
      // Transient connectivity issues must not log out an active session.
    }
  }

  bool _validateDevicesResponse(
    Map<String, dynamic> json, {
    required int epoch,
  }) {
    if (epoch != _sessionEpoch) return false;
    final rawDevices = json['devices'];
    if (rawDevices is! List || rawDevices.isEmpty) return true;
    final snapshot = DevicesSnapshot.fromJson(json);
    if (snapshot.devices.isEmpty) return true;

    final hasAnyDeviceId =
        snapshot.devices.any((d) => d.deviceId.isNotEmpty);
    final matches = hasAnyDeviceId
        ? snapshot.devices.where((d) => d.deviceId == _deviceId).toList()
        : snapshot.devices.where((d) => d.current).toList();
    // Current device is no longer listed in the server's active devices.
    if (matches.isEmpty) {
      _handleSessionReplaced();
      return false;
    }

    // Server marked another device as current while ours is not.
    final anyCurrentFlag = snapshot.devices.any((d) => d.hasCurrentFlag);
    if (anyCurrentFlag) {
      final mine = matches.first;
      final anotherIsCurrent =
          snapshot.devices.any((d) => d.deviceId != _deviceId && d.current);
      if (!mine.current && anotherIsCurrent) {
        _handleSessionReplaced();
        return false;
      }
    }

    // When backend enforces a 1-device limit and still returns multiple rows,
    // keep only the most recently registered/seen device active.
    if (snapshot.limit == 1 && snapshot.devices.length > 1) {
      final mine = matches.first;
      final myStamp = mine.lastSeenAt ?? mine.registeredAt;
      if (myStamp != null) {
        final hasNewerOther = snapshot.devices.any((d) {
          if (d.deviceId == _deviceId) return false;
          final otherStamp = d.lastSeenAt ?? d.registeredAt;
          return otherStamp != null && otherStamp.isAfter(myStamp);
        });
        if (hasNewerOther) {
          _handleSessionReplaced();
          return false;
        }
      }
    }

    return true;
  }

  Future<bool> _registerDevice({bool strict = false, int? epoch}) async {
    if (kIsWeb) return true;
    final activeEpoch = epoch ?? _sessionEpoch;
    try {
      await _ensureDeviceIdPersisted();
      if (activeEpoch != _sessionEpoch) return false;
      final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
      final json = await _client.post(
        ApiConstants.devices,
        auth: true,
        body: {
          'deviceId': _deviceId,
          'platform': platform,
          'name': Platform.isIOS ? 'iOS Device' : 'Android Device',
        },
      );
      if (activeEpoch != _sessionEpoch) return false;
      if (json != null && !_validateDevicesResponse(json, epoch: activeEpoch)) {
        if (strict) {
          throw const ApiException(
            status: 401,
            code: 'SESSION_REPLACED',
            message: sessionReplacedMessage,
          );
        }
        return false;
      }
      _lastSessionCheckAt = _now();
      return true;
    } on ApiException catch (e) {
      if (activeEpoch != _sessionEpoch) return false;
      if (e.isSessionReplaced) {
        _handleSessionReplaced();
        if (strict) rethrow;
        return false;
      }
      if (e.isAccountBlocked) {
        _handleAccountBlocked(e);
        if (strict) rethrow;
        return false;
      }
      if (e.status == 409) {
        final msg = _deviceLimitMessage(e);
        _handleDeviceLimitReached(e, requiresAlert: !strict);
        if (strict) {
          throw ApiException(
            status: 409,
            code: e.code ?? 'DEVICE_LIMIT_REACHED',
            message: msg,
          );
        }
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> _syncNotificationPreferences(bool enabled) async {
    try {
      await _client.put(
        ApiConstants.notificationPreferences,
        auth: true,
        body: {'streak': enabled},
      );
    } catch (_) {}
  }

  Future<void> syncPushToken() async {
    if (kIsWeb ||
        !syncPostLoginWithServer ||
        !isAuthenticated ||
        Firebase.apps.isEmpty) {
      return;
    }
    final epoch = _sessionEpoch;
    final pending = _pushTokenSync;
    if (pending != null && pending.epoch == epoch) return pending.future;

    final future = _fetchAndSyncPushToken(epoch);
    _pushTokenSync = (epoch: epoch, future: future);
    try {
      await future;
    } finally {
      if (identical(_pushTokenSync?.future, future)) _pushTokenSync = null;
    }
  }

  Future<void> _fetchAndSyncPushToken(int epoch) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.setAutoInitEnabled(true);
      if (epoch != _sessionEpoch) return;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // APNs registration can finish after Flutter and Firebase initialize.
        var apnsToken = await messaging.getAPNSToken();
        for (var retry = 0; apnsToken == null && retry < 5; retry++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (epoch != _sessionEpoch) return;
          apnsToken = await messaging.getAPNSToken();
        }
        if (apnsToken == null) {
          if (kDebugMode) debugPrint('Push registration waiting for APNs.');
          return;
        }
      }
      if (epoch != _sessionEpoch) return;
      final token = await messaging.getToken();
      if (epoch != _sessionEpoch || token == null || token.isEmpty) return;
      await syncPushTokenValue(token);
    } catch (error) {
      if (kDebugMode) {
        final reason =
            error is FirebaseException ? error.code : error.runtimeType;
        debugPrint('Could not get FCM registration token: $reason');
      }
    }
  }

  /// Registers a fresh or refreshed FCM token for the signed-in user.
  Future<void> syncPushTokenValue(String token) {
    if (!syncPostLoginWithServer ||
        kIsWeb ||
        token.isEmpty ||
        !isAuthenticated) {
      return Future.value();
    }
    final epoch = _sessionEpoch;
    final future = _registerPushTokenValue(token, epoch);
    _pushRegistrations[future] = token;
    return future.whenComplete(() => _pushRegistrations.remove(future));
  }

  Future<void> _registerPushTokenValue(String token, int epoch) async {
    try {
      await _registerDevice();
      if (epoch != _sessionEpoch || !isAuthenticated) return;
      await _client.post(
        ApiConstants.pushTokens,
        auth: true,
        body: {
          'token': token,
          'platform':
              defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID',
          'locale': 'az',
        },
      );
      if (epoch == _sessionEpoch) {
        await _store.write(_fcmTokenKey, token);
      }
    } catch (error) {
      if (kDebugMode) {
        final reason = error is ApiException ? error.status : error.runtimeType;
        debugPrint('Could not register push token with HazırOl: $reason');
      }
    }
  }

  UserProfile _buildUserFromClaims({
    required String accessToken,
    required AuthProviderType provider,
    required String activeTrackId,
    String fallbackEmail = '',
    String? fallbackName,
    String? fallbackSurname,
  }) {
    final claims = JwtClaims.tryParse(accessToken);
    final email = claims?.email ?? fallbackEmail;
    final id = claims?.subject ??
        'usr_${(email.isEmpty ? accessToken : email).hashCode.abs()}';
    var given = claims?.givenName ?? '';
    var family = claims?.familyName ?? '';
    if (given.isEmpty) {
      final full = claims?.fullName ?? '';
      if (full.isNotEmpty) {
        final parts = full.split(RegExp(r'\s+'));
        given = parts.first;
        if (parts.length > 1 && family.isEmpty) {
          family = parts.skip(1).join(' ');
        }
      }
    }
    if (given.isEmpty && (fallbackName?.trim().isNotEmpty ?? false)) {
      given = fallbackName!.trim();
    }
    if (family.isEmpty && (fallbackSurname?.trim().isNotEmpty ?? false)) {
      family = fallbackSurname!.trim();
    }
    if (given.isEmpty) {
      final source = claims?.username ?? email.split('@').first;
      given = source.isEmpty ? 'Dostum' : source;
    }

    return UserProfile(
      id: id,
      name: given,
      surname: family,
      email: email,
      username: claims?.username ?? '',
      provider: provider,
      activeTrackId: activeTrackId,
      streakDays: 1,
      xpPoints: 0,
    );
  }

  // The local release only offers Magistratura, including for restored profiles.
  String _resolveLocalTrackId(String? _) => _defaultLocalTrackId;

  String _prefsKey(String userId) => 'api_prefs_$userId';

  Future<void> _saveOnboardingPrefs(UserProfile profile) async {
    await _store.write(_prefsKey(profile.id), {
      if (profile.activeTrackId.isNotEmpty)
        'activeTrackId': profile.activeTrackId,
      'dailyGoalQuestions': profile.dailyGoalQuestions,
      'diagnosticScorePercent': profile.diagnosticScorePercent,
      'experienceLevel': profile.experienceLevel.name,
      'xpPoints': profile.xpPoints,
      'remindersEnabled': profile.remindersEnabled,
    });
  }

  UserProfile _applySavedPrefs(UserProfile profile) {
    final raw = _store.read<Map<dynamic, dynamic>>(_prefsKey(profile.id));
    if (raw == null) return profile;
    final levelName = raw['experienceLevel'] as String? ?? 'beginner';
    final level = ExperienceLevel.values.firstWhere(
      (l) => l.name == levelName,
      orElse: () => ExperienceLevel.beginner,
    );
    final savedTrack = raw['activeTrackId'] as String?;
    return profile.copyWith(
      activeTrackId: savedTrack != null && savedTrack.isNotEmpty
          ? savedTrack
          : profile.activeTrackId,
      dailyGoalQuestions: (raw['dailyGoalQuestions'] as num?)?.toInt() ??
          profile.dailyGoalQuestions,
      diagnosticScorePercent: (raw['diagnosticScorePercent'] as num?)?.toInt(),
      experienceLevel: level,
      xpPoints: (raw['xpPoints'] as num?)?.toInt() ?? profile.xpPoints,
      remindersEnabled: raw['remindersEnabled'] as bool? ?? false,
    );
  }

  Future<void> _persistUser(UserProfile profile) async {
    final epoch = _sessionEpoch;
    await _store.write(_userKey, profile.toJson());
    if (epoch != _sessionEpoch) return;
    _currentUser = profile;
    notifyListeners();
  }

  Future<void> _clearLocalSession({UserProfile? deletedUser}) async {
    final epoch = ++_sessionEpoch;
    _accessToken = null;
    _refreshToken = null;
    _accessTokenExpiresAt = null;
    _expiryUsesServerClock = false;
    _pendingTokenPersist = false;
    _currentUser = null;
    _rank = null;
    _leagueTier = null;
    _lastSessionCheckAt = null;
    _pendingRegistration = null;
    _pendingLogin = null;
    // A failed Keychain deletion must not skip the remaining credentials or
    // hide a confirmed server-side account deletion from the app shell.
    try {
      await Future.wait([
        for (final key in [
          _accessTokenKey,
          _refreshTokenKey,
          _activeTrackKey,
          _userKey,
          _fcmTokenKey,
          _pendingOtpKey,
        ])
          Future<void>.sync(() => _store.remove(key)),
        if (deletedUser != null) _purgeDeletedProfile(deletedUser),
      ]);
    } catch (error) {
      logIgnoredError('api_auth_repository.clear_local_session', error);
      if (epoch == _sessionEpoch) {
        final status = _sessionMessage ?? 'Sessiya bağlandı.';
        _sessionMessage = '$status Cihazdakı bəzi məlumatları silmək alınmadı.';
      }
    } finally {
      if (epoch == _sessionEpoch) {
        _notifyTokenChanged();
        if (!_disposed) notifyListeners();
      }
    }
  }

  _SavedPendingOtp? _readPendingOtpFor(String email) {
    if (!email.contains('@')) return null;
    final raw = _store.read<Map<dynamic, dynamic>>(_pendingOtpKey);
    if (raw == null) return null;
    final storedEmail = (raw['email'] as String?)?.toLowerCase();
    if (storedEmail != email.trim().toLowerCase()) return null;
    final levelName = raw['experienceLevel'] as String? ?? 'beginner';
    final level = ExperienceLevel.values.firstWhere(
      (l) => l.name == levelName,
      orElse: () => ExperienceLevel.beginner,
    );
    return _SavedPendingOtp(
      trackId: raw['trackId'] as String?,
      dailyGoalQuestions: (raw['dailyGoalQuestions'] as num?)?.toInt() ?? 10,
      diagnosticScorePercent: (raw['diagnosticScorePercent'] as num?)?.toInt(),
      experienceLevel: level,
      initialXp: (raw['initialXp'] as num?)?.toInt() ?? 0,
      remindersEnabled: raw['remindersEnabled'] as bool? ?? false,
    );
  }

  String _generateUsername(String email) {
    final local = email.split('@').first.toLowerCase();
    var clean = local.replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    clean =
        clean.replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    if (clean.length < 3) clean = '${clean}user';
    if (clean.length > 20) {
      clean = clean.substring(0, 20).replaceAll(RegExp(r'^_|_$'), '');
    }
    if (clean.isEmpty) clean = 'user';
    final rng = math.Random.secure();
    final suffix =
        List.generate(5, (_) => rng.nextInt(36).toRadixString(36)).join();
    return '${clean}_$suffix';
  }
}
