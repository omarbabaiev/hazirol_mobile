import '../../core/baku_clock.dart';
import '../../data/api/api_progress_repository.dart';
import '../../data/models/daily_records.dart';
import '../../data/repositories/progress_repository.dart';
import '../rewards/highlights.dart';

/// Capture values before the repository replaces its records on quiz completion.
class WeeklyBaseline {
  WeeklyBaseline(this.monday, this.targets);
  final int monday;
  final Map<WeeklyMetric, int> targets;

  static WeeklyRecords? _week(ProgressRepository repo) => switch (repo) {
        ApiProgressRepository api => api.historyWeek,
        DailyRecordSource source => source.dailyRecords.weekly,
        _ => null,
      };

  static WeeklyBaseline? capture(ProgressRepository repo) {
    final week = _week(repo);
    if (week == null || repo is! DailyRecordSource) return null;
    final best = (repo as DailyRecordSource).dailyRecords.weekly;
    final monday = BakuClock.monday(BakuClock.now()).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final targets = <WeeklyMetric, int>{};
    for (final metric in WeeklyMetric.values) {
      final record = best.best(metric);
      // Only celebrate overtaking a previous week's personal best once.
      if (record.value > 0 &&
          record.day != null &&
          record.day! < monday &&
          week.current(metric, monday) <= record.value) {
        targets[metric] = record.value;
      }
    }
    return WeeklyBaseline(monday, targets);
  }

  HighlightItem? highlight(ProgressRepository repo) {
    final week = _week(repo);
    if (week == null ||
        BakuClock.monday(BakuClock.now()).millisecondsSinceEpoch ~/
                Duration.millisecondsPerDay !=
            monday) {
      return null;
    }
    const labels = [
      'düzgün cavab',
      'ulduz',
      'qüsursuz test',
      'aktiv gün',
      'mövzu',
      'nəticəsi yaxşılaşan test'
    ];
    final crossed = targets.entries
        .where((e) => week.current(e.key, monday) > e.value)
        .toList();
    if (crossed.isEmpty) return null;
    final first = crossed.first;
    final total = week.current(first.key, monday);
    return HighlightItem(Highlight.record,
        from: first.value,
        to: total,
        sample: false,
        recordSuffix: '',
        customTitle: crossed.length == 1
            ? 'Yeni həftəlik rekord!'
            : '${crossed.length} yeni həftəlik rekord!',
        customDetail:
            'Bu həftə $total ${labels[first.key.index]}! Əvvəlki rekordun ${first.value} idi.');
  }
}
