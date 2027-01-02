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
    this.mutualFriendsCount = 0,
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
  final int mutualFriendsCount;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'İ';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  SocialPerson copyWith({bool? isFollowing, int? mutualFriendsCount}) =>
      SocialPerson(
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
        mutualFriendsCount: mutualFriendsCount ?? this.mutualFriendsCount,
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
      mutualFriendsCount: jInt(json['mutualFriendsCount']),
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
    this.subjectId,
    this.topicId,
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
  final String? subjectId;
  final String? topicId;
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
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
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
    this.subjectId,
    this.topicId,
    this.value = 0,
    this.kudosCount = 0,
    this.kudosByMe = false,
    this.myReaction,
    this.reactionCounts = const {},
    this.commentCount = 0,
    this.dailyQuestion,
    this.createdAt,
  });

  final String id;
  final String type;
  final SocialPerson author;
  final String title;
  final String? subject;
  final String? subjectId;
  final String? topicId;
  final int value;
  final int kudosCount;
  final bool kudosByMe;
  final String? myReaction;
  final Map<String, int> reactionCounts;
  final int commentCount;
  final SocialDailyQuestion? dailyQuestion;
  final DateTime? createdAt;

  SocialPost copyWith({
    int? kudosCount,
    bool? kudosByMe,
    Object? myReaction = _unset,
    Map<String, int>? reactionCounts,
    int? commentCount,
    SocialDailyQuestion? dailyQuestion,
  }) =>
      SocialPost(
        id: id,
        type: type,
        author: author,
        title: title,
        subject: subject,
        subjectId: subjectId,
        topicId: topicId,
        value: value,
        kudosCount: kudosCount ?? this.kudosCount,
        kudosByMe: kudosByMe ?? this.kudosByMe,
        myReaction: identical(myReaction, _unset)
            ? this.myReaction
            : myReaction as String?,
        reactionCounts: reactionCounts ?? this.reactionCounts,
        commentCount: commentCount ?? this.commentCount,
        dailyQuestion: dailyQuestion ?? this.dailyQuestion,
        createdAt: createdAt,
      );

  static const _unset = Object();

  static Map<String, int> _parseReactionCounts(Object? raw) {
    final map = jMap(raw);
    if (map == null || map.isEmpty) return const {};
    return {
      for (final entry in map.entries)
        if (jInt(entry.value) > 0) entry.key: jInt(entry.value),
    };
  }

  static Map<String, int> _parseReactionCountsFromJson(
    Map<String, dynamic>? json,
  ) {
    if (json == null) return const {};
    final primary = _parseReactionCounts(json['reactionCounts']);
    if (primary.isNotEmpty) return primary;
    return _parseReactionCounts(json['reactions']);
  }

  factory SocialPost.fromJson(Map<String, dynamic> json) {
    final authorMap = jMap(json['author']);
    final dailyMap = jMap(json['dailyQuestion']);
    final liked = jBool(json['kudosByMe']);
    final reaction = jStr(json['myReaction']) ?? (liked ? 'LOVE' : null);
    final counts = _parseReactionCountsFromJson(json);
    return SocialPost(
      id: jStr(json['id']) ?? '',
      type: jStr(json['type']) ?? 'WEEKLY_XP',
      author: authorMap == null
          ? const SocialPerson(userId: '', displayName: 'İstifadəçi')
          : SocialPerson.fromJson(authorMap),
      title: jStr(json['title']) ?? '',
      subject: jStr(json['subject']),
      subjectId: jStr(json['subjectId']),
      topicId: jStr(json['topicId']),
      value: jInt(json['value']),
      kudosCount: jInt(json['kudosCount']),
      kudosByMe: liked,
      myReaction: liked ? reaction : null,
      reactionCounts: counts,
      commentCount: jInt(json['commentCount']),
      dailyQuestion:
          dailyMap == null ? null : SocialDailyQuestion.fromJson(dailyMap),
      createdAt: jDate(json['createdAt']),
    );
  }
}

class SocialComment {
  const SocialComment({
    required this.id,
    required this.postId,
    required this.author,
    required this.text,
    this.createdAt,
    this.canDelete = false,
  });

  final String id;
  final String postId;
  final SocialPerson author;
  final String text;
  final DateTime? createdAt;
  final bool canDelete;

  factory SocialComment.fromJson(Map<String, dynamic> json) {
    final authorMap = jMap(json['author']);
    return SocialComment(
      id: jStr(json['id']) ?? '',
      postId: jStr(json['postId']) ?? '',
      author: authorMap == null
          ? const SocialPerson(userId: '', displayName: 'İstifadəçi')
          : SocialPerson.fromJson(authorMap),
      text: jStr(json['text']) ?? jStr(json['body']) ?? '',
      createdAt: jDate(json['createdAt']),
      canDelete: jBool(json['canDelete']),
    );
  }
}

class FriendStreakItem {
  const FriendStreakItem({
    required this.id,
    required this.partner,
    required this.status,
    this.isIncomingRequest = false,
    this.streakCount = 0,
    this.meDoneToday = false,
    this.partnerDoneToday = false,
    this.canNudge = false,
  });

  final String id;
  final SocialPerson partner;
  final String status;
  final bool isIncomingRequest;
  final int streakCount;
  final bool meDoneToday;
  final bool partnerDoneToday;
  final bool canNudge;

  bool get isActive => status == 'ACTIVE';
  bool get isPending => status == 'PENDING';

  factory FriendStreakItem.fromJson(Map<String, dynamic> json) {
    final partnerMap = jMap(json['partner']);
    return FriendStreakItem(
      id: jStr(json['id']) ?? '',
      partner: partnerMap == null
          ? const SocialPerson(userId: '', displayName: 'Dost')
          : SocialPerson.fromJson(partnerMap),
      status: (jStr(json['status']) ?? 'PENDING').toUpperCase(),
      isIncomingRequest: jBool(json['isIncomingRequest']),
      streakCount: jInt(json['streakCount']),
      meDoneToday: jBool(json['meDoneToday']),
      partnerDoneToday: jBool(json['partnerDoneToday']),
      canNudge: jBool(json['canNudge']),
    );
  }
}

class SocialFeedHead {
  const SocialFeedHead({
    this.latestPostId,
    this.latestPostedAt,
    this.unreadCount = 0,
  });

  final String? latestPostId;
  final DateTime? latestPostedAt;
  final int unreadCount;

  factory SocialFeedHead.fromJson(Map<String, dynamic> json) => SocialFeedHead(
        latestPostId: jStr(json['latestPostId']),
        latestPostedAt: jDate(json['latestPostedAt']),
        unreadCount: jInt(json['unreadCount']),
      );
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
    this.mutualFriendsCount = 0,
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
  final int mutualFriendsCount;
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
      mutualFriendsCount: jInt(json['mutualFriendsCount']),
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

  Future<PublicUserProfile> getPublicProfileByUsername(String username) async {
    final normalized = username.trim().replaceFirst(RegExp('^@'), '');
    final json = await _client.get(
      ApiConstants.publicProfileByUsername(normalized),
      auth: true,
    );
    if (json == null) {
      throw StateError('Public profile response was empty');
    }
    final profile = PublicUserProfile.fromJson(json);
    if (profile.userId.isEmpty) {
      throw const FormatException('Invalid profile response');
    }
    return profile;
  }

  Future<SocialConfig> getSocialConfig() async {
    final json = await _client.get(ApiConstants.socialConfig, auth: true);
    if (json == null) return const SocialConfig();
    return SocialConfig.fromJson(json);
  }

  Future<List<ContactMatch>> matchContacts(List<String> phoneHashes) async {
    final unique = phoneHashes
        .map((h) => h.trim().toLowerCase())
        .where((h) => RegExp(r'^[0-9a-f]{64}$').hasMatch(h))
        .toSet()
        .toList();
    if (unique.isEmpty) return const [];
    final results = <ContactMatch>[];
    for (var i = 0; i < unique.length; i += 500) {
      final chunk = unique.sublist(
        i,
        i + 500 > unique.length ? unique.length : i + 500,
      );
      final list = await _client.postList(
        ApiConstants.socialContactsMatch,
        auth: true,
        body: {'phoneHashes': chunk},
      );
      results.addAll(jList(list, ContactMatch.fromJson));
    }
    return results;
  }

  Future<PhoneStatus> getPhoneStatus() async {
    final json = await _client.get(ApiConstants.userMePhone, auth: true);
    if (json == null) return const PhoneStatus();
    return PhoneStatus.fromJson(json);
  }

  Future<PhoneStatus> setPhoneDiscoverable(bool discoverable) async {
    final json = await _client.patch(
      ApiConstants.userMePhoneDiscoverability,
      auth: true,
      body: {'contactDiscoverable': discoverable},
    );
    if (json == null) throw const FormatException('Invalid phone status');
    return PhoneStatus.fromJson(json);
  }

  Future<PhoneStatus> unlinkPhone() async {
    final json = await _client.delete(ApiConstants.userMePhone, auth: true);
    if (json == null) return const PhoneStatus();
    return PhoneStatus.fromJson(json);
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

  Future<SocialFeedHead> getFeedHead() async {
    final json = await _client.get(ApiConstants.socialFeedHead, auth: true);
    if (json == null) throw const FormatException('Invalid feed head');
    return SocialFeedHead.fromJson(json);
  }

  Future<SocialPost> shareQuestionToFeed({
    required String questionId,
    String? quizTitle,
  }) async {
    final trimmed = quizTitle?.trim();
    final json = await _client.post(
      ApiConstants.socialPostShareQuestion,
      auth: true,
      body: {
        'questionId': questionId,
        if (trimmed != null && trimmed.isNotEmpty) 'quizTitle': trimmed,
      },
    );
    if (json == null) throw const FormatException('Invalid shared question');
    return SocialPost.fromJson(json);
  }

  Future<SocialPost?> getPost(String postId) async {
    final json =
        await _client.get(ApiConstants.socialPost(postId), auth: true);
    return json == null ? null : SocialPost.fromJson(json);
  }

  Future<
      ({
        bool kudosByMe,
        int kudosCount,
        String? myReaction,
        Map<String, int> reactionCounts,
      })> setKudos(
    String postId, {
    required bool given,
    String? reaction,
  }) async {
    final code = reaction?.trim().toUpperCase();
    final putPath = code != null && code.isNotEmpty
        ? '${ApiConstants.socialPostKudos(postId)}?reaction=${Uri.encodeQueryComponent(code)}'
        : ApiConstants.socialPostKudos(postId);
    final json = given
        ? await _client.put(putPath, auth: true)
        : await _client.delete(ApiConstants.socialPostKudos(postId),
            auth: true);
    final liked = jBool(json?['kudosByMe'], given);
    return (
      kudosByMe: liked,
      kudosCount: jInt(json?['kudosCount']),
      myReaction: liked ? (jStr(json?['myReaction']) ?? code ?? 'LOVE') : null,
      reactionCounts: SocialPost._parseReactionCountsFromJson(json),
    );
  }

  Future<List<SocialComment>> getComments(
    String postId, {
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.socialPostComments(postId),
      auth: true,
      query: {'page': '$page', 'size': '$size'},
    );
    return jList(list, SocialComment.fromJson);
  }

  Future<SocialComment> addComment(String postId, String text) async {
    final json = await _client.post(
      ApiConstants.socialPostComments(postId),
      auth: true,
      body: {'text': text.trim()},
    );
    if (json == null) throw const FormatException('Invalid comment response');
    return SocialComment.fromJson(json);
  }

  Future<void> deleteComment(String postId, String commentId) async {
    await _client.delete(
      ApiConstants.socialPostComment(postId, commentId),
      auth: true,
    );
  }

  Future<List<FriendStreakItem>> getFriendStreaks() async {
    final list =
        await _client.getList(ApiConstants.socialFriendStreaks, auth: true);
    return jList(list, FriendStreakItem.fromJson);
  }

  Future<FriendStreakItem> inviteFriendStreak(String userId) async {
    final json = await _client.post(
      ApiConstants.socialFriendStreakInvite(userId),
      auth: true,
    );
    if (json == null) throw const FormatException('Invalid friend streak');
    return FriendStreakItem.fromJson(json);
  }

  Future<FriendStreakItem> acceptFriendStreak(String streakId) async {
    final json = await _client.post(
      ApiConstants.socialFriendStreakAccept(streakId),
      auth: true,
    );
    if (json == null) throw const FormatException('Invalid friend streak');
    return FriendStreakItem.fromJson(json);
  }

  Future<void> endFriendStreak(String streakId) async {
    await _client.delete(
      ApiConstants.socialFriendStreak(streakId),
      auth: true,
    );
  }

  Future<void> nudgeFriendStreak(String streakId) async {
    await _client.post(
      ApiConstants.socialFriendStreakNudge(streakId),
      auth: true,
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

  Future<String> getFeedAudience() async {
    final json =
        await _client.get(ApiConstants.socialPreferences, auth: true);
    return (jStr(json?['feedAudience']) ?? 'FOLLOWERS').toUpperCase();
  }

  Future<String> setFeedAudience(String feedAudience) async {
    final json = await _client.patch(
      ApiConstants.socialPreferences,
      auth: true,
      body: {'feedAudience': feedAudience.trim().toUpperCase()},
    );
    return (jStr(json?['feedAudience']) ?? feedAudience).toUpperCase();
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

class SocialConfig {
  const SocialConfig({
    this.publicProfileEnabled = true,
    this.weeklyComparisonChartEnabled = true,
    this.publicProfileQrEnabled = true,
    this.contactDiscoveryEnabled = true,
  });

  final bool publicProfileEnabled;
  final bool weeklyComparisonChartEnabled;
  final bool publicProfileQrEnabled;
  final bool contactDiscoveryEnabled;

  factory SocialConfig.fromJson(Map<String, dynamic> json) => SocialConfig(
        publicProfileEnabled: jBool(json['publicProfileEnabled'], true),
        weeklyComparisonChartEnabled:
            jBool(json['weeklyComparisonChartEnabled'], true),
        publicProfileQrEnabled: jBool(json['publicProfileQrEnabled'], true),
        contactDiscoveryEnabled: jBool(json['contactDiscoveryEnabled'], true),
      );
}

class ContactMatch {
  const ContactMatch({required this.phoneHash, required this.person});

  final String phoneHash;
  final SocialPerson person;

  factory ContactMatch.fromJson(Map<String, dynamic> json) {
    final personMap = jMap(json['person']);
    return ContactMatch(
      phoneHash: (jStr(json['phoneHash']) ?? '').toLowerCase(),
      person: personMap == null
          ? const SocialPerson(userId: '', displayName: 'İstifadəçi')
          : SocialPerson.fromJson(personMap),
    );
  }
}

class PhoneStatus {
  const PhoneStatus({
    this.verified = false,
    this.maskedLast4,
    this.verifiedAt,
    this.contactDiscoverable = true,
  });

  final bool verified;
  final String? maskedLast4;
  final DateTime? verifiedAt;
  final bool contactDiscoverable;

  factory PhoneStatus.fromJson(Map<String, dynamic> json) => PhoneStatus(
        verified: jBool(json['verified']),
        maskedLast4: jStr(json['maskedLast4']),
        verifiedAt: jDate(json['verifiedAt']),
        contactDiscoverable: jBool(json['contactDiscoverable'], true),
      );
}
