import 'package:hazirol_mobile/core/baku_clock.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:hazirol_mobile/core/app_logger.dart';

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

typedef DueReviewItem = ({
  String subjectId,
  String topicId,
  String quizId,
  String questionId,
  int box,
  int nextDueDay,
});

/// Stores quiz stars, best scores, daily solved question count, and last topic.
class LocalProgressRepository extends ChangeNotifier
    implements ProgressRepository, DailyRecordSource {
  LocalProgressRepository({
    required KeyValueStore store,
    AuthRepository? auth,
    DateTime Function()? now,
    int Function()? xpMultiplier,
  })  : _store = store,
        _auth = auth,
        _xpMultiplier = xpMultiplier,
        _calendar = now ?? BakuClock.now,
        _now = now ?? DateTime.now {
    _selectAccount();
    _auth?.changes.addListener(_selectAccount);
  }

  static const _legacyOwner = 'v3_progress_owner';
  static const _quizMapKey = 'v2_quiz_progress';
  static const _dailyDateKey = 'v2_daily_solved_date';
  static const _dailyCountKey = 'v2_daily_solved_count';
  static const _lastSubjectKey = 'v2_last_subject_id';
  static const _lastTopicKey = 'v2_last_topic_id';

  final KeyValueStore _store;
  final int Function()? _xpMultiplier;
  int remainingXp(String quizId, int questionCount) {
    final mastered = _snapshot['solvedDay'] == _day
        ? Set<String>.from(_snapshot['mastered'] ?? const [])
        : <String>{};
    final earned = mastered.where((id) => id.startsWith('$quizId/')).length;
    return math.max(0, questionCount - earned) * 10 * _multiplier;
  }

  int get _multiplier => math.max(1, _xpMultiplier?.call() ?? 1);

  final AuthRepository? _auth;
  String? _prefix;
  final DateTime Function() _calendar;
  final DateTime Function() _now;
  final Map<String, QuizProgressRecord> _records = {};
  Map<String, dynamic> _snapshot = {};
  Future<void> _queue = Future.value();
  static const _snapshotKey = 'practice_v4';

  String? get lastResult => _snapshot['lastTitle'] == null
      ? null
      : "${_snapshot['lastTitle']} · ${_snapshot['lastScore']}%";
  int get _day {
    final date = _calendar();
    return DateTime.utc(date.year, date.month, date.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  Set<int> get practiceDays => Set<int>.from(_snapshot['days'] ?? const []);
  int get weekStart =>
      BakuClock.monday(_calendar()).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  @override
  DailyRecords get dailyRecords =>
      DailyRecords.fromJson(_snapshot['dailyRecords'] as Map?);

  int get weeklyXp =>
      _snapshot['week'] == weekStart ? _snapshot['weeklyXp'] as int : 0;
  int get attemptCount =>
      _records.values.fold(0, (sum, r) => sum + r.attemptsCount);
  int gainFor(String? attempt) =>
      attempt != null && _snapshot['lastAttempt'] == attempt
          ? _snapshot['gain'] as int
          : 0;
  int multiplierFor(String? attempt) =>
      attempt != null && _snapshot['lastAttempt'] == attempt
          ? _snapshot['lastMultiplier'] as int? ?? 1
          : 1;

  static const feedQuestionId = 'linear_2x_plus_6_16';
  Set<String> get _feedClaims => {
        ...List<String>.from(_snapshot['feedClaims'] ?? const []),
        if (_snapshot['feedRewarded'] == true) feedQuestionId,
      };
  int get lastFeedGain => _snapshot['lastFeedGain'] as int? ?? 0;
  bool get feedRewarded => _feedClaims.contains(feedQuestionId);

  String? reportReason(String quizId, String questionId) =>
      _store.read<Map>('${_prefix}question_reports')?['$quizId/$questionId']
          ?['reason'] as String?;

  Future<void> reportQuestion(
          String quizId, String questionId, String reason) =>
      _serialized(() async {
        final key = '${_prefix}question_reports';
        final reports =
            Map<String, dynamic>.from(_store.read<Map>(key) ?? const {});
        reports['$quizId/$questionId'] = {
          'reason': reason,
          'savedAt': _now().toUtc().toIso8601String(),
        };
        await _store.write(key, reports);
      });

  Future<T> _serialized<T>(Future<T> Function() task) {
    final scope = _prefix;
    final result = _queue.then((_) {
      if (scope != _prefix) throw StateError('Account changed');
      return task();
    });
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Listenable get changes => this;

  // Existing unscoped progress belongs to the first account using it.
  void _selectAccount() {
    final account = _auth?.currentUser?.accountKey;
    var owner = _store.read<String>(_legacyOwner);
    if (account != null &&
        owner == null &&
        _store.read<dynamic>(_quizMapKey) != null) {
      owner = account;
      _store.write(_legacyOwner, owner);
    }
    final prefix = _auth == null || (account != null && account == owner)
        ? ''
        : '${account ?? 'guest'}:';
    if (_prefix == prefix) return;
    _prefix = prefix;
    _records.clear();
    _snapshot = Map<String, dynamic>.from(
        _store.read<Map>('$prefix$_snapshotKey') ?? const {});
    if (account != null && _snapshot.containsKey('xpTarget')) {
      unawaited(_serialized(reconcileXp).catchError((Object e) => logIgnoredError('local_progress_repository.reconcile_xp', e)));
    }
    final raw = _snapshot['records'] as Map? ??
        _store.read<Map<dynamic, dynamic>>('$prefix$_quizMapKey');
    for (final entry in (raw ?? const {}).entries) {
      final key = entry.key?.toString();
      final value = entry.value;
      if (key != null && value is Map) {
        _records[key] = QuizProgressRecord.fromJson(
          Map<String, dynamic>.from(value),
        );
      }
    }
    // Capture pre-checkpoint passes once. New saves persist this with the
    // same account snapshot, so a restart never promotes a new partial pass.
    _snapshot.putIfAbsent(
        'legacyLessonPasses',
        () => [
              for (final entry in _records.entries)
                if (entry.value.earnedStars > 0) entry.key
            ]);
  }

  bool passedBeforeChecks(String id) =>
      (_snapshot['legacyLessonPasses'] as List).contains(id);

  @override
  void dispose() {
    _auth?.changes.removeListener(_selectAccount);
    super.dispose();
  }

  @override
  QuizProgressRecord? getQuizProgress(String quizId) => _records[quizId];

  @override
  Iterable<QuizProgressRecord> get allQuizProgress => _records.values;

  Set<String> get _blankOnlyQuizzes =>
      Set<String>.from(_snapshot['blankOnly'] ?? const []);

  @override
  int getCompletedQuizzesCount() => _records.values
      .where(
          (r) => r.attemptsCount > 0 && !_blankOnlyQuizzes.contains(r.quizId))
      .length;

  @override
  int getDailySolvedCount() {
    if (_snapshot.containsKey('solvedDay')) {
      return _snapshot['solvedDay'] == _day ? _snapshot['solved'] as int : 0;
    }
    final savedDate = _store.read<String>('$_prefix$_dailyDateKey');
    if (savedDate != _todayKey()) return 0;
    return _store.read<int>('$_prefix$_dailyCountKey') ?? 0;
  }

  @override
  String? getLastSubjectId() =>
      _snapshot['lastSubject'] as String? ??
      _store.read<String>('$_prefix$_lastSubjectKey');

  @override
  String? getLastTopicId() =>
      _snapshot['lastTopic'] as String? ??
      _store.read<String>('$_prefix$_lastTopicKey');

  static const _intervals = [1, 2, 4, 7, 14];

  Map<String, dynamic> _schedule(String subjectId, String topicId,
      String quizId, List<AnsweredQuestion> answers) {
    final schedule = Map<String, dynamic>.from(_snapshot['sr'] ?? const {});
    final today = _day;
    final seen = <String>{};
    for (final answer in answers) {
      final id = answer.question.id;
      if (id.isEmpty || !seen.add(id)) continue;
      final key = '$quizId/$id';
      final previous = (schedule[key] as Map?)?['box'] as int? ?? 0;
      final box = answer.isCorrect ? (previous + 1).clamp(1, 4) : 0;
      schedule[key] = {
        'subjectId': subjectId,
        'topicId': topicId,
        'quizId': quizId,
        'questionId': id,
        'box': box,
        'nextDueDay': today + _intervals[box],
      };
    }
    return schedule;
  }

  Iterable<DueReviewItem> get _dueItems sync* {
    final today = _day;
    final schedule = _snapshot['sr'] as Map? ?? const {};
    for (final item in schedule.values.whereType<Map>()) {
      final due = item['nextDueDay'] as int;
      if (due <= today) {
        yield (
          subjectId: item['subjectId'] as String,
          topicId: item['topicId'] as String,
          quizId: item['quizId'] as String,
          questionId: item['questionId'] as String,
          box: item['box'] as int,
          nextDueDay: due,
        );
      }
    }
  }

  List<DueReviewItem> getDueReviewItems() => _dueItems.toList()
    ..sort((a, b) {
      final byDate = a.nextDueDay.compareTo(b.nextDueDay);
      return byDate != 0 ? byDate : a.box.compareTo(b.box);
    });

  int get dueReviewCount => _dueItems.length;

  Set<String> dueQuestionIdsForQuiz(String quizId) => {
        for (final item in _dueItems)
          if (item.quizId == quizId) item.questionId,
      };

  bool hasDueReviewForTopic(String topicId) =>
      _dueItems.any((item) => item.topicId == topicId);

  Future<void> recordReviewResults({
    required String subjectId,
    required String topicId,
    required String quizId,
    required List<AnsweredQuestion> answers,
  }) =>
      _serialized(() async {
        if (_auth != null && _auth.currentUser == null) {
          throw StateError('Signed out');
        }
        final next = {
          ..._snapshot,
          'sr': _schedule(subjectId, topicId, quizId, answers),
        };
        await _persist(next);
        notifyListeners();
      });

  bool hasExam(int id) =>
      (_snapshot['examIds'] as List? ?? const []).contains(id);

  // Exam credit affects daily activity only. Keep the lesson map and league intact.
  Future<void> recordExam(int id, int day, int correct, int answered) =>
      _serialized(() async {
        if (hasExam(id) || answered == 0) return;
        final records = dailyRecords
          ..add(day, correct: correct, wrong: answered - correct);
        await _persist({
          ..._snapshot,
          'examIds': [...?_snapshot['examIds'] as List?, id],
          'days': {...practiceDays, day}.toList(),
          'dailyRecords': records.toJson(),
          if (day == _day) ...{
            'solvedDay': day,
            'solved': getDailySolvedCount() + answered,
            if (_snapshot['solvedDay'] != day) 'mastered': <String>[],
          }
        });
        notifyListeners();
      });

  @override
  Future<void> saveQuizResult(QuizAttemptResult result) =>
      _serialized(() async {
        if (_auth != null && _auth.currentUser == null) {
          throw StateError('Signed out');
        }
        final id = result.attemptId;
        final attempts = List<String>.from(_snapshot['attempts'] ?? const []);
        if (id != null && attempts.contains(id)) {
          await reconcileXp();
          notifyListeners();
          return;
        }
        if (id != null) attempts.add(id);
        final prev = _records[result.quizId];
        final next = QuizProgressRecord(
          quizId: result.quizId,
          bestScorePercent:
              math.max(prev?.bestScorePercent ?? 0, result.scorePercent),
          earnedStars: math.max(prev?.earnedStars ?? 0, result.earnedStars),
          attemptsCount: (prev?.attemptsCount ?? 0) + 1,
          updatedAt: _now(),
        );
        final mastered = Set<String>.from(
            _snapshot['solvedDay'] == _day ? _snapshot['mastered'] : const []);
        final before = mastered.length;
        for (final answer in result.answers.where((a) => a.isCorrect)) {
          mastered.add('${result.quizId}/${answer.question.id}');
        }
        final multiplier = _multiplier;
        final gain = (mastered.length - before) * 10 * multiplier;
        final days = practiceDays;
        final blankOnly = _blankOnlyQuizzes;
        if (result.totalCount > result.blankCount) {
          days.add(_day);
          blankOnly.remove(result.quizId);
        } else if (prev == null) {
          blankOnly.add(result.quizId);
        }
        final snapshot = {
          ..._snapshot,
          'records': {
            for (final entry in _records.entries)
              entry.key: entry.value.toJson(),
            result.quizId: next.toJson()
          },
          'days': days.toList(),
          'blankOnly': blankOnly.toList(),
          'attempts': attempts,
          'lastAttempt': id,
          'lastTitle': result.quizTitle,
          'lastScore': result.scorePercent,
          'gain': gain,
          'lastMultiplier': multiplier,
          'sr': _schedule(result.subjectId, result.topicId, result.quizId,
              result.answers),
          'solvedDay': _day,
          'solved':
              getDailySolvedCount() + result.totalCount - result.blankCount,
          'mastered': mastered.toList(),
          'lastSubject': result.subjectId,
          'lastTopic': result.topicId,
        };
        await _commit(snapshot, gain, record: next, result: result);
      });

  Future<void> awardPairLevel(String attempt, int level, int xp) =>
      _serialized(() async {
        if (_auth?.currentUser == null) throw StateError('Signed out');
        if (_snapshot['pairAttempt'] == attempt &&
            (_snapshot['pairLevel'] as int? ?? 0) >= level) {
          await reconcileXp();
          return;
        }
        await _commit({
          ..._snapshot,
          'pairAttempt': attempt,
          'pairLevel': level,
        }, xp);
      });

  /// Records a generic mini-game step with per-step idempotency and optional
  /// `XP_BOOST` (`xpBoostEligible = false` for `PRACTICE_HUB`).
  Future<int> recordGameStep({
    required String attemptId,
    required int stepNo,
    required int baseXp,
    bool xpBoostEligible = true,
  }) =>
      _serialized(() async {
        if (_auth?.currentUser == null) throw StateError('Signed out');
        final key = '$attemptId:$stepNo';
        final awardedKeys =
            Set<String>.from(_snapshot['gameSteps'] ?? const <String>[]);
        if (awardedKeys.contains(key)) {
          await reconcileXp();
          return 0;
        }
        final mult = xpBoostEligible ? _multiplier : 1;
        final gain = baseXp * mult;
        awardedKeys.add(key);
        // Cap stored keys to prevent unbounded growth in local mock storage.
        final trimmed = awardedKeys.length > 200
            ? awardedKeys.skip(awardedKeys.length - 200).toList()
            : awardedKeys.toList();
        await _commit({
          ..._snapshot,
          'gameSteps': trimmed,
        }, gain);
        return gain;
      });

  Future<bool> claimFeedXp({String questionId = feedQuestionId}) =>
      _serialized(() async {
        if (_auth?.currentUser == null) return false;
        if (_feedClaims.contains(questionId)) {
          await reconcileXp();
          notifyListeners();
          return false;
        }
        final gain = 5 * _multiplier;
        await _commit({
          ..._snapshot,
          'lastFeedGain': gain,
          'feedClaims': {..._feedClaims, questionId}.toList()
        }, gain);
        return true;
      });

  // Persist the result and XP entitlement together. Replaying a failed
  // profile write applies only the difference to the same account.
  Future<void> _commit(Map<String, dynamic> next, int gain,
      {QuizProgressRecord? record, QuizAttemptResult? result}) async {
    final records = dailyRecords
      ..add(_day,
          xp: gain,
          correct: result?.correctCount ?? 0,
          wrong: result?.wrongCount ?? 0,
          quizId: result?.quizId,
          topicId: result?.topicId,
          stars: result?.earnedStars ?? 0,
          perfect: result?.scorePercent == 100);
    next['dailyRecords'] = records.toJson();
    final user = _auth?.currentUser;
    next['week'] = weekStart;
    next['weeklyXp'] = weeklyXp + gain;
    next['xpTarget'] =
        math.max(_snapshot['xpTarget'] as int? ?? 0, user?.xpPoints ?? 0) +
            gain;
    await _persist(next);
    if (record != null) _records[record.quizId] = record;
    await reconcileXp();
    notifyListeners();
  }

  Future<void> _persist(Map<String, dynamic> next) async {
    final prefix = _prefix;
    final user = _auth?.currentUser;
    await _store.write('$prefix$_snapshotKey', next);
    if (prefix != _prefix ||
        user?.accountKey != _auth?.currentUser?.accountKey) {
      throw StateError('Account changed');
    }
    _snapshot = next;
  }

  Future<void> reconcileXp() async {
    final user = _auth?.currentUser;
    if (user == null) return;
    final diff = (_snapshot['xpTarget'] as int? ?? 0) - user.xpPoints;
    if (diff > 0) await _auth!.awardLocalXp(diff);
  }

  String _todayKey() {
    final dt = _calendar();
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }
}
