import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

enum AuthProviderType { email, google, apple, guest }

enum ExperienceLevel { beginner, intermediate, advanced }

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.surname,
    required this.email,
    required this.provider,
    required this.activeTrackId,
    this.registeredAt,
    this.followerCount,
    this.followingCount,
    this.username = '',
    this.dailyGoalQuestions = 10,
    this.diagnosticScorePercent,
    this.experienceLevel = ExperienceLevel.beginner,
    this.streakDays = 1,
    this.longestStreak = 0,
    this.xpPoints = 30,
    this.remindersEnabled = false,
    this.avatar,
    this.profilePhotoFileId,
  });

  final String id;
  final String name;
  final String surname;
  final String email;
  final AuthProviderType provider;
  final String activeTrackId;
  final DateTime? registeredAt;
  final int? followerCount;
  final int? followingCount;
  final String username;
  final int dailyGoalQuestions;
  final int? diagnosticScorePercent;
  final ExperienceLevel experienceLevel;
  final int streakDays;
  final int longestStreak;
  final int xpPoints;
  final bool remindersEnabled;
  final AvatarStyle? avatar;
  final String? profilePhotoFileId;

  // A local guest keeps the same progress namespace after registering.
  String get accountKey => id.startsWith('local_guest_')
      ? id
      : provider == AuthProviderType.email
          ? 'email_${email.trim().toLowerCase()}'
          : '${provider.name}_$id';

  String get displayName => name.trim().isEmpty ? 'Dostum' : name.trim();

  String get fullName {
    final joined = '$name $surname'.trim();
    return joined.isEmpty ? displayName : joined;
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? surname,
    String? email,
    AuthProviderType? provider,
    String? activeTrackId,
    DateTime? registeredAt,
    int? followerCount,
    int? followingCount,
    String? username,
    int? dailyGoalQuestions,
    int? diagnosticScorePercent,
    ExperienceLevel? experienceLevel,
    int? streakDays,
    int? longestStreak,
    int? xpPoints,
    bool? remindersEnabled,
    AvatarStyle? avatar,
    String? profilePhotoFileId,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      surname: surname ?? this.surname,
      email: email ?? this.email,
      provider: provider ?? this.provider,
      activeTrackId: activeTrackId ?? this.activeTrackId,
      registeredAt: registeredAt ?? this.registeredAt,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      username: username ?? this.username,
      dailyGoalQuestions: dailyGoalQuestions ?? this.dailyGoalQuestions,
      diagnosticScorePercent:
          diagnosticScorePercent ?? this.diagnosticScorePercent,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      streakDays: streakDays ?? this.streakDays,
      longestStreak: longestStreak ?? this.longestStreak,
      xpPoints: xpPoints ?? this.xpPoints,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      avatar: avatar ?? this.avatar,
      profilePhotoFileId: profilePhotoFileId ?? this.profilePhotoFileId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'surname': surname,
        'email': email,
        'provider': provider.name,
        'activeTrackId': activeTrackId,
        if (registeredAt != null)
          'registeredAt': registeredAt!.toIso8601String(),
        if (followerCount != null) 'followerCount': followerCount,
        if (followingCount != null) 'followingCount': followingCount,
        'username': username,
        'dailyGoalQuestions': dailyGoalQuestions,
        'diagnosticScorePercent': diagnosticScorePercent,
        'experienceLevel': experienceLevel.name,
        'streakDays': streakDays,
        'longestStreak': longestStreak,
        'xpPoints': xpPoints,
        'remindersEnabled': remindersEnabled,
        if (avatar != null) 'avatar': avatar!.toJson(),
        if (profilePhotoFileId != null && profilePhotoFileId!.isNotEmpty)
          'profilePhotoFileId': profilePhotoFileId,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final providerName = json['provider'] as String? ?? 'email';
    final provider = AuthProviderType.values.firstWhere(
      (p) => p.name == providerName,
      orElse: () => AuthProviderType.email,
    );
    final levelName = json['experienceLevel'] as String? ?? 'beginner';
    final level = ExperienceLevel.values.firstWhere(
      (l) => l.name == levelName,
      orElse: () => ExperienceLevel.beginner,
    );
    final rawPhotoId = json['profilePhotoFileId'] as String?;
    return UserProfile(
      id: json['id'] as String? ?? 'usr_local',
      name: json['name'] as String? ?? 'İstifadəçi',
      surname: json['surname'] as String? ?? '',
      email: json['email'] as String? ?? '',
      provider: provider,
      activeTrackId: json['activeTrackId'] as String? ?? 'track_mag',
      registeredAt: DateTime.tryParse(json['registeredAt']?.toString() ?? ''),
      followerCount: (json['followerCount'] as num?)?.toInt(),
      followingCount: (json['followingCount'] as num?)?.toInt(),
      username: json['username'] as String? ?? '',
      dailyGoalQuestions: (json['dailyGoalQuestions'] as num?)?.toInt() ?? 10,
      diagnosticScorePercent: (json['diagnosticScorePercent'] as num?)?.toInt(),
      experienceLevel: level,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 1,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      xpPoints: (json['xpPoints'] as num?)?.toInt() ?? 30,
      remindersEnabled: json['remindersEnabled'] as bool? ?? false,
      avatar: AvatarStyle.tryParse(json['avatar']),
      profilePhotoFileId:
          rawPhotoId != null && rawPhotoId.isNotEmpty ? rawPhotoId : null,
    );
  }
}
