import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/core/network/jwt_claims.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

typedef GoogleIdTokenFetcher = Future<String?> Function();

class ApiAuthRepository extends ChangeNotifier implements AuthRepository {
  ApiAuthRepository({
    required KeyValueStore store,
    GoogleIdTokenFetcher? googleIdTokenFetcher,
    http.Client? httpClient,
    this.syncPostLoginWithServer = true,
  })  : _store = store,
        _googleIdTokenFetcher = googleIdTokenFetcher {
    _deviceId = _loadOrCreateDeviceId();
    _client = ApiClient(
      tokenProvider: () => _accessToken,
      trackIdProvider: () => _currentUser?.activeTrackId,
      deviceIdProvider: () => _deviceId,
      tokenRefresher: _refreshTokens,
      onSessionExpired: _handleSessionExpired,
      onSessionReplaced: _handleSessionReplaced,
      httpClient: httpClient,
    );
    _restoreSession();
  }

  static const _defaultLocalTrackId = 'track_mag';

  static const _accessTokenKey = 'api_access_token';
  static const _refreshTokenKey = 'api_refresh_token';
  static const _activeTrackKey = 'api_active_track_id';
  static const _userKey = 'api_user_profile';
  static const _deviceIdKey = 'api_device_id';
  static const _fcmTokenKey = 'api_fcm_token';
  static const _pendingOtpKey = 'api_pending_otp';

  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final KeyValueStore _store;
  final GoogleIdTokenFetcher? _googleIdTokenFetcher;
  final bool syncPostLoginWithServer;
  late final ApiClient _client;
  late final String _deviceId;

  String? _accessToken;
  String? _refreshToken;
  UserProfile? _currentUser;
  String? _sessionMessage;
  _PendingRegistration? _pendingRegistration;
  _PendingLogin? _pendingLogin;
  Future<bool>? _refreshInFlight;
  Completer<void>? _bootstrapCompleter;
  int _sessionEpoch = 0;
  int _preferencesSeq = 0;

  ApiClient get client => _client;
  String? get accessToken => _accessToken;
  String? get cachedFcmToken => _store.read<String>(_fcmTokenKey);

  @override
  bool get supportsAppleSignIn => false;

  Future<void> waitUntilBootstrapped() =>
      _bootstrapCompleter?.future ?? Future.value();

  @override
  Listenable get changes => this;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  bool get isAuthenticated => _currentUser != null && (_refreshToken?.isNotEmpty == true || _accessToken?.isNotEmpty == true);

  @override
  String? get demoOtpHint => null;

  @override
  String? takeSessionMessage() {
    final msg = _sessionMessage;
    _sessionMessage = null;
    return msg;
  }

  @override
  Future<({String link, int? diamonds})> getProfileInvite() async {
    Map<String, dynamic>? referral;
    try {
      referral = await _client.get('/billing/referral', auth: true);
    } on ApiException catch (error) {
      // The versioned API may return just the code instead of a full link.
      if (error.status != 404) rethrow;
      referral = await _client.get(ApiConstants.billingReferral, auth: true);
    }

    final link = _inviteLink(referral);
    int? diamonds;
    try {
      final wallet = await _client.get('/wallet', auth: true);
      final balance = wallet?['balance'];
      if (balance is num) diamonds = balance.toInt();
    } on ApiException {
      // The optional balance must not prevent a valid invitation.
    }
    return (link: link, diamonds: diamonds);
  }

  static String _inviteLink(Map<String, dynamic>? referral) {
    final raw = referral?['link'];
    final uri = raw is String ? Uri.tryParse(raw.trim()) : null;
    final pattern = RegExp(r'^[A-Za-z0-9]{1,32}$');
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'hazirol.az' &&
        uri.userInfo.isEmpty &&
        uri.pathSegments.length == 2 &&
        uri.pathSegments.first == 'i' &&
        pattern.hasMatch(uri.pathSegments.last)) {
      return uri.toString();
    }
    final code = referral?['code'];
    if (code is String && pattern.hasMatch(code.trim())) {
      return 'https://hazirol.az/i/${code.trim()}';
    }
    throw const ApiException(message: 'Dəvət linki alınmadı');
  }

  String _loadOrCreateDeviceId() {
    final existing = _store.read<String>(_deviceIdKey);
    if (existing != null &&
        existing.isNotEmpty &&
        existing.length <= 128 &&
        _uuidRegex.hasMatch(existing)) {
      return existing;
    }
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final generated =
        '${bytes.sublist(0, 4).map(hex).join()}-'
        '${bytes.sublist(4, 6).map(hex).join()}-'
        '${bytes.sublist(6, 8).map(hex).join()}-'
        '${bytes.sublist(8, 10).map(hex).join()}-'
        '${bytes.sublist(10, 16).map(hex).join()}';
    _store.write(_deviceIdKey, generated);
    return generated;
  }

  void _restoreSession() {
    _accessToken = _store.read<String>(_accessTokenKey);
    _refreshToken = _store.read<String>(_refreshTokenKey);
    if ((_accessToken == null || _accessToken!.isEmpty) &&
        (_refreshToken == null || _refreshToken!.isEmpty)) {
      return;
    }

    final savedUserRaw = _store.read<Map<dynamic, dynamic>>(_userKey);
    if (savedUserRaw != null) {
      var restored = UserProfile.fromJson(Map<String, dynamic>.from(savedUserRaw));
      if (!syncPostLoginWithServer) {
        final localTrack = _resolveLocalTrackId(restored.activeTrackId);
        restored = _applySavedPrefs(restored).copyWith(activeTrackId: localTrack);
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
      final claims = JwtClaims.tryParse(_accessToken);
      final exp = claims?.expiresAt;
      if (_accessToken == null ||
          _accessToken!.isEmpty ||
          exp == null ||
          exp.isBefore(DateTime.now().add(const Duration(seconds: 30)))) {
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
          final resolvedLocal = _resolveLocalTrackId(_currentUser!.activeTrackId);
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
      await _syncGamificationSnapshot(epoch: epoch);
      if (epoch != _sessionEpoch) return;
      unawaited(_pullNotificationPreferences(epoch: epoch));
      unawaited(_syncPushToken());
    } catch (_) {
      // Transient network issues must not drop an active session on startup.
    } finally {
      _completeBootstrap();
    }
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
      final nextAccess = jStr(json['accessToken']);
      final nextRefresh = jStr(json['refreshToken']) ?? refresh;
      if (nextAccess == null || nextAccess.isEmpty) return false;
      if (epoch != _sessionEpoch) return false;

      _accessToken = nextAccess;
      _refreshToken = nextRefresh;
      await _store.write(_accessTokenKey, nextAccess);
      await _store.write(_refreshTokenKey, nextRefresh);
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

  void _handleSessionExpired() {
    if (!isAuthenticated || _sessionMessage != null) return;
    _sessionMessage = 'Sessiya bitdi. Yenidən daxil olun.';
    unawaited(_clearLocalSession());
  }

  void _handleSessionReplaced() {
    if (!isAuthenticated &&
        _sessionMessage == 'Hesabınıza başqa cihazdan daxil olundu.') {
      return;
    }
    _sessionMessage = 'Hesabınıza başqa cihazdan daxil olundu.';
    unawaited(_clearLocalSession());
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

      final accessToken = jStr(json['accessToken']) ?? '';
      final refreshToken = jStr(json['refreshToken']) ?? '';
      if (accessToken.isEmpty) {
        return 'Giriş tokeni alınmadı.';
      }

      final storedPending = _readPendingOtpFor(login);
      final resolvedTrackPref = preferredTrackId ?? storedPending?.trackId;
      final resolvedPrefs = onboardingPrefs ?? storedPending?.toOnboardingPrefs();

      await _completeLogin(
        accessToken: accessToken,
        refreshToken: refreshToken,
        provider: provider,
        fallbackEmail: login.contains('@') ? login : '',
        fallbackName: fallbackName,
        fallbackSurname: fallbackSurname,
        preferredTrackId: resolvedTrackPref,
        applyPreferredToExisting:
            applyPreferredToExisting || storedPending != null,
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

    final accessToken = jStr(json['accessToken']) ?? '';
    final refreshToken = jStr(json['refreshToken']) ?? '';
    if (accessToken.isEmpty) {
      throw const ApiException(message: 'Giriş tokeni alınmadı.');
    }

    await _completeLogin(
      accessToken: accessToken,
      refreshToken: refreshToken,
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
    final updated = user.copyWith(dailyGoalQuestions: dailyGoalQuestions);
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
    await _syncNotificationPreferences(enabled);
  }

  @override
  Future<void> awardLocalXp(int delta) async {
    final user = _currentUser;
    if (user == null || delta <= 0) return;
    final updated = user.copyWith(xpPoints: user.xpPoints + delta);
    await _saveOnboardingPrefs(updated);
    await _persistUser(updated);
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

    await Future.wait([
      if (fcmToken != null &&
          fcmToken.isNotEmpty &&
          access != null &&
          access.isNotEmpty)
        _client
            .delete(
              ApiConstants.pushTokens,
              query: {'token': fcmToken},
              headers: baseHeaders,
              auth: false,
              timeout: logoutTimeout,
            )
            .catchError((Object _) => null),
      if (refresh != null && refresh.isNotEmpty)
        _client
            .post(
              ApiConstants.logout,
              headers: {
                ...baseHeaders,
                'Refresh-Token': refresh,
              },
              auth: false,
              timeout: logoutTimeout,
            )
            .catchError((Object _) => null),
    ]);
  }

  Future<void> _completeLogin({
    required String accessToken,
    required String refreshToken,
    required AuthProviderType provider,
    String fallbackEmail = '',
    String? fallbackName,
    String? fallbackSurname,
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
    _OnboardingPrefs? onboardingPrefs,
  }) async {
    final epoch = ++_sessionEpoch;
    _pendingRegistration = null;
    _pendingLogin = null;
    await _store.remove(_pendingOtpKey);
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    await _store.write(_accessTokenKey, accessToken);
    await _store.write(_refreshTokenKey, refreshToken);
    if (epoch != _sessionEpoch) return;

    var profile = _buildUserFromClaims(
      accessToken: accessToken,
      provider: provider,
      activeTrackId: '',
      fallbackEmail: fallbackEmail,
      fallbackName: fallbackName,
      fallbackSurname: fallbackSurname,
    );

    if (!syncPostLoginWithServer) {
      final savedPrefs = _applySavedPrefs(profile);
      final localTrack = _resolveLocalTrackId(
        preferredTrackId ??
            (savedPrefs.activeTrackId.isNotEmpty
                ? savedPrefs.activeTrackId
                : _store.read<String>(_activeTrackKey)),
      );
      if (onboardingPrefs != null) {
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
      remindersEnabled: onboardingPrefs?.remindersEnabled,
      epoch: epoch,
    );
    if (epoch != _sessionEpoch) return;
    notifyListeners();
  }

  Future<void> _syncAfterAuth({
    String? preferredTrackId,
    bool applyPreferredToExisting = false,
    bool? remindersEnabled,
    int? epoch,
  }) async {
    final activeEpoch = epoch ?? _sessionEpoch;
    await _registerDevice();
    if (activeEpoch != _sessionEpoch) return;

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

    await _syncGamificationSnapshot(epoch: activeEpoch);
    if (activeEpoch != _sessionEpoch) return;

    if (remindersEnabled != null) {
      unawaited(_syncNotificationPreferences(remindersEnabled));
    } else {
      unawaited(_pullNotificationPreferences(epoch: activeEpoch));
    }
    unawaited(_syncPushToken());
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
      final enabled = jBool(json['study'], _currentUser!.remindersEnabled) ||
          jBool(json['streak'], _currentUser!.remindersEnabled);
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
          await _client.put(ApiConstants.myTrackActive(active.trackId), auth: true);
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

  Future<void> _syncGamificationSnapshot({int? epoch}) async {
    final activeEpoch = epoch ?? _sessionEpoch;
    try {
      final json = await _client.get(ApiConstants.gamificationProfile, auth: true);
      if (activeEpoch != _sessionEpoch || json == null || _currentUser == null) {
        return;
      }
      final totalXp = jInt(json['totalXp'], _currentUser!.xpPoints);
      final streak = jInt(json['currentStreak'], _currentUser!.streakDays);
      final normalizedStreak = streak < 0 ? 0 : streak;
      final longest = jInt(json['longestStreak'], _currentUser!.longestStreak);
      if (longest != _currentUser!.longestStreak ||
          totalXp != _currentUser!.xpPoints ||
          normalizedStreak != _currentUser!.streakDays) {
        _currentUser = _currentUser!.copyWith(
          xpPoints: totalXp,
          longestStreak: longest,
          streakDays: normalizedStreak,
        );
        await _store.write(_userKey, _currentUser!.toJson());
        if (activeEpoch == _sessionEpoch) {
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> _registerDevice() async {
    if (kIsWeb) return;
    try {
      final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
      await _client.post(
        ApiConstants.devices,
        auth: true,
        body: {
          'deviceId': _deviceId,
          'platform': platform,
          'name': Platform.isIOS ? 'iOS Device' : 'Android Device',
        },
      );
    } catch (_) {}
  }

  Future<void> _syncNotificationPreferences(bool enabled) async {
    try {
      await _client.put(
        ApiConstants.notificationPreferences,
        auth: true,
        body: {'streak': enabled, 'study': enabled},
      );
    } catch (_) {}
  }

  Future<void> _syncPushToken() async {
    if (kIsWeb) return;
    if (Firebase.apps.isEmpty) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await syncPushTokenValue(token);
    } catch (_) {}
  }

  /// Registers a fresh or refreshed FCM token for the signed-in user.
  Future<void> syncPushTokenValue(String token) async {
    if (kIsWeb || token.isEmpty || !isAuthenticated) {
      return;
    }
    final epoch = _sessionEpoch;
    try {
      await _registerDevice();
      if (epoch != _sessionEpoch || !isAuthenticated) return;
      await _client.post(
        ApiConstants.pushTokens,
        auth: true,
        body: {
          'token': token,
          'platform': Platform.isIOS ? 'IOS' : 'ANDROID',
          'locale': 'az',
        },
      );
      if (epoch == _sessionEpoch) {
        await _store.write(_fcmTokenKey, token);
      }
    } catch (_) {}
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
      dailyGoalQuestions:
          (raw['dailyGoalQuestions'] as num?)?.toInt() ?? profile.dailyGoalQuestions,
      diagnosticScorePercent:
          (raw['diagnosticScorePercent'] as num?)?.toInt(),
      experienceLevel: level,
      xpPoints: (raw['xpPoints'] as num?)?.toInt() ?? profile.xpPoints,
      remindersEnabled: raw['remindersEnabled'] as bool? ?? false,
    );
  }

  Future<void> _persistUser(UserProfile profile) async {
    _currentUser = profile;
    await _store.write(_userKey, profile.toJson());
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    _sessionEpoch++;
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;
    _pendingRegistration = null;
    _pendingLogin = null;
    await _store.remove(_accessTokenKey);
    await _store.remove(_refreshTokenKey);
    await _store.remove(_activeTrackKey);
    await _store.remove(_userKey);
    await _store.remove(_fcmTokenKey);
    await _store.remove(_pendingOtpKey);
    notifyListeners();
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
      diagnosticScorePercent:
          (raw['diagnosticScorePercent'] as num?)?.toInt(),
      experienceLevel: level,
      initialXp: (raw['initialXp'] as num?)?.toInt() ?? 0,
      remindersEnabled: raw['remindersEnabled'] as bool? ?? false,
    );
  }

  String _generateUsername(String email) {
    final local = email.split('@').first.toLowerCase();
    var clean = local.replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    clean = clean.replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    if (clean.length < 3) clean = '${clean}user';
    if (clean.length > 20) {
      clean = clean.substring(0, 20).replaceAll(RegExp(r'^_|_$'), '');
    }
    if (clean.isEmpty) clean = 'user';
    final rng = math.Random.secure();
    final suffix = List.generate(5, (_) => rng.nextInt(36).toRadixString(36)).join();
    return '${clean}_$suffix';
  }
}

class _SavedPendingOtp {
  const _SavedPendingOtp({
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.trackId,
    this.diagnosticScorePercent,
  });

  final String? trackId;
  final int dailyGoalQuestions;
  final int? diagnosticScorePercent;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;

  _OnboardingPrefs toOnboardingPrefs() => _OnboardingPrefs(
        dailyGoalQuestions: dailyGoalQuestions,
        diagnosticScorePercent: diagnosticScorePercent,
        experienceLevel: experienceLevel,
        initialXp: initialXp,
        remindersEnabled: remindersEnabled,
      );
}

class _PendingRegistration {
  const _PendingRegistration({
    required this.name,
    required this.surname,
    required this.email,
    required this.password,
    required this.trackId,
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.diagnosticScorePercent,
  });

  final String name;
  final String surname;
  final String email;
  final String password;
  final String trackId;
  final int dailyGoalQuestions;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;
  final int? diagnosticScorePercent;
}

class _PendingLogin {
  const _PendingLogin({required this.email, required this.password});
  final String email;
  final String password;
}

class _OnboardingPrefs {
  const _OnboardingPrefs({
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.remindersEnabled,
    this.initialXp = 0,
    this.diagnosticScorePercent,
  });

  final int dailyGoalQuestions;
  final int? diagnosticScorePercent;
  final ExperienceLevel experienceLevel;
  final int initialXp;
  final bool remindersEnabled;
}

class _TrackEnrollmentDto {
  const _TrackEnrollmentDto({required this.trackId, required this.active});
  final String trackId;
  final bool active;

  factory _TrackEnrollmentDto.fromJson(Map<String, dynamic> json) =>
      _TrackEnrollmentDto(
        trackId: jStr(json['trackId']) ?? '',
        active: jBool(json['active']),
      );
}

class _CatalogTrackDto {
  const _CatalogTrackDto({
    required this.id,
    required this.code,
    required this.name,
    required this.ordinal,
  });
  final String id;
  final String code;
  final String name;
  final int ordinal;

  factory _CatalogTrackDto.fromJson(Map<String, dynamic> json) =>
      _CatalogTrackDto(
        id: jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}
