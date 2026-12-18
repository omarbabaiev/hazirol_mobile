import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

class SubjectOverviewData {
  const SubjectOverviewData({
    required this.subjectId,
    required this.code,
    required this.name,
    required this.totalTopics,
    required this.completedTopics,
    required this.answeredCount,
    required this.accuracyPct,
  });

  final String subjectId;
  final String code;
  final String name;
  final int totalTopics;
  final int completedTopics;
  final int answeredCount;
  final double accuracyPct;

  factory SubjectOverviewData.fromJson(Map<String, dynamic> json) =>
      SubjectOverviewData(
        subjectId: jStr(json['subjectId']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        totalTopics: jInt(json['totalTopics']),
        completedTopics: jInt(json['completedTopics']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
      );
}

class TopicProgressData {
  const TopicProgressData({
    required this.topicId,
    required this.subjectId,
    required this.name,
    required this.ordinal,
    required this.bestQuizScorePct,
    required this.lastQuizScorePct,
    required this.quizAttempts,
    required this.answeredCount,
    required this.accuracyPct,
    required this.completed,
    required this.strength,
  });

  final String topicId;
  final String subjectId;
  final String name;
  final int ordinal;
  final double? bestQuizScorePct;
  final double? lastQuizScorePct;
  final int quizAttempts;
  final int answeredCount;
  final double accuracyPct;
  final bool completed;
  final String strength;

  factory TopicProgressData.fromJson(Map<String, dynamic> json) =>
      TopicProgressData(
        topicId: jStr(json['topicId']) ?? '',
        subjectId: jStr(json['subjectId']) ?? '',
        name: jStr(json['name']) ?? '',
        ordinal: jInt(json['ordinal']),
        bestQuizScorePct: jDoubleOrNull(json['bestQuizScorePct']),
        lastQuizScorePct: jDoubleOrNull(json['lastQuizScorePct']),
        quizAttempts: jInt(json['quizAttempts']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
        completed: jBool(json['completed']),
        strength: jStr(json['strength']) ?? 'NOT_STARTED',
      );
}

class HomeContinueCardData {
  const HomeContinueCardData({
    required this.kind,
    this.attemptId,
    this.quizId,
    this.format,
    required this.title,
    this.subjectId,
    this.topicId,
    required this.questionCount,
    required this.answeredCount,
  });

  final String kind;
  final String? attemptId;
  final String? quizId;
  final String? format;
  final String title;
  final String? subjectId;
  final String? topicId;
  final int questionCount;
  final int answeredCount;

  factory HomeContinueCardData.fromJson(Map<String, dynamic> json) =>
      HomeContinueCardData(
        kind: jStr(json['kind']) ?? '',
        attemptId: jStr(json['attemptId']),
        quizId: jStr(json['quizId']),
        format: jStr(json['format']),
        title: jStr(json['title']) ?? '',
        subjectId: jStr(json['subjectId']),
        topicId: jStr(json['topicId']),
        questionCount: jInt(json['questionCount']),
        answeredCount: jInt(json['answeredCount']),
      );
}

class ApiProgressRepository extends ChangeNotifier
    implements ProgressRepository {
  ApiProgressRepository({
    required ApiClient client,
    required AuthRepository auth,
    DateTime Function()? now,
  })  : _client = client,
        _auth = auth,
        _now = now ?? DateTime.now {
    _lastSessionKey = _sessionKey;
    _auth.changes.addListener(_onAuthChanged);
    if (_auth.isAuthenticated) {
      unawaited(syncRemote());
    }
  }

  final ApiClient _client;
  final AuthRepository _auth;
  final DateTime Function() _now;

  final Map<String, QuizProgressRecord> _records = {};
  final Map<String, SubjectOverviewData> _subjectOverviews = {};
  final Map<String, List<TopicProgressData>> _subjectTopics = {};

  String? _lastSessionKey;
  int _completedAttemptsCount = 0;
  int _dailySolvedCount = 0;
  String? _lastSubjectId;
  String? _lastTopicId;
  HomeContinueCardData? _continueCard;
  Future<void>? _syncInFlight;
  String? _syncSessionKey;
  String? _syncedSessionAttempted;
  bool _hasSyncedHistory = false;

  String? get _sessionKey {
    final user = _auth.currentUser;
    if (user == null) return null;
    return '${user.id}:${user.activeTrackId}';
  }

  @override
  Listenable get changes => this;

  bool get hasSyncedHistory => _hasSyncedHistory;
  HomeContinueCardData? get continueCard => _continueCard;
  SubjectOverviewData? overviewForSubject(String subjectId) =>
      _subjectOverviews[subjectId];
  List<TopicProgressData>? cachedTopicsForSubject(String subjectId) =>
      _subjectTopics[subjectId];

  void _onAuthChanged() {
    final nextKey = _sessionKey;
    if (nextKey == _lastSessionKey) return;
    _lastSessionKey = nextKey;

    _records.clear();
    _subjectOverviews.clear();
    _subjectTopics.clear();
    _completedAttemptsCount = 0;
    _dailySolvedCount = 0;
    _lastSubjectId = null;
    _lastTopicId = null;
    _continueCard = null;
    _syncedSessionAttempted = null;
    _hasSyncedHistory = false;
    notifyListeners();

    if (nextKey != null && _auth.isAuthenticated) {
      unawaited(syncRemote());
    }
  }

  @override
  void dispose() {
    _auth.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  QuizProgressRecord? getQuizProgress(String quizId) => _records[quizId];

  @override
  int getCompletedQuizzesCount() {
    final distinct = _records.values.where((r) => r.attemptsCount > 0).length;
    if (distinct > 0 || _hasSyncedHistory) return distinct;
    return _completedAttemptsCount;
  }

  @override
  int getDailySolvedCount() => _dailySolvedCount;

  @override
  String? getLastSubjectId() => _lastSubjectId;

  @override
  String? getLastTopicId() => _lastTopicId;

  @override
  Future<void> saveQuizResult(QuizAttemptResult result) async {
    final prev = _records[result.quizId];
    _records[result.quizId] = QuizProgressRecord(
      quizId: result.quizId,
      bestScorePercent:
          math.max(prev?.bestScorePercent ?? 0, result.scorePercent),
      earnedStars: math.max(prev?.earnedStars ?? 0, result.earnedStars),
      attemptsCount: (prev?.attemptsCount ?? 0) + 1,
      updatedAt: _now(),
    );
    _completedAttemptsCount = math.max(_completedAttemptsCount, _records.length);
    _dailySolvedCount += result.correctCount + result.wrongCount;
    _lastSubjectId = result.subjectId;
    _lastTopicId = result.topicId;

    await syncRemote(subjectId: result.subjectId, force: true);
    if (_auth is ApiAuthRepository) {
      unawaited(_auth.refreshGamificationSnapshot());
    }
  }

  Future<void> ensureOverviewSynced() async {
    if (!_auth.isAuthenticated) return;
    final currentKey = _sessionKey;
    if (currentKey == null || _syncedSessionAttempted == currentKey) return;
    await syncRemote();
  }

  Future<void> syncRemote({String? subjectId, bool force = false}) async {
    if (!_auth.isAuthenticated) return;
    final expectedKey = _sessionKey;
    if (expectedKey == null) return;

    while (!force && _syncInFlight != null) {
      final activeSyncKey = _syncSessionKey;
      await _syncInFlight;
      if (_sessionKey != expectedKey) return;
      if (activeSyncKey == expectedKey) {
        if (subjectId != null) {
          await loadSubjectTopics(subjectId);
        }
        return;
      }
    }

    _syncedSessionAttempted = expectedKey;
    _syncSessionKey = expectedKey;
    final future = _performSync(expectedKey, subjectId: subjectId);
    _syncInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_syncInFlight, future)) {
        _syncInFlight = null;
        _syncSessionKey = null;
      }
    }
  }

  Future<void> _performSync(String expectedKey, {String? subjectId}) async {
    if (_auth is ApiAuthRepository) {
      await _auth.waitUntilBootstrapped();
      if (_sessionKey != expectedKey) return;
    }
    await Future.wait([
      _fetchOverview(expectedKey),
      _fetchTodayStatistics(expectedKey),
      _fetchHistory(expectedKey),
      _fetchHome(expectedKey),
      if (subjectId != null)
        loadSubjectTopics(subjectId, expectedKey: expectedKey),
    ]);
    if (_sessionKey != expectedKey) return;
    notifyListeners();
  }

  Future<void> _fetchOverview(String expectedKey) async {
    try {
      final json = await _client.get(ApiConstants.progressOverview, auth: true);
      if (json == null || _sessionKey != expectedKey) return;
      final list = jList(json['subjects'], SubjectOverviewData.fromJson);
      _subjectOverviews
        ..clear()
        ..addEntries(list.map((s) => MapEntry(s.subjectId, s)));
    } catch (_) {}
  }

  Future<void> _fetchTodayStatistics(String expectedKey) async {
    try {
      final json = await _client.get(
        ApiConstants.progressStatistics,
        auth: true,
        query: const {'days': '1'},
      );
      if (json == null || _sessionKey != expectedKey) return;
      final bakuTodayStr = _bakuTodayDateKey();
      final localTodayStr = _localTodayDateKey();
      final days = json['days'];
      var todayAnswered = 0;
      if (days is List) {
        Map<String, dynamic>? matched;
        for (final item in days) {
          final map = jMap(item);
          final day = map == null ? null : jStr(map['day']);
          if (day == bakuTodayStr || day == localTodayStr) {
            matched = map;
            break;
          }
        }
        if (matched != null) {
          todayAnswered = jInt(matched['answeredCount']);
        }
      } else {
        todayAnswered = jInt(json['answeredCount']);
      }
      _dailySolvedCount = todayAnswered;
    } catch (_) {}
  }

  Future<void> _fetchHistory(String expectedKey) async {
    try {
      const pageSize = 100;
      const maxPages = 10;
      final allRaw = <dynamic>[];

      for (var page = 0; page < maxPages; page++) {
        final chunk = await _client.getList(
          ApiConstants.attemptsHistory,
          auth: true,
          query: {'page': '$page', 'size': '$pageSize'},
        );
        if (_sessionKey != expectedKey) return;
        allRaw.addAll(chunk);
        if (chunk.length < pageSize) break;
      }

      if (_sessionKey != expectedKey) return;
      _records.clear();
      _completedAttemptsCount = allRaw.length;
      String? newestSubject;
      String? newestTopic;

      for (final raw in allRaw) {
        final item = jMap(raw);
        if (item == null) continue;
        final quizId = jStr(item['quizId']);
        final subjectId = jStr(item['subjectId']);
        final topicId = jStr(item['topicId']);
        newestSubject ??= subjectId;
        newestTopic ??= topicId;
        if (quizId == null) continue;

        final score = jDouble(item['scorePct']).round().clamp(0, 100);
        final stars = QuizAttemptResult.starsForScore(score);
        final finishedAt = jDate(item['finishedAt']) ?? _now();
        final prev = _records[quizId];

        _records[quizId] = QuizProgressRecord(
          quizId: quizId,
          bestScorePercent: math.max(prev?.bestScorePercent ?? 0, score),
          earnedStars: math.max(prev?.earnedStars ?? 0, stars),
          attemptsCount: (prev?.attemptsCount ?? 0) + 1,
          updatedAt: prev != null && prev.updatedAt.isAfter(finishedAt)
              ? prev.updatedAt
              : finishedAt,
        );
      }

      _lastSubjectId ??= newestSubject;
      _lastTopicId ??= newestTopic;
      _hasSyncedHistory = true;
    } catch (_) {}
  }

  Future<HomeContinueCardData?> fetchHome() async {
    final expectedKey = _sessionKey;
    if (expectedKey == null) return null;
    await _fetchHome(expectedKey);
    return _continueCard;
  }

  Future<void> _fetchHome(String expectedKey) async {
    try {
      final json = await _client.get(ApiConstants.mobileHome, auth: true);
      if (json == null || _sessionKey != expectedKey) return;
      final cardMap = jMap(json['continueCard']);
      _continueCard =
          cardMap == null ? null : HomeContinueCardData.fromJson(cardMap);
      if (_continueCard?.subjectId != null) {
        _lastSubjectId = _continueCard!.subjectId;
      }
      if (_continueCard?.topicId != null) {
        _lastTopicId = _continueCard!.topicId;
      }
    } catch (_) {}
  }

  Future<List<TopicProgressData>> loadSubjectTopics(
    String subjectId, {
    String? expectedKey,
  }) async {
    final scopeKey = expectedKey ?? _sessionKey;
    if (scopeKey == null) return const [];
    try {
      final list = await _client.getList(
        ApiConstants.progressSubjectTopics(subjectId),
        auth: true,
      );
      if (_sessionKey != scopeKey) return const [];
      final parsed = jList(list, TopicProgressData.fromJson)
        ..sort((a, b) => a.ordinal.compareTo(b.ordinal));
      _subjectTopics[subjectId] = parsed;
      return parsed;
    } catch (_) {
      return _subjectTopics[subjectId] ?? const [];
    }
  }

  String _bakuTodayDateKey() {
    final baku = _now().toUtc().add(const Duration(hours: 4));
    final month = baku.month.toString().padLeft(2, '0');
    final day = baku.day.toString().padLeft(2, '0');
    return '${baku.year}-$month-$day';
  }

  String _localTodayDateKey() {
    final dt = _now();
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }
}
