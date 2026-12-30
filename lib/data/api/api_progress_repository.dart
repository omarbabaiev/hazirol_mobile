import 'dart:async';
import 'dart:math' as math;
import 'package:hazirol_mobile/core/app_logger.dart';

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

  static String _cacheKey(String sessionKey) =>
      'api_progress_cache_$sessionKey';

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
  String? _dailySolvedDay;
  int _localDailySolvedFloor = 0;
  final Set<String> _creditedAttemptIds = {};
  int? _rewardDailySolved;
  int? _rewardDailySolvedDayOrdinal;
  int _syncGeneration = 0;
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
  List<({String quizId, int score})> completedScores = const [];
  WeeklyRecords? historyWeek;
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
    completedScores = const [];
    historyWeek = null;
    _records.clear();
    _subjectOverviews.clear();
    _subjectTopics.clear();
    _completedAttemptsCount = 0;
    _overallPreparationPercent = 0;
    _dailySolvedCount = 0;
    _dailySolvedDay = null;
    _localDailySolvedFloor = 0;
    _creditedAttemptIds.clear();
    _rewardDailySolved = null;
    _rewardDailySolvedDayOrdinal = null;
    _syncGeneration++;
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
    final bakuToday = _bakuTodayDateKey();
    if (jStr(raw['dailySolvedDay']) == bakuToday) {
      _dailySolvedDay = bakuToday;
      _dailySolvedCount = jInt(raw['dailySolvedCount']);
      _localDailySolvedFloor = jInt(raw['localDailySolvedFloor']);
      _creditedAttemptIds.addAll(jStrings(raw['creditedAttemptIds']));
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
        'dailySolvedCount': getDailySolvedCount(),
        'dailySolvedDay': _bakuTodayDateKey(),
        'localDailySolvedFloor': _localDailySolvedFloor,
        'creditedAttemptIds': _creditedAttemptIds.toList(),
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
      }).catchError((Object e) =>
          logIgnoredError('api_progress_repository.persist_cache', e)),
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

  int? _todayRewardDailySolved() {
    if (_rewardDailySolved == null) return null;
    if (_rewardDailySolvedDayOrdinal != _bakuTodayOrdinal()) return null;
    return _rewardDailySolved;
  }

  void _resetDailySolvedForNewDay(String today) {
    _dailySolvedDay = today;
    _dailySolvedCount = 0;
    _localDailySolvedFloor = 0;
    _creditedAttemptIds.clear();
  }

  /// Syncs the server `rewards/state.dailySolved` counter when it reflects today
  /// in Asia/Baku so daily goal UI stays aligned even if `/statistics` lags or
  /// excludes a format.
  void observeRewardDailySolved(int? dailySolved, {int? dayOrdinal}) {
    if (_disposed || !_auth.isAuthenticated) return;
    final todayOrd = _bakuTodayOrdinal();
    if (dayOrdinal != null && dayOrdinal != todayOrd) {
      if (_rewardDailySolved != null || _rewardDailySolvedDayOrdinal != null) {
        _rewardDailySolved = null;
        _rewardDailySolvedDayOrdinal = null;
        notifyListeners();
      }
      return;
    }
    if (dailySolved == null) return;
    final before = getDailySolvedCount();
    _rewardDailySolved = dailySolved;
    _rewardDailySolvedDayOrdinal = dayOrdinal ?? todayOrd;
    final after = getDailySolvedCount();
    if (after != before) {
      final key = _sessionKey;
      if (key != null) _persistCache(key);
      notifyListeners();
    }
  }

  @override
  int getDailySolvedCount() {
    final today = _bakuTodayDateKey();
    final rewardSolved = _todayRewardDailySolved();
    if (_dailySolvedDay != null && _dailySolvedDay != today) {
      return rewardSolved ?? 0;
    }
    return math.max(_dailySolvedCount, rewardSolved ?? 0);
  }

  @override
  String? getLastSubjectId() => _lastSubjectId;

  @override
  String? getLastTopicId() => _lastTopicId;

  @override
  Future<void> saveQuizResult(QuizAttemptResult result) async {
    final today = _bakuTodayDateKey();
    if (_dailySolvedDay != today) {
      _resetDailySolvedForNewDay(today);
    }

    final isSyntheticReview = result.quizId.isEmpty ||
        result.quizId == 'mistake_replay' ||
        result.quizId == 'weak_topic_review';
    final attemptId = result.attemptId;
    final isNewAttempt = attemptId == null ||
        attemptId.isEmpty ||
        _creditedAttemptIds.add(attemptId);
    if (isNewAttempt && !isSyntheticReview) {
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
    }

    if (isNewAttempt) {
      final solvedDelta = result.correctCount + result.wrongCount;
      _dailySolvedCount =
          math.max(_dailySolvedCount, _todayRewardDailySolved() ?? 0) +
              solvedDelta;
      _localDailySolvedFloor =
          math.max(_localDailySolvedFloor, _dailySolvedCount);
    }
    if (result.subjectId.isNotEmpty) _lastSubjectId = result.subjectId;
    if (result.topicId.isNotEmpty) _lastTopicId = result.topicId;

    final key = _sessionKey;
    if (key != null) _persistCache(key);
    if (!_disposed) notifyListeners();

    // Open the result screen immediately; refresh aggregate server progress in
    // the background instead of blocking navigation on 4-5 extra HTTP calls.
    unawaited(
      syncRemote(
        subjectId: result.subjectId.isNotEmpty ? result.subjectId : null,
        force: true,
      ).catchError((Object e) => logIgnoredError('progress.sync_after_quiz', e)),
    );
    if (_auth is ApiAuthRepository) {
      unawaited(_auth.refreshGamificationSnapshot());
    }
  }

  /// Fetches only today's statistics to refresh the daily goal counter without
  /// re-downloading multi-page attempt history.
  Future<void> refreshDailySolved() async {
    if (_disposed || !_auth.isAuthenticated) return;
    final expectedKey = _sessionKey;
    if (expectedKey == null) return;
    final gen = _syncGeneration;
    final before = getDailySolvedCount();
    final beforeDay = _dailySolvedDay;
    final stats = await _fetchTodayStatistics(expectedKey);
    if (_disposed || _sessionKey != expectedKey || gen != _syncGeneration) {
      return;
    }
    final today = _bakuTodayDateKey();
    if (_dailySolvedDay != today) {
      _resetDailySolvedForNewDay(today);
    }
    if (stats.ok && stats.matched) {
      _dailySolvedCount = math.max(stats.answered, _localDailySolvedFloor);
    } else if (stats.ok && !stats.hasDaysList) {
      _dailySolvedCount = math.max(stats.answered, _localDailySolvedFloor);
    } else {
      _dailySolvedCount = math.max(_dailySolvedCount, _localDailySolvedFloor);
    }
    if (getDailySolvedCount() != before || _dailySolvedDay != beforeDay) {
      _persistCache(expectedKey);
      notifyListeners();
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
    final syncGen = ++_syncGeneration;
    final future = _performSync(expectedKey, syncGen, subjectId: subjectId);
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

  Future<void> _performSync(
    String expectedKey,
    int syncGen, {
    String? subjectId,
  }) async {
    if (_auth is ApiAuthRepository) {
      await _auth.waitUntilBootstrapped();
      if (_sessionKey != expectedKey || syncGen != _syncGeneration) return;
    }
    final results = await Future.wait<dynamic>([
      _fetchOverview(expectedKey, syncGen),
      _fetchTodayStatistics(expectedKey),
      _fetchHistory(expectedKey, syncGen),
      _fetchRecords(expectedKey, syncGen),
      _fetchHome(expectedKey, syncGen),
      if (subjectId != null)
        loadSubjectTopics(subjectId, expectedKey: expectedKey),
    ]);
    if (_disposed || _sessionKey != expectedKey || syncGen != _syncGeneration) {
      return;
    }
    final stats =
        results[1] as ({bool ok, bool matched, bool hasDaysList, int answered});
    final todayHistoryAnswered = results[2] as int;
    final today = _bakuTodayDateKey();
    if (_dailySolvedDay != today) {
      _resetDailySolvedForNewDay(today);
    }
    final fallbackHistory = (!stats.ok || !stats.matched || stats.answered == 0)
        ? todayHistoryAnswered
        : 0;
    if (stats.ok && (stats.matched || !stats.hasDaysList)) {
      _dailySolvedCount = math.max(
        stats.answered,
        math.max(_localDailySolvedFloor, fallbackHistory),
      );
    } else {
      _dailySolvedCount = math.max(
        _dailySolvedCount,
        math.max(_localDailySolvedFloor, fallbackHistory),
      );
    }
    _persistCache(expectedKey);
    notifyListeners();
  }

  Future<void> _fetchOverview(String expectedKey, int syncGen) async {
    try {
      final json = await _client.get(ApiConstants.progressOverview, auth: true);
      if (json == null ||
          _sessionKey != expectedKey ||
          syncGen != _syncGeneration) {
        return;
      }
      _overallPreparationPercent = jInt(json['overallPreparationPercent']);
      final list = jList(json['subjects'], SubjectOverviewData.fromJson);
      _subjectOverviews
        ..clear()
        ..addEntries(list.map((s) => MapEntry(s.subjectId, s)));
    } catch (_) {}
  }

  Future<({bool ok, bool matched, bool hasDaysList, int answered})>
      _fetchTodayStatistics(String expectedKey) async {
    try {
      final json = await _client.get(
        ApiConstants.progressStatistics,
        auth: true,
        query: const {'days': '2'},
      );
      if (json == null || _sessionKey != expectedKey) {
        return (ok: false, matched: false, hasDaysList: false, answered: 0);
      }
      final bakuTodayStr = _bakuTodayDateKey();
      final localTodayStr = _localTodayDateKey();
      final days = json['days'];
      if (days is List) {
        Map<String, dynamic>? bakuMatch;
        Map<String, dynamic>? localMatch;
        for (final item in days) {
          final map = jMap(item);
          final day = map == null ? null : jStr(map['day']);
          if (day == bakuTodayStr) {
            bakuMatch = map;
            break;
          }
          if (day == localTodayStr && localMatch == null) {
            localMatch = map;
          }
        }
        final matched = bakuMatch ?? localMatch;
        if (matched != null) {
          return (
            ok: true,
            matched: true,
            hasDaysList: true,
            answered: jInt(matched['answeredCount']),
          );
        }
        return (ok: true, matched: false, hasDaysList: true, answered: 0);
      }
      return (
        ok: true,
        matched: true,
        hasDaysList: false,
        answered: jInt(json['answeredCount']),
      );
    } catch (_) {
      return (ok: false, matched: false, hasDaysList: false, answered: 0);
    }
  }

  Future<int> _fetchHistory(String expectedKey, int syncGen) async {
    try {
      const pageSize = 100;
      final seenIds = <String>{};
      final pageSignatures = <String>{};
      final allRaw = <dynamic>[];

      for (var page = 0;; page++) {
        final chunk = await _client.getList(
          ApiConstants.attemptsHistory,
          auth: true,
          query: {'page': '$page', 'size': '$pageSize'},
        );
        if (_sessionKey != expectedKey || syncGen != _syncGeneration) return 0;
        if (chunk.length >= pageSize) {
          final signature = chunk.map((raw) {
            final row = jMap(raw);
            return row?['attemptId'] ?? row;
          }).join('|');
          if (!pageSignatures.add(signature)) {
            throw const FormatException('Repeated history page');
          }
        }
        for (final raw in chunk) {
          final id = jStr(jMap(raw)?['attemptId']);
          if (id == null || seenIds.add(id)) allRaw.add(raw);
        }
        if (chunk.length < pageSize) break;
      }

      if (_sessionKey != expectedKey || syncGen != _syncGeneration) return 0;
      final next = <String, QuizProgressRecord>{};
      var identifiedAttempts = 0;
      String? newestSubject;
      String? newestTopic;
      final todayOrd = _bakuTodayOrdinal();
      var todayHistoryAnswered = 0;

      final attempts = <({
        int day,
        int? score,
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

        final correctCount = jInt(item['correctCount']);
        final wrongCount = jInt(item['wrongCount']);
        final timestamp = jDate(item['finishedAt']);
        if (timestamp != null) {
          final baku = timestamp.toUtc().add(const Duration(hours: 4));
          final day = DateTime.utc(baku.year, baku.month, baku.day)
                  .millisecondsSinceEpoch ~/
              Duration.millisecondsPerDay;
          if (day == todayOrd) {
            todayHistoryAnswered += correctCount + wrongCount;
          }
          if (quizId != null) {
            final score = jDouble(item['scorePct']).round().clamp(0, 100);
            final stars = QuizAttemptResult.starsForScore(score);
            attempts.add((
              score: jDoubleOrNull(item["scorePct"]) == null ? null : score,
              day: day,
              stars: stars,
              perfect: score == 100,
              correct: correctCount,
              wrong: wrongCount,
              quizId: quizId,
              topicId: topicId,
              time: timestamp,
              order: attempts.length
            ));
          }
        }
        if (quizId == null || quizId.isEmpty) continue;
        identifiedAttempts++;

        final score = jDouble(item['scorePct']).round().clamp(0, 100);
        final stars = QuizAttemptResult.starsForScore(score);
        final finishedAt = timestamp ?? _now();
        final prev = next[quizId];

        next[quizId] = QuizProgressRecord(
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
      {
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
        completedScores = [
          for (final a in attempts)
            if (a.score != null) (quizId: a.quizId, score: a.score!)
        ];
        historyWeek = nextRecords.weekly;
        if (!_hasServerRecords) _dailyRecords = nextRecords;
      }
      _records
        ..clear()
        ..addAll(next);
      _completedAttemptsCount = identifiedAttempts;
      _lastSubjectId ??= newestSubject;
      _lastTopicId ??= newestTopic;
      _hasSyncedHistory = true;
      _lastSyncFailed = false;
      _lastSyncError = null;
      return todayHistoryAnswered;
    } on ApiException catch (e) {
      if (_sessionKey == expectedKey && syncGen == _syncGeneration) {
        _lastSyncFailed = true;
        _lastSyncError = e;
      }
      return 0;
    } catch (_) {
      if (_sessionKey == expectedKey && syncGen == _syncGeneration) {
        _lastSyncFailed = true;
        _lastSyncError = const ApiException(
          message: 'İnternet bağlantısını yoxlayıb yenidən cəhd et.',
        );
      }
      return 0;
    }
  }

  Future<void> _fetchRecords(String expectedKey, int syncGen) async {
    try {
      final json = await _client.get(ApiConstants.progressRecords, auth: true);
      if (json == null ||
          _sessionKey != expectedKey ||
          syncGen != _syncGeneration) {
        return;
      }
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

  // --- Exam goal, adaptive plan, prediction & analytics ---

  Future<Map<String, dynamic>?> fetchExamGoal() =>
      _client.get(ApiConstants.progressGoal, auth: true);

  Future<Map<String, dynamic>?> updateExamGoal({
    int? targetScorePct,
    String? examDate,
  }) =>
      _client.put(
        ApiConstants.progressGoal,
        auth: true,
        body: {
          'targetScorePct': targetScorePct,
          'examDate': examDate,
        },
      );

  Future<Map<String, dynamic>?> fetchAnalytics() =>
      _client.get(ApiConstants.progressAnalytics, auth: true);

  Future<Map<String, dynamic>?> fetchDailyPlan() =>
      _client.get(ApiConstants.progressDailyPlan, auth: true);

  Future<Map<String, dynamic>?> fetchExamPrep() =>
      _client.get(ApiConstants.progressExamPrep, auth: true);

  Future<Map<String, dynamic>?> fetchPrediction() =>
      _client.get(ApiConstants.progressPrediction, auth: true);

  // --- Saved items & topic notes ---

  Future<List<Map<String, dynamic>>> fetchSavedItems({
    required String type,
    int page = 0,
    int size = 20,
  }) async {
    final list = await _client.getList(
      ApiConstants.contentSaved,
      auth: true,
      query: {'type': type, 'page': '$page', 'size': '$size'},
    );
    return [for (final item in list) if (jMap(item) != null) jMap(item)!];
  }

  Future<List<String>> fetchSavedIds(String type) async {
    final list = await _client.getList(
      ApiConstants.contentSavedIds,
      auth: true,
      query: {'type': type},
    );
    return list.map((e) => e.toString()).toList();
  }

  Future<void> saveItem({
    required String type,
    required String targetId,
  }) async {
    await _client.post(
      ApiConstants.contentSaved,
      auth: true,
      body: {'type': type, 'targetId': targetId},
    );
  }

  Future<void> unsaveItem({
    required String type,
    required String targetId,
  }) async {
    await _client.delete(
      ApiConstants.contentSavedItem(type, targetId),
      auth: true,
    );
  }

  Future<Map<String, dynamic>?> fetchTopicNote(String topicId) =>
      _client.get(ApiConstants.topicNote(topicId), auth: true);

  Future<void> saveTopicNote(String topicId, String text) async {
    await _client.put(
      ApiConstants.topicNote(topicId),
      auth: true,
      body: {'text': text},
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
    return [
      for (final item in list)
        if (jMap(item) != null) jMap(item)!
    ];
  }

  Future<Map<String, dynamic>?> fetchMistakeDetail(String questionId) =>
      _client.get(ApiConstants.examMistake(questionId), auth: true);

  Future<HomeContinueCardData?> fetchHome() async {
    final expectedKey = _sessionKey;
    if (expectedKey == null) return null;
    await _fetchHome(expectedKey, _syncGeneration);
    return _continueCard;
  }

  Future<void> _fetchHome(String expectedKey, int syncGen) async {
    try {
      final json = await _client.get(ApiConstants.mobileHome, auth: true);
      if (json == null ||
          _sessionKey != expectedKey ||
          syncGen != _syncGeneration) {
        return;
      }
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

  int _bakuTodayOrdinal() {
    final baku = _now().toUtc().add(const Duration(hours: 4));
    return DateTime.utc(baku.year, baku.month, baku.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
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
