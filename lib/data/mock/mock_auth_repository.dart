import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';

/// Local mock implementation of [AuthRepository] backed by [KeyValueStore].
class MockAuthRepository extends ChangeNotifier implements AuthRepository {
  MockAuthRepository({required KeyValueStore store}) : _store = store {
    _loadInitial();
  }

  static const demoOtpCode = '123456';
  static const _userKey = 'v2_user_profile';
  static const _accountsKey = 'v2_registered_accounts';
  static const _defaultTrackId = 'track_mag';

  final KeyValueStore _store;
  UserProfile? _currentUser;
  _PendingAccount? _pendingRegistration;
  final Map<String, _StoredAccount> _accounts = {};

  @override
  Listenable get changes => this;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  bool get isAuthenticated => _currentUser != null;

  @override
  bool get supportsAppleSignIn => true;

  @override
  String? get demoOtpHint => demoOtpCode;

  @override
  String? takeSessionMessage() => null;

  // Local accounts have no server-issued referral code or wallet.
  @override
  Future<({String link, int? diamonds})> getProfileInvite() async =>
      (link: 'https://hazirol.az', diamonds: null);

  void _loadInitial() {
    final accountsRaw = _store.read<Map<dynamic, dynamic>>(_accountsKey);
    if (accountsRaw != null) {
      for (final entry in accountsRaw.entries) {
        final key = entry.key?.toString().toLowerCase();
        final value = entry.value;
        if (key != null && value is Map) {
          _accounts[key] = _StoredAccount.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      }
    }

    final userRaw = _store.read<Map<dynamic, dynamic>>(_userKey);
    if (userRaw != null) {
      _currentUser = UserProfile.fromJson(Map<String, dynamic>.from(userRaw));
    }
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
    if (_accounts.containsKey(normalizedEmail)) {
      return 'Bu e-poçt ilə artıq hesab var. Gəl daxil olaq!';
    }

    _pendingRegistration = _PendingAccount(
      name: name.trim(),
      surname: surname.trim(),
      email: normalizedEmail,
      password: password,
      trackId: trackId,
      diagnosticScorePercent: diagnosticScorePercent,
      dailyGoalQuestions: dailyGoalQuestions ?? 10,
      experienceLevel: experienceLevel ?? ExperienceLevel.beginner,
      initialXp: initialXp ?? 30,
      remindersEnabled: remindersEnabled ?? false,
    );
    return null;
  }

  @override
  Future<bool> verifyOtp({
    required String email,
    required String code,
  }) async {
    if (code.trim() != demoOtpCode) return false;

    final normalizedEmail = email.trim().toLowerCase();
    final pending = _pendingRegistration;
    if (pending == null || pending.email != normalizedEmail) {
      return false;
    }

    final profile = UserProfile(
      id: 'usr_${normalizedEmail.hashCode.abs()}',
      name: pending.name,
      surname: pending.surname,
      email: normalizedEmail,
      provider: AuthProviderType.email,
      activeTrackId: pending.trackId,
      dailyGoalQuestions: pending.dailyGoalQuestions,
      diagnosticScorePercent: pending.diagnosticScorePercent,
      experienceLevel: pending.experienceLevel,
      streakDays: 1,
      xpPoints: pending.initialXp,
      remindersEnabled: pending.remindersEnabled,
    );

    _accounts[normalizedEmail] = _StoredAccount(
      password: pending.password,
      profile: profile,
    );
    _pendingRegistration = null;

    await _persistAccounts();
    await _setCurrentUser(profile);
    return true;
  }

  @override
  Future<void> resendOtp(String email) async {
    // Mock: OTP remains [demoOtpCode].
  }

  @override
  Future<String?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final stored = _accounts[normalizedEmail];

    if (stored != null) {
      if (stored.password != password) {
        return 'E-poçt və ya şifrə uyğun gəlmədi. Bir də yoxla!';
      }
      await _setCurrentUser(stored.profile);
      return null;
    }

    // Friendly local fallback so anyone testing Login directly without prior
    // registration can sign in with any valid email + >=6 char password.
    if (normalizedEmail.contains('@') && password.length >= 6) {
      final rawPrefix = normalizedEmail.split('@').first;
      final cleanName = rawPrefix.isEmpty
          ? 'Dostum'
          : '${rawPrefix[0].toUpperCase()}${rawPrefix.substring(1)}';
      final profile = UserProfile(
        id: 'usr_${normalizedEmail.hashCode.abs()}',
        name: cleanName,
        surname: '',
        email: normalizedEmail,
        provider: AuthProviderType.email,
        activeTrackId: _defaultTrackId,
      );
      _accounts[normalizedEmail] = _StoredAccount(
        password: password,
        profile: profile,
      );
      await _persistAccounts();
      await _setCurrentUser(profile);
      return null;
    }

    return 'E-poçt və ya şifrə uyğun gəlmədi. Bir də yoxla!';
  }

  @override
  Future<void> signInWithGoogle({
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) {
    return _signInSocial(
      id: 'usr_google_demo',
      defaultEmail: 'omar@hazirol.az',
      provider: AuthProviderType.google,
      trackId: trackId,
      diagnosticScorePercent: diagnosticScorePercent,
      dailyGoalQuestions: dailyGoalQuestions,
      experienceLevel: experienceLevel,
      initialXp: initialXp,
      remindersEnabled: remindersEnabled,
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
  }) {
    return _signInSocial(
      id: 'usr_apple_demo',
      defaultEmail: 'apple_user@hazirol.az',
      provider: AuthProviderType.apple,
      trackId: trackId,
      diagnosticScorePercent: diagnosticScorePercent,
      dailyGoalQuestions: dailyGoalQuestions,
      experienceLevel: experienceLevel,
      initialXp: initialXp,
      remindersEnabled: remindersEnabled,
    );
  }

  Future<void> _signInSocial({
    required String id,
    required String defaultEmail,
    required AuthProviderType provider,
    String? trackId,
    int? diagnosticScorePercent,
    int? dailyGoalQuestions,
    ExperienceLevel? experienceLevel,
    int? initialXp,
    bool? remindersEnabled,
  }) async {
    final existing = _currentUser;
    final profile = UserProfile(
      id: id,
      name: existing?.name ?? 'Ömər',
      surname: existing?.surname ?? 'Babayev',
      email: existing?.email.isNotEmpty == true
          ? existing!.email
          : defaultEmail,
      provider: provider,
      activeTrackId: trackId ?? existing?.activeTrackId ?? _defaultTrackId,
      dailyGoalQuestions:
          dailyGoalQuestions ?? existing?.dailyGoalQuestions ?? 10,
      diagnosticScorePercent:
          diagnosticScorePercent ?? existing?.diagnosticScorePercent,
      experienceLevel:
          experienceLevel ?? existing?.experienceLevel ?? ExperienceLevel.beginner,
      streakDays: existing?.streakDays ?? 1,
      xpPoints: initialXp ?? existing?.xpPoints ?? 30,
      remindersEnabled:
          remindersEnabled ?? existing?.remindersEnabled ?? false,
    );
    await _setCurrentUser(profile);
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    // Mock password reset simulation.
  }

  @override
  Future<void> updateActiveTrack(String trackId) async {
    final user = _currentUser;
    if (user == null || user.activeTrackId == trackId) return;
    await _setCurrentUser(user.copyWith(activeTrackId: trackId));
  }

  @override
  Future<void> updateDailyGoal(int dailyGoalQuestions) async {
    final user = _currentUser;
    if (user == null || user.dailyGoalQuestions == dailyGoalQuestions) return;
    await _setCurrentUser(
      user.copyWith(dailyGoalQuestions: dailyGoalQuestions),
    );
  }

  @override
  Future<void> updateRemindersEnabled(bool enabled) async {
    final user = _currentUser;
    if (user == null || user.remindersEnabled == enabled) return;
    await _setCurrentUser(user.copyWith(remindersEnabled: enabled));
  }

  @override
  Future<void> awardLocalXp(int delta) async {
    final user = _currentUser;
    if (user == null || delta <= 0) return;
    await _setCurrentUser(user.copyWith(xpPoints: user.xpPoints + delta));
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await _store.write(_userKey, null);
    notifyListeners();
  }

  Future<void> _setCurrentUser(UserProfile profile) async {
    _currentUser = profile;
    if (profile.provider == AuthProviderType.email &&
        _accounts.containsKey(profile.email)) {
      _accounts[profile.email] = _StoredAccount(
        password: _accounts[profile.email]!.password,
        profile: profile,
      );
      await _persistAccounts();
    }
    await _store.write(_userKey, profile.toJson());
    notifyListeners();
  }

  Future<void> _persistAccounts() async {
    await _store.write(_accountsKey, {
      for (final entry in _accounts.entries) entry.key: entry.value.toJson(),
    });
  }
}

class _PendingAccount {
  const _PendingAccount({
    required this.name,
    required this.surname,
    required this.email,
    required this.password,
    required this.trackId,
    required this.dailyGoalQuestions,
    required this.experienceLevel,
    required this.initialXp,
    required this.remindersEnabled,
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

class _StoredAccount {
  const _StoredAccount({
    required this.password,
    required this.profile,
  });

  final String password;
  final UserProfile profile;

  Map<String, dynamic> toJson() => {
        'password': password,
        'profile': profile.toJson(),
      };

  factory _StoredAccount.fromJson(Map<String, dynamic> json) {
    return _StoredAccount(
      password: json['password'] as String? ?? '',
      profile: UserProfile.fromJson(
        Map<String, dynamic>.from(json['profile'] as Map? ?? const {}),
      ),
    );
  }
}
