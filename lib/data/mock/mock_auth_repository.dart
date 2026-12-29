import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

/// Local mock implementation of [AuthRepository] backed by [KeyValueStore].
class MockAuthRepository extends ChangeNotifier implements AuthRepository {
  MockAuthRepository({required KeyValueStore store}) : _store = store {
    _loadInitial();
  }

  static const demoOtpCode = '123456';
  static const _guestKey = 'local_guest_profile';
  static const _userKey = 'v2_user_profile';
  static const _accountsKey = 'v2_registered_accounts';
  static const _socialKeys = {
    AuthProviderType.google: 'local_google_profile',
    AuthProviderType.apple: 'local_apple_profile',
  };
  static final protectedKeys = {
    _guestKey,
    _userKey,
    _accountsKey,
    ..._socialKeys.values
  };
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

  bool get hasGuest => _store.read<Map>(_guestKey) != null;

  Future<void> resumeGuest() async {
    final saved = _store.read<Map>(_guestKey);
    if (saved != null) {
      await _setCurrentUser(
          UserProfile.fromJson(Map<String, dynamic>.from(saved)));
    }
  }

  Future<void> continueAsGuest({
    required String trackId,
    required int dailyGoalQuestions,
    required int diagnosticScorePercent,
    required int initialXp,
    required ExperienceLevel experienceLevel,
    required bool remindersEnabled,
  }) async {
    if (hasGuest) return resumeGuest();
    final now = DateTime.now();
    await _setCurrentUser(UserProfile(
        id: 'local_guest_${now.microsecondsSinceEpoch}',
        registeredAt: now,
        name: 'Qonaq',
        surname: '',
        email: '',
        provider: AuthProviderType.guest,
        activeTrackId: trackId,
        dailyGoalQuestions: dailyGoalQuestions,
        diagnosticScorePercent: diagnosticScorePercent,
        experienceLevel: experienceLevel,
        xpPoints: initialXp,
        remindersEnabled: remindersEnabled));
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

    final guest =
        _currentUser?.provider == AuthProviderType.guest ? _currentUser : null;
    final profile = guest?.copyWith(
            name: pending.name,
            surname: pending.surname,
            email: normalizedEmail,
            provider: AuthProviderType.email) ??
        UserProfile(
          registeredAt: DateTime.now(),
          followerCount: 0,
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
    if (guest != null) await _store.remove(_guestKey);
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
        registeredAt: DateTime.now(),
        followerCount: 0,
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
    final saved = _store.read<Map>(_socialKeys[provider]!);
    if (saved != null) {
      final restored = UserProfile.fromJson(Map<String, dynamic>.from(saved));
      if (restored.id == id && restored.provider == provider) {
        await _setCurrentUser(restored);
        return;
      }
    }
    final profile = UserProfile(
      id: id,
      registeredAt: DateTime.now(),
      name: 'Ömər',
      surname: 'Babayev',
      email: defaultEmail,
      provider: provider,
      activeTrackId: trackId ?? _defaultTrackId,
      dailyGoalQuestions: dailyGoalQuestions ?? 10,
      diagnosticScorePercent: diagnosticScorePercent,
      experienceLevel: experienceLevel ?? ExperienceLevel.beginner,
      streakDays: 1,
      xpPoints: initialXp ?? 30,
      remindersEnabled: remindersEnabled ?? false,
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
  Future<void> updateProfile(
      {required String name,
      required String surname,
      required String username}) async {
    final user = _currentUser;
    if (user == null) return;
    await _setCurrentUser(
        user.copyWith(name: name, surname: surname, username: username));
  }

  @override
  Future<void> updateAvatar(AvatarStyle style) async {
    final user = _currentUser;
    if (user == null || user.avatar == style) return;
    await _setCurrentUser(user.copyWith(avatar: style));
  }

  Future<void> deleteLocalAccount(String expectedAccount) async {
    final user = _currentUser;
    if (user == null || user.accountKey != expectedAccount) {
      throw StateError('Account changed');
    }
    final key = user.accountKey;
    if (user.provider == AuthProviderType.guest) await _store.remove(_guestKey);
    final legacy = _store.read<String>('v3_progress_owner') == key;
    final prefix = legacy ? '' : '$key:';
    final tracks = {
      user.activeTrackId,
      for (final item in (_store.read<List>('course_history_${user.id}') ?? const []))
        if (item is String && item.isNotEmpty) item,
    };
    for (final entry in [
      for (final suffix in [
        'practice_v4',
        'question_reports',
        'v2_quiz_progress',
        'v2_daily_solved_date',
        'v2_daily_solved_count',
        'v2_last_subject_id',
        'v2_last_topic_id'
      ])
        '$prefix$suffix',
      if (legacy) 'v3_progress_owner',
      if (_socialKeys[user.provider] case final socialKey?) socialKey,
      'v1_energy_$key',
      'v3_rewards_$key',
      'achievements_v1_$key',
      AvatarStyle.key(user.id),
      StudyPreferences.key(user.id),
      'profile.following.${user.id}',
      'profile.hiddenSuggestions.${user.id}',
      'social.visibility.${user.id}',
      'serverOffersPush.${user.id}',
      'serverStudyPush.${user.id}',
      'course_history_${user.id}',
      for (final trackId in tracks) ...[
        'weekly_changes:$key|$trackId',
        'league_changes:$key|$trackId',
      ],
    ]) {
      await _store.remove(entry);
    }
    if (user.provider == AuthProviderType.email) {
      _accounts.remove(user.email.trim().toLowerCase());
      await _persistAccounts();
    }
    if (_currentUser?.accountKey == key) await _clearSession();
  }

  @override
  Future<void> logout() async {
    // Upgrade an active session created before separate provider profiles.
    final user = _currentUser;
    final key = _socialKeys[user?.provider];
    if (user != null && key != null && _store.read<Map>(key) == null) {
      await _store.write(key, user.toJson());
    }
    await _clearSession();
  }

  Future<void> _clearSession() async {
    _currentUser = null;
    await _store.write(_userKey, null);
    notifyListeners();
  }

  Future<void> _setCurrentUser(UserProfile profile) async {
    if (profile.provider == AuthProviderType.guest) {
      await _store.write(_guestKey, profile.toJson());
    }
    final socialKey = _socialKeys[profile.provider];
    if (socialKey != null) await _store.write(socialKey, profile.toJson());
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
