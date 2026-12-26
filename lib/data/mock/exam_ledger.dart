import 'exam_bank.dart';

class ExamPlan {
  ExamPlan._(this.key, this.title, this.items);
  final String key, title;
  final List<ExamItem> items;
  String get subjectId => key.split('/').first;
  int get minutes => 35;

  // Freeze the published order. Resume and review both use the same key.
  static ExamPlan restore(String key) => _plans.putIfAbsent(key, () {
        final subject = key.split('/').first;
        final batch = int.parse(key.split('/').last);
        final sections = ExamBank.sections(subject);
        final start = batch * 25;
        return ExamPlan._(
            key,
            ExamBank.units[subject]!,
            [
              for (int i = start; i < start + 25; i++)
                ExamBank.item(
                    sections[i % sections.length], 20 + i ~/ sections.length)
            ]);
      });
  static final _plans = <String, ExamPlan>{};
}

class ExamRun {
  ExamRun(
    this.plan,
    this.id,
    this.start, {
    this.position = 0,
    this.answers = const {},
    this.flags = const {},
    this.end,
    this.day,
    this.charged = 0,
  });
  final ExamPlan plan;
  final int id, position;
  final DateTime start;
  final DateTime? end;
  final int? day;
  final int charged;

  final Map<int, String> answers;
  final Set<int> flags;
  DateTime get deadline => start.add(Duration(minutes: plan.minutes));
  bool expired(DateTime now) => !now.isBefore(deadline);
  int get correct =>
      answers.entries.where((e) => plan.items[e.key].correct(e.value)).length;
  int get blanks => plan.items.length - answers.length;

  ExamRun update(
          {int? position,
          Map<int, String>? answers,
          Set<int>? flags,
          DateTime? finish,
          int? day}) =>
      ExamRun(
        plan,
        id,
        start,
        position: position ?? this.position,
        answers: answers ?? this.answers,
        flags: flags ?? this.flags,
        end: finish,
        day: day,
        charged: charged,
      );

  Map<String, dynamic> toJson() => {
        'key': plan.key,
        'id': id,
        'start': start.millisecondsSinceEpoch,
        'position': position,
        'answers': answers.map((k, v) => MapEntry('$k', v)),
        'flags': flags.toList(),
        'end': end?.millisecondsSinceEpoch,
        'day': day,
        'charged': charged,
      };
  factory ExamRun.read(Map data) => ExamRun(
      ExamPlan.restore(data['key']),
      data['id'],
      DateTime.fromMillisecondsSinceEpoch(data['start'], isUtc: true),
      position: data['position'],
      answers: {
        for (final e in (data['answers'] as Map).entries)
          int.parse(e.key): e.value
      },
      flags: Set<int>.from(data['flags']),
      charged: data['charged'] ?? 0,
      day: data['day'],
      end: data['end'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(data['end'], isUtc: true));
}

class ExamLedger {
  const ExamLedger({this.active, this.history = const []});
  final ExamRun? active;
  final List<ExamRun> history;
  Iterable<ExamRun> results(String subject) =>
      history.where((r) => r.plan.subjectId == subject);
  int best(String subject) =>
      results(subject).fold(0, (a, r) => a > r.correct ? a : r.correct);
  int price(String subject) => results(subject).isEmpty ? 70 : 50;
  ExamPlan? offer(String subject) {
    final count = results(subject).length;
    if (!ExamBank.units.containsKey(subject) || count >= 4) return null;
    return ExamPlan.restore('$subject/v1/$count');
  }

  ExamLedger replace(ExamRun run) => run.end == null
      ? ExamLedger(active: run, history: history)
      : ExamLedger(history: [run, ...history]);
  Map<String, dynamic> toJson() => {
        'active': active?.toJson(),
        'history': [for (final r in history) r.toJson()]
      };
  factory ExamLedger.read(Map? data) => data == null
      ? const ExamLedger()
      : ExamLedger(
          active: data['active'] == null ? null : ExamRun.read(data['active']),
          history: [for (final r in data['history']) ExamRun.read(r)]);
}
