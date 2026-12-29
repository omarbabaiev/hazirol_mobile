import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/features/profile/avatar/avatar_style.dart';

part 'social_preferences.dart';

class SocialPerson {
  const SocialPerson({
    required this.userId,
    required this.displayName,
    this.username = '',
    this.name = '',
    this.surname = '',
    this.photoFileId,
    this.avatar,
    this.totalXp = 0,
    this.rankTier,
    this.rankLabel,
    this.isFollowing = false,
    this.followsMe = false,
  });

  final String userId;
  final String displayName;
  final String username;
  final String name;
  final String surname;
  final String? photoFileId;
  final AvatarStyle? avatar;
  final int totalXp;
  final String? rankTier;
  final String? rankLabel;
  final bool isFollowing;
  final bool followsMe;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'İ';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  SocialPerson copyWith({bool? isFollowing}) => SocialPerson(
        userId: userId,
        displayName: displayName,
        username: username,
        name: name,
        surname: surname,
        photoFileId: photoFileId,
        avatar: avatar,
        totalXp: totalXp,
        rankTier: rankTier,
        rankLabel: rankLabel,
        isFollowing: isFollowing ?? this.isFollowing,
        followsMe: followsMe,
      );

  factory SocialPerson.fromJson(Map<String, dynamic> json) {
    final name = jStr(json['name']) ?? '';
    final surname = jStr(json['surname']) ?? '';
    final username = jStr(json['username']) ?? '';
    final joined = '$name $surname'.trim();
    final display = jStr(json['displayName']) ??
        (joined.isNotEmpty
            ? joined
            : username.isNotEmpty
                ? username
                : 'İstifadəçi');
    return SocialPerson(
      userId: jStr(json['userId']) ?? '',
      displayName: display,
      username: username,
      name: name,
      surname: surname,
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
      totalXp: jInt(json['totalXp']),
      rankTier: jStr(json['rankTier']),
      rankLabel: jStr(json['rankLabel']),
      isFollowing: jBool(json['isFollowing']),
      followsMe: jBool(json['followsMe']),
    );
  }
}

class SocialDailyOption {
  const SocialDailyOption(
      {required this.label, required this.text, this.imageUrl});
  final String? imageUrl;
  final String label;
  final String text;

  factory SocialDailyOption.fromJson(Map<String, dynamic> json) =>
      SocialDailyOption(
        label: jStr(json['label'])?.trim() ?? '',
        imageUrl: jStr(json['imageUrl']),
        text: jStr(json['text']) ?? '',
      );
}

class SocialDailyQuestion {
  const SocialDailyQuestion({
    required this.questionId,
    required this.text,
    required this.options,
    this.imageUrl,
    this.bonusXp = 10,
    this.answered = false,
    this.selectedLabel,
    this.correct,
    this.correctLabel,
    this.explanation,
    this.earnedXp = 0,
  });

  final String questionId;
  final String text;
  final String? imageUrl;
  final List<SocialDailyOption> options;
  final int bonusXp;
  final bool answered;
  final String? selectedLabel;
  final bool? correct;
  final String? correctLabel;
  final String? explanation;
  final int earnedXp;

  bool get valid =>
      questionId.trim().isNotEmpty &&
      (text.trim().isNotEmpty || imageUrl?.trim().isNotEmpty == true) &&
      options.length >= 2 &&
      (!answered ||
          (correct != null &&
              options.any((o) => o.label == selectedLabel) &&
              options.any((o) => o.label == correctLabel) &&
              correct == (selectedLabel == correctLabel))) &&
      options.every((o) =>
          o.label.trim().isNotEmpty &&
          o.label.length <= 8 &&
          (o.text.trim().isNotEmpty ||
              o.imageUrl?.trim().isNotEmpty == true)) &&
      options.map((o) => o.label.trim()).toSet().length == options.length;

  factory SocialDailyQuestion.fromJson(Map<String, dynamic> json) =>
      SocialDailyQuestion(
        questionId: jStr(json['questionId']) ?? '',
        text: jStr(json['text']) ?? '',
        imageUrl: jStr(json['imageUrl']),
        options: jList(json['options'], SocialDailyOption.fromJson),
        bonusXp: jInt(json['bonusXp'], 10),
        answered: jBool(json['answered']),
        selectedLabel: jStr(json['selectedLabel']),
        correct: json['correct'] is bool ? json['correct'] as bool : null,
        correctLabel: jStr(json['correctLabel']),
        explanation: jStr(json['explanation']),
        earnedXp: jInt(json['earnedXp']),
      );
}

class SocialPost {
  const SocialPost({
    required this.id,
    required this.type,
    required this.author,
    required this.title,
    this.subject,
    this.value = 0,
    this.kudosCount = 0,
    this.kudosByMe = false,
    this.dailyQuestion,
    this.createdAt,
  });

  final String id;
  final String type;
  final SocialPerson author;
  final String title;
  final String? subject;
  final int value;
  final int kudosCount;
  final bool kudosByMe;
  final SocialDailyQuestion? dailyQuestion;
  final DateTime? createdAt;

  SocialPost copyWith({
    int? kudosCount,
    bool? kudosByMe,
    SocialDailyQuestion? dailyQuestion,
  }) =>
      SocialPost(
        id: id,
        type: type,
        author: author,
        title: title,
        subject: subject,
        value: value,
        kudosCount: kudosCount ?? this.kudosCount,
        kudosByMe: kudosByMe ?? this.kudosByMe,
        dailyQuestion: dailyQuestion ?? this.dailyQuestion,
        createdAt: createdAt,
      );

  factory SocialPost.fromJson(Map<String, dynamic> json) {
    final authorMap = jMap(json['author']);
    final dailyMap = jMap(json['dailyQuestion']);
    return SocialPost(
      id: jStr(json['id']) ?? '',
      type: jStr(json['type']) ?? 'WEEKLY_XP',
      author: authorMap == null
          ? const SocialPerson(userId: '', displayName: 'İstifadəçi')
          : SocialPerson.fromJson(authorMap),
      title: jStr(json['title']) ?? '',
      subject: jStr(json['subject']),
      value: jInt(json['value']),
      kudosCount: jInt(json['kudosCount']),
      kudosByMe: jBool(json['kudosByMe']),
      dailyQuestion:
          dailyMap == null ? null : SocialDailyQuestion.fromJson(dailyMap),
      createdAt: jDate(json['createdAt']),
    );
  }
}

class SocialFeedPage {
  const SocialFeedPage({required this.items, this.nextCursor});
  final List<SocialPost> items;
  final String? nextCursor;
}

class SocialStoryItem {
  const SocialStoryItem({
    required this.id,
    required this.type,
    required this.title,
    this.subject,
    this.value = 0,
    this.seen = false,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String? subject;
  final int value;
  final bool seen;
  final DateTime? createdAt;

  SocialStoryItem copyWith({bool? seen}) => SocialStoryItem(
        id: id,
        type: type,
        title: title,
        subject: subject,
        value: value,
        seen: seen ?? this.seen,
        createdAt: createdAt,
      );

  factory SocialStoryItem.fromJson(Map<String, dynamic> json) =>
      SocialStoryItem(
        id: jStr(json['id']) ?? '',
        type: jStr(json['type']) ?? 'STREAK_MILESTONE',
        title: jStr(json['title']) ?? '',
        subject: jStr(json['subject']),
        value: jInt(json['value']),
        seen: jBool(json['seen']),
        createdAt: jDate(json['createdAt']),
      );
}

class SocialStoryGroup {
  const SocialStoryGroup({
    required this.author,
    required this.allSeen,
    required this.stories,
  });

  final SocialPerson author;
  final bool allSeen;
  final List<SocialStoryItem> stories;

  factory SocialStoryGroup.fromJson(Map<String, dynamic> json) {
    final authorMap = jMap(json['author']);
    return SocialStoryGroup(
      author: authorMap == null
          ? const SocialPerson(userId: '', displayName: 'İstifadəçi')
          : SocialPerson.fromJson(authorMap),
      allSeen: jBool(json['allSeen']),
      stories: jList(json['stories'], SocialStoryItem.fromJson),
    );
  }
}

class SocialActivityItem {
  const SocialActivityItem({
    required this.id,
    required this.kind,
    this.actor,
    this.postId,
    required this.title,
    this.read = false,
    this.createdAt,
  });

  final String id;
  final String kind;
  final SocialPerson? actor;
  final String? postId;
  final String title;
  final bool read;
  final DateTime? createdAt;

  factory SocialActivityItem.fromJson(Map<String, dynamic> json) {
    final actorMap = jMap(json['actor']);
    return SocialActivityItem(
      id: jStr(json['id']) ?? '',
      kind: jStr(json['kind']) ?? 'KUDOS',
      actor: actorMap == null ? null : SocialPerson.fromJson(actorMap),
      postId: jStr(json['postId']),
      title: jStr(json['title']) ?? '',
      read: jBool(json['read']),
      createdAt: jDate(json['createdAt']),
    );
  }
}

class SocialActivityFeed {
  const SocialActivityFeed({required this.unreadCount, required this.items});
  final int unreadCount;
  final List<SocialActivityItem> items;
}

class FollowResult {
  const FollowResult({
    required this.userId,
    required this.isFollowing,
    required this.followerCount,
    required this.followingCount,
  });

  final String userId;
  final bool isFollowing;
  final int followerCount;
  final int followingCount;
}

class PublicTrackSummary {
  const PublicTrackSummary({
    required this.trackId,
    required this.code,
    required this.name,
    this.iconKey = 'graduation',
    this.accentKey = 'general',
    this.isActive = false,
    this.readinessScore,
  });

  final String trackId;
  final String code;
  final String name;
  final String iconKey;
  final String accentKey;
  final bool isActive;
  final int? readinessScore;

  factory PublicTrackSummary.fromJson(Map<String, dynamic> json) =>
      PublicTrackSummary(
        trackId: jStr(json['trackId']) ?? jStr(json['id']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? 'İstiqamət',
        iconKey: jStr(json['iconKey']) ?? 'graduation',
        accentKey: jStr(json['accentKey']) ?? 'general',
        isActive: jBool(json['isActive']),
        readinessScore: jIntOrNull(json['readinessScore']),
      );
}

class PublicWeeklyProgress {
  const PublicWeeklyProgress({
    required this.days,
    required this.targetTotalXp,
    required this.targetDailyXp,
    required this.viewerTotalXp,
    required this.viewerDailyXp,
  });

  final List<String> days;
  final int targetTotalXp;
  final List<int> targetDailyXp;
  final int viewerTotalXp;
  final List<int> viewerDailyXp;

  bool get isValid =>
      days.length == 7 &&
      targetDailyXp.length == 7 &&
      viewerDailyXp.length == 7;

  static PublicWeeklyProgress? tryParse(Object? raw) {
    final map = jMap(raw);
    if (map == null) return null;
    final target = jMap(map['target']);
    final viewer = jMap(map['viewer']);
    if (target == null || viewer == null) return null;
    final days = jStrings(map['days']);
    final targetDaily = _intList(target['dailyXp']);
    final viewerDaily = _intList(viewer['dailyXp']);
    if (days.length != 7 ||
        targetDaily.length != 7 ||
        viewerDaily.length != 7) {
      return null;
    }
    return PublicWeeklyProgress(
      days: days,
      targetTotalXp: jIntOrNull(target['totalXp']) ??
          targetDaily.fold<int>(0, (sum, v) => sum + v),
      targetDailyXp: targetDaily,
      viewerTotalXp: jIntOrNull(viewer['totalXp']) ??
          viewerDaily.fold<int>(0, (sum, v) => sum + v),
      viewerDailyXp: viewerDaily,
    );
  }

  static List<int> _intList(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is num) item.toInt() else 0,
    ];
  }
}

class PublicUserProfile {
  const PublicUserProfile({
    required this.userId,
    required this.displayName,
    this.username = '',
    this.photoFileId,
    this.avatar,
    this.registeredAt,
    this.totalXp = 0,
    this.rankTier,
    this.rankLabel,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.followerCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
    this.followsMe,
    this.isBlocked = false,
    this.profileVisibility = 'PUBLIC',
    this.sharePath,
    this.testsCompleted = 0,
    this.averageScore = 0,
    this.completedTopics = 0,
    this.questionsThisWeek = 0,
    this.achievementsUnlocked,
    this.achievementsTotal,
    this.medals = const [],
    this.activeTracks = const [],
    this.weeklyProgress,
  });

  final String userId;
  final String displayName;
  final String username;
  final String? photoFileId;
  final AvatarStyle? avatar;
  final DateTime? registeredAt;
  final int totalXp;
  final String? rankTier;
  final String? rankLabel;
  final int currentStreak;
  final int longestStreak;
  final int followerCount;
  final int followingCount;
  final bool isFollowing;
  final bool? followsMe;
  final bool isBlocked;
  final String profileVisibility;
  final String? sharePath;
  bool get isPrivate => profileVisibility.toUpperCase() == 'PRIVATE';
  final int testsCompleted;
  final int averageScore;
  final int completedTopics;
  final int questionsThisWeek;
  final int? achievementsUnlocked;
  final int? achievementsTotal;
  final List<String> medals;
  final List<PublicTrackSummary> activeTracks;
  final PublicWeeklyProgress? weeklyProgress;

  PublicTrackSummary? get primaryTrack =>
      activeTracks.where((t) => t.isActive).firstOrNull ??
      activeTracks.firstOrNull;

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    final name = jStr(json['name']) ?? '';
    final surname = jStr(json['surname']) ?? '';
    final username = jStr(json['username']) ?? '';
    final joined = '$name $surname'.trim();
    final stats = jMap(json['stats']);
    final achievements = jMap(json['achievements']);
    return PublicUserProfile(
      userId: jStr(json['userId']) ?? '',
      displayName: jStr(json['displayName']) ??
          (joined.isNotEmpty
              ? joined
              : username.isNotEmpty
                  ? username
                  : 'İstifadəçi'),
      username: username,
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
      registeredAt: jDate(json['registeredAt']),
      totalXp: jInt(json['totalXp']),
      rankTier: jStr(json['rankTier']),
      rankLabel: jStr(json['rankLabel']),
      currentStreak: jInt(json['currentStreak']),
      longestStreak: jInt(json['longestStreak']),
      followerCount: jInt(json['followerCount']),
      followingCount: jInt(json['followingCount']),
      isFollowing: jBool(json['isFollowing']),
      followsMe:
          json['followsMe'] is bool ? json['followsMe'] as bool : null,
      isBlocked: jBool(json['isBlocked']),
      profileVisibility:
          (jStr(json['profileVisibility']) ?? 'PUBLIC').toUpperCase(),
      sharePath: jStr(json['sharePath']) ?? jStr(json['shareUrl']),
      testsCompleted: jInt(stats?['testsCompleted']),
      averageScore: jInt(stats?['averageScore']),
      completedTopics: jInt(stats?['completedTopics']),
      questionsThisWeek: jInt(stats?['questionsThisWeek']),
      achievementsUnlocked: jIntOrNull(achievements?['unlocked']),
      achievementsTotal: jIntOrNull(achievements?['total']),
      medals: jStrings(json['medals']),
      activeTracks: jList(json['activeTracks'], PublicTrackSummary.fromJson),
      weeklyProgress: PublicWeeklyProgress.tryParse(json['weeklyProgress']),
    );
  }
}

class ApiSocialRepository {
  ApiSocialRepository({required ApiClient client}) : _client = client;

  final ApiClient _client;

  Future<SocialFeedPage> getFeed({String? cursor, int size = 20}) async {
    final json = await _client.get(
      ApiConstants.socialFeed,
      auth: true,
      query: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'size': '$size',
      },
    );
    if (json?['items'] is! List) throw const FormatException('Invalid feed');
    final items = jList(json!['items'], SocialPost.fromJson);
    if (items.any((post) =>
        post.id.trim().isEmpty ||
        (post.author.userId.isEmpty && post.type != 'DAILY_QUESTION'))) {
      throw const ApiException(message: 'Paylaşımları oxumaq mümkün olmadı.');
    }
    return SocialFeedPage(
      items: items,
      nextCursor: jStr(json['nextCursor']),
    );
  }

  Future<List<SocialStoryGroup>> getStories() async {
    final list = await _client.getList(ApiConstants.socialStories, auth: true);
    return jList(list, SocialStoryGroup.fromJson);
  }

  Future<void> markStorySeen(String storyId) async {
    await _client.post(ApiConstants.socialStorySeen(storyId), auth: true);
  }

  Future<({bool kudosByMe, int kudosCount})> toggleKudos(String postId) async {
    final json =
        await _client.post(ApiConstants.socialPostKudos(postId), auth: true);
    if (json?['kudosByMe'] is! bool ||
        jIntOrNull(json?['kudosCount']) == null ||
        (json?['postId'] != null && json?['postId'] != postId)) {
      throw const FormatException('Invalid kudos response');
    }
    return (
      kudosByMe: jBool(json?['kudosByMe']),
      kudosCount: jInt(json?['kudosCount']),
    );
  }

  Future<SocialDailyQuestion> answerDailyQuestion(
    String postId,
    String selectedLabel,
  ) async {
    final json = await _client.post(
      ApiConstants.socialPostAnswer(postId),
      auth: true,
      body: {'selectedLabel': selectedLabel},
    );
    if (json == null) {
      throw StateError('Daily question response was empty');
    }
    final question = SocialDailyQuestion.fromJson(json);
    if (!question.valid || !question.answered || question.correct == null) {
      throw const FormatException('Invalid daily answer');
    }
    return question;
  }

  Future<SocialActivityFeed> getActivity({int page = 0, int size = 30}) async {
    final json = await _client.get(
      ApiConstants.socialActivity,
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    if (json == null ||
        json['items'] is! List ||
        jIntOrNull(json['unreadCount']) == null) {
      throw const FormatException('Invalid activity feed');
    }
    return SocialActivityFeed(
      unreadCount: jInt(json['unreadCount']),
      items: jList(json['items'], SocialActivityItem.fromJson),
    );
  }

  Future<void> markActivityRead() async {
    await _client.post(ApiConstants.socialActivityRead, auth: true);
  }

  Future<List<SocialPerson>> getSuggestions() async {
    final list =
        await _client.getList(ApiConstants.socialSuggestions, auth: true);
    return jList(list, SocialPerson.fromJson);
  }

  Future<List<SocialPerson>> searchUsers(
    String query, {
    int page = 0,
    int size = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    final list = await _client.getList(
      ApiConstants.socialUsersSearch,
      auth: true,
      query: {'q': trimmed, 'page': '$page', 'size': '$size'},
    );
    return jList(list, SocialPerson.fromJson);
  }

  final _changingFollow = <String>{};
  Future<FollowResult> follow(String userId) => _setFollowing(userId, true);
  Future<FollowResult> unfollow(String userId) => _setFollowing(userId, false);

  Future<FollowResult> _setFollowing(String userId, bool follow) async {
    if (!_changingFollow.add(userId)) {
      throw const ApiException(message: 'Əvvəlki sorğu hələ tamamlanmayıb.');
    }
    try {
      final path = ApiConstants.socialUserFollow(userId);
      final json = follow
          ? await _client.post(path, auth: true)
          : await _client.delete(path, auth: true);
      if (json == null ||
          json['isFollowing'] is! bool ||
          (json['userId'] != null && json['userId'] != userId)) {
        throw const FormatException('Invalid follow response');
      }
      return FollowResult(
          userId: userId,
          isFollowing: jBool(json['isFollowing']),
          followerCount: jInt(json['followerCount']),
          followingCount: jInt(json['followingCount']));
    } finally {
      _changingFollow.remove(userId);
    }
  }

  Future<List<SocialPerson>> getFollowers(
    String userId, {
    int page = 0,
    int size = 30,
  }) async {
    final list = await _client.getList(
      ApiConstants.socialUserFollowers(userId),
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, SocialPerson.fromJson);
  }

  Future<List<SocialPerson>> getFollowing(
    String userId, {
    int page = 0,
    int size = 30,
  }) async {
    final list = await _client.getList(
      ApiConstants.socialUserFollowing(userId),
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, SocialPerson.fromJson);
  }

  Future<PublicUserProfile> getPublicProfile(String userId) async {
    final json =
        await _client.get(ApiConstants.publicProfile(userId), auth: true);
    if (json == null) {
      throw StateError('Public profile response was empty');
    }
    final profile = PublicUserProfile.fromJson(json);
    if (profile.userId.isEmpty || profile.userId != userId) {
      throw const FormatException('Profile ID mismatch');
    }
    return profile;
  }

  Future<void> blockUser(String userId) async {
    await _client.post(ApiConstants.socialUserBlock(userId), auth: true);
  }

  Future<void> unblockUser(String userId) async {
    await _client.delete(ApiConstants.socialUserBlock(userId), auth: true);
  }

  Future<List<BlockedUser>> getBlockedUsers() async {
    final list = await _client.getList(ApiConstants.socialBlocks, auth: true);
    return jList(list, BlockedUser.fromJson);
  }

  Future<void> muteUser(String userId) async {
    await _client.put(ApiConstants.socialUserMute(userId), auth: true);
  }

  Future<void> unmuteUser(String userId) async {
    await _client.delete(ApiConstants.socialUserMute(userId), auth: true);
  }

  Future<List<MutedUser>> getMutedUsers() async {
    final list = await _client.getList(ApiConstants.socialMutes, auth: true);
    return jList(list, MutedUser.fromJson);
  }

  Future<List<String>> getHiddenSuggestions() async {
    final list =
        await _client.getList(ApiConstants.socialSuggestionsHidden, auth: true);
    return list.map((e) => e.toString()).toList();
  }

  Future<void> hideSuggestion(String userId) async {
    await _client.put(ApiConstants.socialSuggestionHidden(userId), auth: true);
  }

  Future<void> restoreSuggestion(String userId) async {
    await _client.delete(ApiConstants.socialSuggestionHidden(userId),
        auth: true);
  }

  Future<SocialPost?> getPost(String postId) async {
    final json =
        await _client.get(ApiConstants.socialPost(postId), auth: true);
    return json == null ? null : SocialPost.fromJson(json);
  }

  Future<({bool kudosByMe, int kudosCount})> setKudos(
    String postId, {
    required bool given,
  }) async {
    final json = given
        ? await _client.put(ApiConstants.socialPostKudos(postId), auth: true)
        : await _client.delete(ApiConstants.socialPostKudos(postId),
            auth: true);
    return (
      kudosByMe: jBool(json?['kudosByMe'], given),
      kudosCount: jInt(json?['kudosCount']),
    );
  }

  Future<({List<String> readIds, int unreadCount})> markActivityReadBatch(
    List<String> eventIds,
  ) async {
    if (eventIds.isEmpty) {
      return (readIds: const <String>[], unreadCount: 0);
    }
    final json = await _client.post(
      ApiConstants.socialActivityReadBatch,
      auth: true,
      body: {'eventIds': eventIds},
    );
    return (
      readIds: jStrings(json?['readIds']),
      unreadCount: jInt(json?['unreadCount']),
    );
  }

  Future<void> reportUser(
    String userId, {
    required String reasonCode,
    required String source,
    String? targetPostId,
    String? note,
  }) async {
    final trimmed = note?.trim();
    await _client.post(
      ApiConstants.socialUserReport(userId),
      auth: true,
      body: {
        'reasonCode': reasonCode,
        'source': source,
        if (targetPostId != null && targetPostId.isNotEmpty)
          'targetPostId': targetPostId,
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      },
    );
  }
}

class BlockedUser {
  const BlockedUser({
    required this.userId,
    required this.displayName,
    this.username = '',
    this.photoFileId,
    this.avatar,
    this.blockedAt,
  });

  final String userId;
  final String displayName;
  final String username;
  final String? photoFileId;
  final AvatarStyle? avatar;
  final DateTime? blockedAt;

  factory BlockedUser.fromJson(Map<String, dynamic> json) {
    final username = jStr(json['username']) ?? '';
    return BlockedUser(
      userId: jStr(json['userId']) ?? '',
      displayName: jStr(json['displayName']) ??
          (username.isNotEmpty ? username : 'İstifadəçi'),
      username: username,
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
      blockedAt: jDate(json['blockedAt']),
    );
  }
}

class MutedUser {
  const MutedUser({
    required this.userId,
    required this.displayName,
    this.username = '',
    this.photoFileId,
    this.avatar,
    this.mutedAt,
  });

  final String userId;
  final String displayName;
  final String username;
  final String? photoFileId;
  final AvatarStyle? avatar;
  final DateTime? mutedAt;

  factory MutedUser.fromJson(Map<String, dynamic> json) {
    final username = jStr(json['username']) ?? '';
    return MutedUser(
      userId: jStr(json['userId']) ?? '',
      displayName: jStr(json['displayName']) ??
          (username.isNotEmpty ? username : 'İstifadəçi'),
      username: username,
      photoFileId:
          jStr(json['photoFileId']) ?? jStr(json['profilePhotoFileId']),
      avatar: AvatarStyle.tryParse(json['avatar']),
      mutedAt: jDate(json['mutedAt']),
    );
  }
}
