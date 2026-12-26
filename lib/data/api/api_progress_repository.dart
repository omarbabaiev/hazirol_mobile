import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/core/network/api_client.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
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
    this.progressPct = 0,
    this.completed = false,
  });

  final String subjectId;
  final String code;
  final String name;
  final int totalTopics;
  final int completedTopics;
  final int answeredCount;
  final double accuracyPct;
  final int progressPct;
  final bool completed;

  Map<String, dynamic> toJson() => {
        'subjectId': subjectId,
        'code': code,
        'name': name,
        'totalTopics': totalTopics,
        'completedTopics': completedTopics,
        'answeredCount': answeredCount,
        'accuracyPct': accuracyPct,
        'progressPct': progressPct,
        'completed': completed,
      };

  factory SubjectOverviewData.fromJson(Map<String, dynamic> json) =>
      SubjectOverviewData(
        subjectId: jStr(json['subjectId']) ?? '',
        code: jStr(json['code']) ?? '',
        name: jStr(json['name']) ?? '',
        totalTopics: jInt(json['totalTopics']),
        completedTopics: jInt(json['completedTopics']),
        answeredCount: jInt(json['answeredCount']),
        accuracyPct: jDouble(json['accuracyPct']),
        progressPct: jInt(json['progressPct']),
        completed: jBool(json['completed']),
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

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'subjectId': subjectId,
        'name': name,
        'ordinal': ordinal,
        if (bestQuizScorePct != null) 'bestQuizScorePct': bestQuizScorePct,
        if (lastQuizScorePct != null) 'lastQuizScorePct': lastQuizScorePct,
        'quizAttempts': quizAttempts,
        'answeredCount': answeredCount,
        'accuracyPct': accuracyPct,
        'completed': completed,
        'strength': strength,
      };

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
    implements ProgressRepository, DailyRecordSource {
  ApiProgressRepository({
    required ApiClient client,
    required AuthRepository auth,
    KeyValueStore? store,
    DateTime Function()? now,
  })  : _client = client,
        _auth = auth,
        _store = store,
        _now = now ?? DateTime.now {
    _lastSessionKey = _sessionKey;
    if (_lastSessionKey != null) {
      _hydrateCache(_lastSessionKey!);
    }
    _auth.changes.addListener(_onAuthChanged);
    if (_auth.isAuthenticated) {
      unawaited(syncRemote());
    }
  }

  static String _cacheKey(String sessionKey) => 'api_progress_cache_$sessionKey';

  final ApiClient _client;
  final AuthRepository _auth;
  final KeyValueStore? _store;
  final DateTime Function() _now;

  final Map<String, QuizProgressRecord> _records = {};
  final Map<String, SubjectOverviewData> _subjectOverviews = {};
  final Map<String, List<TopicProgressData>> _subjectTopics = {};

  String? _lastSessionKey;
  int _completedAttemptsCount = 0;
  int _overallPreparationPercent = 0;
  int _dailySolvedCount = 0;
  String? _lastSubjectId;
  String? _lastTopicId;
  HomeContinueCardData? _continueCard;
  int _notFixedMistakesCount = 0;
  int _dueReviewsCount = 0;
  String? _planTier;
  bool _hasServerRecords = false;
  Future<void>? _syncInFlight;
  String? _syncSessionKey;
  String? _syncedSessionAttempted;
  bool _hasSyncedHistory = false;
  bool _lastSyncFailed = false;
  bool _disposed = false;
  ApiException? _lastSyncError;
  DailyRecords _dailyRecords = DailyRecords();
  @override
  DailyRecords get dailyRecords => _dailyRecords;

  String? get _sessionKey {
    final user = _auth.currentUser;
    if (user == null) return null;
    return '${user.id}:${user.activeTrackId}';
  }

  @override
  Listenable get changes => this;

  bool get hasSyncedHistory => _hasSyncedHistory;
  bool get lastSyncFailed => _lastSyncFailed;
  ApiException? get lastSyncError => _lastSyncError;
  int get overallPreparationPercent => _overallPreparationPercent;
  int get attemptCount => math.max(
        _completedAttemptsCount,
        _records.values.fold<int>(0, (sum, r) => sum + r.attemptsCount),
      );
  HomeContinueCardData? get continueCard => _continueCard;
  int get notFixedMistakesCount => _notFixedMistakesCount;
  int get dueReviewsCount => _dueReviewsCount;
  String? get planTier => _planTier;
  SubjectOverviewData? overviewForSubject(String subjectId) =>
      _subjectOverviews[subjectId];
  int get cachedCompletedTopicsCount => _subjectOverviews.values
      .fold<int>(0, (sum, o) => sum + o.completedTopics);
  List<TopicProgressData>? cachedTopicsForSubject(String subjectId) =>
      _subjectTopics[subjectId];

  void _onAuthChanged() {
    final nextKey = _sessionKey;
    if (nextKey == _lastSessionKey) return;
    _lastSessionKey = nextKey;
    _dailyRecords = DailyRecords();

    _records.clear();
    _subjectOverviews.clear();
    _subjectTopics.clear();
    _completedAttemptsCount = 0;
    _overallPreparationPercent = 0;
    _dailySolvedCount = 0;
    _lastSubjectId = null;
    _lastTopicId = null;
    _continueCard = null;
    _notFixedMistakesCount = 0;
    _dueReviewsCount = 0;
    _planTier = null;
    _hasServerRecords = false;
    _syncedSessionAttempted = null;
    _hasSyncedHistory = false;
    _lastSyncFailed = false;
    _lastSyncError = null;
    if (nextKey != null) {
      _hydrateCache(nextKey);
    }
    notifyListeners();

    if (nextKey != null && _auth.isAuthenticated) {
      unawaited(syncRemote());
    }
  }

  void _hydrateCache(String sessionKey) {
    final store = _store;
    if (store == null) return;
    final raw = store.read<Map<dynamic, dynamic>>(_cacheKey(sessionKey));
    if (raw == null) return;
    _completedAttemptsCount = jInt(raw['completedAttemptsCount']);
    _overallPreparationPercent = jInt(raw['overallPreparationPercent']);
    if (jStr(raw['dailySolvedDay']) == _bakuTodayDateKey()) {
      _dailySolvedCount = jInt(raw['dailySolvedCount']);
    }
    _lastSubjectId = jStr(raw['lastSubjectId']);
    _lastTopicId = jStr(raw['lastTopicId']);
    _notFixedMistakesCount = jInt(raw['notFixedMistakesCount']);
    _dueReviewsCount = jInt(raw['dueReviewsCount']);
    _planTier = jStr(raw['planTier']);
    _hasSyncedHistory = jBool(raw['hasSyncedHistory']);
    final rawRecords = jMap(raw['records']);
    if (rawRecords != null) {
      for (final entry in rawRecords.entries) {
        final m = jMap(entry.value);
        if (m == null) continue;
        _records[entry.key] = QuizProgressRecord(
          quizId: entry.key,
          bestScorePercent: jInt(m['bestScorePercent']),
          earnedStars: jInt(m['earnedStars']),
          attemptsCount: jInt(m['attemptsCount']),
          updatedAt: jDate(m['updatedAt']) ?? _now(),
        );
      }
    }
    final rawOverviews = raw['overviews'];
    if (rawOverviews is List) {
      for (final item in rawOverviews) {
        final m = jMap(item);
        if (m == null) continue;
        final data = SubjectOverviewData.fromJson(m);
        if (data.subjectId.isNotEmpty) {
          _subjectOverviews[data.subjectId] = data;
        }
      }
    }
    final rawTopics = jMap(raw['topics']);
    if (rawTopics != null) {
      for (final entry in rawTopics.entries) {
        final list = entry.value;
        if (list is! List) continue;
        _subjectTopics[entry.key] = jList(list, TopicProgressData.fromJson);
      }
    }
  }

  void _persistCache(String sessionKey) {
    final store = _store;
    if (store == null) return;
    unawaited(
      store.write(_cacheKey(sessionKey), {
        'completedAttemptsCount': _completedAttemptsCount,
        'overallPreparationPercent': _overallPreparationPercent,
        'dailySolvedCount': _dailySolvedCount,
        'dailySolvedDay': _bakuTodayDateKey(),
        if (_lastSubjectId != null) 'lastSubjectId': _lastSubjectId,
        if (_lastTopicId != null) 'lastTopicId': _lastTopicId,
        'notFixedMistakesCount': _notFixedMistakesCount,
        'dueReviewsCount': _dueReviewsCount,
        if (_planTier != null) 'planTier': _planTier,
        'hasSyncedHistory': _hasSyncedHistory,
        'records': {
          for (final e in _records.entries)
            e.key: {
              'bestScorePercent': e.value.bestScorePercent,
              'earnedStars': e.value.earnedStars,
              'attemptsCount': e.value.attemptsCount,
              'updatedAt': e.value.updatedAt.toIso8601String(),
            },
        },
        'overviews': [
          for (final o in _subjectOverviews.values) o.toJson(),
        ],
        'topics': {
          for (final e in _subjectTopics.entries)
            e.key: [for (final t in e.value) t.toJson()],
        },
      }).catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.changes.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  QuizProgressRecord? getQuizProgress(String quizId) => _records[quizId];

  @override
  Iterable<QuizProgressRecord> get allQuizProgress => _records.values;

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
    _completedAttemptsCount =
        math.max(_completedAttemptsCount, _records.length);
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
      _fetchRecords(expectedKey),
      _fetchHome(expectedKey),
      if (subjectId != null)
        loadSubjectTopics(subjectId, expectedKey: expectedKey),
    ]);
    if (_disposed || _sessionKey != expectedKey) return;
    _persistCache(expectedKey);
    notifyListeners();
  }

  Future<void> _fetchOverview(String expectedKey) async {
    try {
      final json = await _client.get(ApiConstants.progressOverview, auth: true);
      if (json == null || _sessionKey != expectedKey) return;
      _overallPreparationPercent = jInt(json['overallPreparationPercent']);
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

      final attempts = <({
        int day,
        int stars,
        bool perfect,
        int correct,
        int wrong,
        String quizId,
        String? topicId,
        DateTime time,
        int order
      })>[];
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
        final timestamp = jDate(item['finishedAt']);
        final finishedAt = timestamp ?? _now();
        if (timestamp != null) {
          final baku = timestamp.toUtc().add(const Duration(hours: 4));
          final day = DateTime.utc(baku.year, baku.month, baku.day)
                  .millisecondsSinceEpoch ~/
              Duration.millisecondsPerDay;
          attempts.add((
            day: day,
            stars: stars,
            perfect: score == 100,
            correct: jInt(item['correctCount']),
            wrong: jInt(item['wrongCount']),
            quizId: quizId,
            topicId: topicId,
            time: timestamp,
            order: attempts.length
          ));
        }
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

      // The history endpoint returns newest first, including timestamp ties.
      if (!_hasServerRecords) {
        attempts.sort((a, b) {
          final comparison = a.time.compareTo(b.time);
          return comparison == 0 ? b.order.compareTo(a.order) : comparison;
        });
        final nextRecords = DailyRecords();
        for (final a in attempts) {
          nextRecords.add(a.day,
              stars: a.stars,
              perfect: a.perfect,
              correct: a.correct,
              wrong: a.wrong,
              quizId: a.quizId,
              topicId: a.topicId);
        }
        if (!_hasServerRecords) _dailyRecords = nextRecords;
      }
      _lastSubjectId ??= newestSubject;
      _lastTopicId ??= newestTopic;
      _hasSyncedHistory = true;
      _lastSyncFailed = false;
      _lastSyncError = null;
    } on ApiException catch (e) {
      if (_sessionKey == expectedKey) {
        _lastSyncFailed = true;
        _lastSyncError = e;
      }
    } catch (_) {
      if (_sessionKey == expectedKey) {
        _lastSyncFailed = true;
        _lastSyncError = const ApiException(
          message: 'İnternet bağlantısını yoxlayıb yenidən cəhd et.',
        );
      }
    }
  }

  Future<void> _fetchRecords(String expectedKey) async {
    try {
      final json = await _client.get(ApiConstants.progressRecords, auth: true);
      if (json == null || _sessionKey != expectedKey) return;
      final hasPayload = json.containsKey('daily') ||
          json.containsKey('weekly') ||
          json.containsKey('activeDays') ||
          json.containsKey('totalCorrect');
      if (!hasPayload) return;
      _dailyRecords = DailyRecords.fromServerRecords(json);
      _hasServerRecords = true;
    } catch (_) {}
  }

  /// Submits a question report to `POST /api/v1/content/questions/{questionId}/report`.
  Future<void> reportQuestion({
    required String questionId,
    required String reason,
    String? quizId,
    String? attemptId,
    String? note,
  }) async {
    await _client.post(
      ApiConstants.questionReport(questionId),
      auth: true,
      body: {
        if (quizId != null && quizId.isNotEmpty) 'quizId': quizId,
        if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
        'reason': reason,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  Future<Map<String, dynamic>?> fetchMistakesSummary() async {
    if (!_auth.isAuthenticated) return null;
    final json =
        await _client.get(ApiConstants.examMistakesSummary, auth: true);
    if (json != null) {
      _notFixedMistakesCount = jInt(json['notFixed']);
      _dueReviewsCount = jInt(json['dueNow']);
      if (!_disposed) notifyListeners();
    }
    return json;
  }

  Future<List<Map<String, dynamic>>> fetchMistakes({
    String? subjectId,
    String? status,
    int page = 0,
    int size = 50,
  }) async {
    final list = await _client.getList(
      ApiConstants.examMistakes,
      auth: true,
      query: {
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
        if (status != null && status.isNotEmpty) 'status': status,
        'page': '$page',
        'size': '$size',
      },
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<Map<String, dynamic>?> fetchMistakeDetail(String questionId) =>
      _client.get(ApiConstants.examMistake(questionId), auth: true);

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
      final planMap = jMap(json['plan']);
      _planTier = jStr(planMap?['tier']);
      final mistakesMap = jMap(json['mistakes']);
      if (mistakesMap != null) {
        _notFixedMistakesCount = jInt(mistakesMap['notFixed']);
        _dueReviewsCount = jInt(mistakesMap['dueReviews']);
      }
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
      _persistCache(scopeKey);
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
