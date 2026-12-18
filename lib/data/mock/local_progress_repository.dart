import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hazirol_mobile/data/models/quiz_result.dart';
import 'package:hazirol_mobile/data/repositories/auth_repository.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/progress_repository.dart';

/// Stores quiz stars, best scores, daily solved question count, and last topic.
class LocalProgressRepository extends ChangeNotifier
    implements ProgressRepository {
  LocalProgressRepository({
    required KeyValueStore store,
    AuthRepository? auth,
    DateTime Function()? now,
  })  : _store = store,
        _auth = auth,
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
  final AuthRepository? _auth;
  String? _prefix;
  final DateTime Function() _now;
  final Map<String, QuizProgressRecord> _records = {};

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
    final raw = _store.read<Map<dynamic, dynamic>>('$prefix$_quizMapKey');
    if (raw == null) return;
    for (final entry in raw.entries) {
      final key = entry.key?.toString();
      final value = entry.value;
      if (key != null && value is Map) {
        _records[key] = QuizProgressRecord.fromJson(
          Map<String, dynamic>.from(value),
        );
      }
    }
  }

  @override
  void dispose() {
    _auth?.changes.removeListener(_selectAccount);
    super.dispose();
  }

  @override
  QuizProgressRecord? getQuizProgress(String quizId) => _records[quizId];

  @override
  int getCompletedQuizzesCount() =>
      _records.values.where((r) => r.attemptsCount > 0).length;

  @override
  int getDailySolvedCount() {
    final savedDate = _store.read<String>('$_prefix$_dailyDateKey');
    if (savedDate != _todayKey()) return 0;
    return _store.read<int>('$_prefix$_dailyCountKey') ?? 0;
  }

  @override
  String? getLastSubjectId() => _store.read<String>('$_prefix$_lastSubjectKey');

  @override
  String? getLastTopicId() => _store.read<String>('$_prefix$_lastTopicKey');

  @override
  Future<void> saveQuizResult(QuizAttemptResult result) async {
    final prefix = _prefix!;
    final prev = _records[result.quizId];
    final next = QuizProgressRecord(
      quizId: result.quizId,
      bestScorePercent:
          math.max(prev?.bestScorePercent ?? 0, result.scorePercent),
      earnedStars: math.max(prev?.earnedStars ?? 0, result.earnedStars),
      attemptsCount: (prev?.attemptsCount ?? 0) + 1,
      updatedAt: _now(),
    );
    _records[result.quizId] = next;

    final encoded = <String, dynamic>{
      for (final entry in _records.entries) entry.key: entry.value.toJson(),
    };
    final today = _todayKey();
    final nextDaily = getDailySolvedCount() + result.totalCount;
    await _store.write('$prefix$_quizMapKey', encoded);
    await _store.write('$prefix$_dailyDateKey', today);
    await _store.write('$prefix$_dailyCountKey', nextDaily);
    await _store.write('$prefix$_lastSubjectKey', result.subjectId);
    await _store.write('$prefix$_lastTopicKey', result.topicId);

    notifyListeners();
  }

  String _todayKey() {
    final dt = _now();
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }
}
