abstract interface class DailyRecordSource {
  DailyRecords get dailyRecords;
}

enum DailyMetric {
  xp,
  perfect,
  passed,
  stars,
  answered,
  correct,
  single,
  topics,
  variety,
  triple,
  flawless
}

typedef PersonalBest = ({int value, int? day});

/// Calendar days are UTC ordinals of the user's calendar date, as in rewards.
class DailyRecords {
  DailyRecords();

  final weekly = WeeklyRecords();

  final _best = <DailyMetric, PersonalBest>{};
  final _today = <DailyMetric, int>{};
  int? _day;
  final _topics = <String>{};
  final _passedIds = <String>{};
  int _activeDays = 0;
  int _totalCorrect = 0;
  int get activeDays => _activeDays;
  int get totalCorrect => _totalCorrect;

  PersonalBest best(DailyMetric metric) =>
      _best[metric] ?? (value: 0, day: null);

  // Process attempts in calendar order so ties keep the first date.
  void add(int day,
      {int xp = 0,
      int stars = 0,
      bool perfect = false,
      int correct = 0,
      int wrong = 0,
      String? quizId,
      String? topicId}) {
    if (_day != null && day < _day!) return;
    if (_day != day) {
      _day = day;
      _today.clear();
      _topics.clear();
      _passedIds.clear();
    }
    void increment(DailyMetric metric, int by) {
      if (by <= 0) return;
      final total = (_today[metric] ?? 0) + by;
      _today[metric] = total;
      if (total > best(metric).value) _best[metric] = (value: total, day: day);
    }

    weekly._add(day, correct, wrong, stars, perfect, quizId, topicId,
        _today[DailyMetric.answered] ?? 0, _today[DailyMetric.correct] ?? 0);
    if (correct + wrong > 0) {
      if ((_today[DailyMetric.answered] ?? 0) == 0) _activeDays++;
      increment(DailyMetric.answered, correct + wrong);
      if (topicId != null && topicId.isNotEmpty && _topics.add(topicId)) {
        increment(DailyMetric.topics, 1);
      }
    }
    _totalCorrect += correct;
    increment(DailyMetric.correct, correct);
    if (correct > best(DailyMetric.single).value) {
      _best[DailyMetric.single] = (value: correct, day: day);
    }
    if (stars > 0 &&
        quizId != null &&
        quizId.isNotEmpty &&
        _passedIds.add(quizId)) {
      increment(DailyMetric.variety, 1);
    }
    if (stars == 3) increment(DailyMetric.triple, 1);
    if (perfect) {
      increment(DailyMetric.flawless, 1);
    } else if (quizId != null || correct + wrong > 0 || stars > 0) {
      // XP-only grants are not attempts and must not break a run.
      _today[DailyMetric.flawless] = 0;
    }
    increment(DailyMetric.xp, xp);
    increment(DailyMetric.stars, stars);
    if (stars > 0) increment(DailyMetric.passed, 1);
    if (perfect) increment(DailyMetric.perfect, 1);
  }

  Map<String, dynamic> toJson() => {
        'day': _day,
        'weekly': weekly._toJson(),
        'activeDays': _activeDays,
        'totalCorrect': _totalCorrect,
        'topicIds': _topics.toList(),
        'passedIds': _passedIds.toList(),
        for (final m in DailyMetric.values)
          m.name: [_today[m] ?? 0, best(m).value, best(m).day],
      };

  DailyRecords.fromJson(Map? data) {
    _day = data?['day'] as int?;
    weekly._restore(data?['weekly'] as Map?);
    _activeDays = data?['activeDays'] as int? ?? 0;
    _totalCorrect = data?['totalCorrect'] as int? ?? 0;
    _topics
        .addAll((data?['topicIds'] as List? ?? const []).whereType<String>());
    _passedIds
        .addAll((data?['passedIds'] as List? ?? const []).whereType<String>());
    for (final m in DailyMetric.values) {
      final row = data?[m.name];
      if (row is List && row.length == 3) {
        _today[m] = row[0] as int;
        _best[m] = (value: row[1] as int, day: row[2] as int?);
      }
    }
    // Old snapshots retain today's totals but no per-quiz history.
    if (_day != null && data?['weekly'] == null) {
      weekly._seedDay(_day!, _today, _topics);
    }
  }

  /// Constructs authoritative records directly from `GET /api/v1/progress/records`.
  factory DailyRecords.fromServerRecords(Map<String, dynamic> json) {
    final records = DailyRecords();
    records._activeDays = (json['activeDays'] as num?)?.toInt() ?? 0;
    records._totalCorrect = (json['totalCorrect'] as num?)?.toInt() ?? 0;
    final daily = json['daily'];
    if (daily is Map) {
      for (final m in DailyMetric.values) {
        final rec = daily[m.name];
        if (rec is Map) {
          final value = (rec['value'] as num?)?.toInt() ?? 0;
          final day = (rec['dayOrdinal'] as num?)?.toInt();
          records._best[m] = (value: value, day: day);
        }
      }
    }
    records.weekly._restoreServer(json);
    return records;
  }
}

enum WeeklyMetric { correct, stars, perfect, days, topics, improved }

/// Calendar weeks start on Monday. Only this week's quiz IDs are retained.
class WeeklyRecords {
  int? _monday;
  WeeklyRecords? _previous;
  final _answers = List<int>.filled(7, 0);

  WeeklyRecords? forWeek(int day) {
    final monday = day - (day + 3) % 7;
    if (_monday == monday) return this;
    return _previous?._monday == monday ? _previous : null;
  }

  // Older saved totals have no daily breakdown.
  List<int>? get answers =>
      _answers.where((n) => n > 0).length == (_current[WeeklyMetric.days] ?? 0)
          ? List.unmodifiable(_answers)
          : null;

  final _current = <WeeklyMetric, int>{};
  final _best = <WeeklyMetric, PersonalBest>{};
  final _topics = <String>{};
  final _stars = <String, int>{};
  final _improved = <String>{};
  int _recoveries = 0;
  int _steadyWeeks = 0;
  int _strongDays = 0;

  int current(WeeklyMetric metric, int day) =>
      _monday == day - (day + 3) % 7 ? _current[metric] ?? 0 : 0;
  int get recoveries => _recoveries;
  int get steadyWeeks => _steadyWeeks;
  int get strongDays => _strongDays;
  PersonalBest best(WeeklyMetric metric) =>
      _best[metric] ?? (value: 0, day: null);

  void _seedDay(int day, Map<DailyMetric, int> totals, Set<String> topics) {
    final correct = totals[DailyMetric.correct] ?? 0;
    _add(day, correct, (totals[DailyMetric.answered] ?? correct) - correct,
        totals[DailyMetric.stars] ?? 0, false, null, null, 0, 0);
    _topics.addAll(topics);
    void seed(WeeklyMetric metric, int value) {
      if (value <= 0) return;
      _current[metric] = value;
      _best[metric] = (value: value, day: day);
    }

    seed(WeeklyMetric.perfect, totals[DailyMetric.perfect] ?? 0);
    seed(WeeklyMetric.topics, topics.length);
  }

  void _add(int day, int correct, int wrong, int stars, bool perfect,
      String? quizId, String? topicId, int answeredToday, int correctToday) {
    // Day zero (1970-01-01) was a Thursday.
    final monday = day - (day + 3) % 7;
    if (_monday != monday) {
      _previous = _monday == monday - 7
          ? (WeeklyRecords()
            .._monday = _monday
            .._current.addAll(_current)
            .._answers.setAll(0, _answers))
          : null;
      _answers.fillRange(0, 7, 0);
      _monday = monday;
      _current.clear();
      _topics.clear();
      _stars.clear();
      _improved.clear();
    }
    void count(WeeklyMetric metric, [int amount = 1]) {
      if (amount <= 0) return;
      final value = (_current[metric] ?? 0) + amount;
      _current[metric] = value;
      if (value > best(metric).value) _best[metric] = (value: value, day: day);
    }

    count(WeeklyMetric.correct, correct);
    count(WeeklyMetric.stars, stars);
    if (perfect) count(WeeklyMetric.perfect);
    if (correct + wrong <= 0) return;
    _answers[day - monday] += correct + wrong;
    if (answeredToday == 0) {
      count(WeeklyMetric.days);
      if (_current[WeeklyMetric.days] == 3) _steadyWeeks++;
    }
    if (correctToday < 10 && correctToday + correct >= 10) _strongDays++;
    if (topicId != null && topicId.isNotEmpty && _topics.add(topicId)) {
      count(WeeklyMetric.topics);
    }
    if (quizId == null || quizId.isEmpty) return;
    final previous = _stars[quizId];
    if (previous == null || stars > previous) {
      _stars[quizId] = stars;
      if (previous == null) return;
      if (_improved.add(quizId)) count(WeeklyMetric.improved);
      if (previous == 0) _recoveries++;
    }
  }

  Map<String, dynamic> _toJson() => {
        'monday': _monday,
        'answers': _answers.toList(),
        if (_previous != null) 'previous': _previous!._toJson(),
        'topicsSeen': _topics.toList(),
        'quizStars': Map<String, int>.of(_stars),
        'raised': _improved.toList(),
        'recoveries': _recoveries,
        'steadyWeeks': _steadyWeeks,
        'strongDays': _strongDays,
        for (final metric in WeeklyMetric.values)
          metric.name: [
            _current[metric] ?? 0,
            best(metric).value,
            best(metric).day
          ],
      };

  void _restore(Map? data) {
    if (data == null) return;
    _monday = data['monday'] as int?;
    final answers = data['answers'];
    if (answers is List && answers.length == 7) {
      _answers.setAll(0, answers.cast<int>());
    }
    if (data['previous'] is Map) {
      _previous = WeeklyRecords().._restore(data['previous'] as Map);
    }
    _topics
        .addAll((data['topicsSeen'] as List? ?? const []).whereType<String>());
    _improved.addAll((data['raised'] as List? ?? const []).whereType<String>());
    _stars.addAll(Map<String, int>.from(data['quizStars'] as Map? ?? const {}));
    _recoveries = data['recoveries'] as int? ?? 0;
    _steadyWeeks = data['steadyWeeks'] as int? ?? 0;
    _strongDays = data['strongDays'] as int? ?? 0;
    for (final metric in WeeklyMetric.values) {
      final row = data[metric.name];
      if (row is List && row.length == 3) {
        _current[metric] = row[0] as int;
        _best[metric] = (value: row[1] as int, day: row[2] as int?);
      }
    }
  }

  void _restoreServer(Map<String, dynamic> json) {
    _recoveries = (json['recoveries'] as num?)?.toInt() ?? 0;
    _steadyWeeks = (json['steadyWeeks'] as num?)?.toInt() ?? 0;
    _strongDays = (json['strongDays'] as num?)?.toInt() ?? 0;
    final weekly = json['weekly'];
    if (weekly is Map) {
      for (final metric in WeeklyMetric.values) {
        final rec = weekly[metric.name];
        if (rec is Map) {
          final value = (rec['value'] as num?)?.toInt() ?? 0;
          final day = (rec['mondayOrdinal'] as num?)?.toInt();
          _best[metric] = (value: value, day: day);
        }
      }
    }
  }
}
