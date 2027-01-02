import '../../core/navigation/app_shell.dart';
import '../world/recap.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/data/api/api_progress_repository.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import '../../core/design_system/app_palette.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/widgets/tactile_button.dart';
import 'profile_typography.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

const _names = [
  'Düzgün cavab',
  'Ulduz',
  'Qüsursuz test',
  'Aktiv gün',
  'Mövzu',
  'Nəticəsi yaxşılaşan test'
];
const _days = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];
const _bold = TextStyle(fontWeight: FontWeight.w700, fontSize: AppFontSize.lg);

class _Week {
  _Week(this.records, this.best, this.date);
  final WeeklyRecords? records;
  final WeeklyRecords best;
  final DateTime date;
  late final day = date.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  late final monday = day - date.weekday + 1;
  late final previous = records?.forWeek(day - 7);
  late final active = value(WeeklyMetric.days);
  late final answers = records?.forWeek(day)?.answers;
  int value(WeeklyMetric m) => records?.current(m, day) ?? 0;
  String get range {
    String short(DateTime d) =>
        '${d.day}.${d.month.toString().padLeft(2, "0")}';
    return '${short(BakuClock.monday(date))} – ${short(date)}';
  }

  String get title {
    if (records == null) return 'Hesabat hələ yüklənməyib';
    if (active == 0) return 'Bu həftə ilk testini həll et!';
    final record = best.best(WeeklyMetric.correct);
    if (value(WeeklyMetric.correct) > 0 &&
        record.day != null &&
        record.day! >= monday &&
        record.day! < monday + 7 &&
        record.value == value(WeeklyMetric.correct)) {
      return 'Yeni həftəlik rekord!';
    }
    return active == 7 ? 'Hər gün məşq etdin!' : 'Əla gedirsən!';
  }

  MascotMood get mood => active == 0
      ? MascotMood.encouraging
      : active >= 5
          ? MascotMood.celebrating
          : MascotMood.proud;
}

Widget _watch(BuildContext context, Widget Function(_Week) build) {
  final repo = AppScope.of(context).progressRepository;
  return ListenableBuilder(
      listenable: repo.changes,
      builder: (_, __) {
        final best = switch (repo) {
          DailyRecordSource source => source.dailyRecords.weekly,
          _ => WeeklyRecords()
        };
        return build(_Week(
            repo is ApiProgressRepository ? repo.historyWeek : best,
            best,
            BakuClock.now()));
      });
}

void _open(BuildContext context, {bool previous = false}) {
  final shell = AppShellScope.maybeOf(context);
  Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) =>
              withAppShell(shell, WeeklyReport(previous: previous))));
}

class WeeklySummaryCard extends StatelessWidget {
  const WeeklySummaryCard({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _watch(
        context,
        (w) => Material(
            color: Color.alphaBlend(p.primary.withAlpha(21), p.surface),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: p.primary.withAlpha(110), width: 1.5)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: () => _open(context),
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Row(children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text('BU HƏFTƏ · ${w.range}',
                                  style: profileHeading(context)),
                              const SizedBox(height: 5),
                              Text(w.title, style: _bold)
                            ])),
                        HazirolMascot(size: 54, mood: w.mood)
                      ]),
                      if (w.active > 0) ...[
                        if (w.answers != null) _Activity(w),
                        const SizedBox(height: 16),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (m, icon) in const [
                                (
                                  WeeklyMetric.correct,
                                  AppIconAssets.statusCorrect
                                ),
                                (WeeklyMetric.stars, AppIconAssets.starFilled),
                                (WeeklyMetric.days, AppIconAssets.streakFlame)
                              ])
                                Expanded(
                                    child: Column(children: [
                                  Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      alignment: WrapAlignment.center,
                                      spacing: 4,
                                      children: [
                                        AppSvgIcon(icon, size: 19),
                                        Text(
                                            '${w.value(m)}${m == WeeklyMetric.days ? "/7" : ""}',
                                            style: _bold)
                                      ]),
                                  Text(_names[m.index],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: AppFontSize.sm, color: p.muted))
                                ]))
                            ])
                      ],
                      Divider(height: 26, color: p.borderStrong),
                      const Row(children: [
                        Expanded(
                            child: Text('Həftəlik hesabata bax',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Icon(Icons.chevron_right_rounded)
                      ])
                    ])))));
  }
}

class _Activity extends StatelessWidget {
  const _Activity(this.week, {this.chart = false});
  final _Week week;
  final bool chart;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final values = week.answers!;
    final peak = math.max(1, values.reduce(math.max));
    return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (i, n) in values.indexed)
            Expanded(
                child: Semantics(
                    label: '${_days[i]}, $n cavab',
                    excludeSemantics: true,
                    child: Column(children: [
                      if (chart && n > 0)
                        FittedBox(
                            child: Text('$n',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                      const SizedBox(height: 4),
                      Container(
                          width: chart ? 20 : 26,
                          height: chart ? 6 + 68 * n / peak : 26,
                          decoration: BoxDecoration(
                              color: n > 0 ? p.primary : p.border,
                              borderRadius: BorderRadius.circular(14)),
                          child: !chart && n > 0
                              ? Icon(Icons.check_rounded,
                                  size: 19,
                                  color: AppColors.onAccent(p.primary))
                              : null),
                      const SizedBox(height: 5),
                      Text(_days[i],
                          style: TextStyle(
                              color: p.muted, fontWeight: FontWeight.w600))
                    ])))
        ]));
  }
}

class WeeklyReport extends StatefulWidget {
  const WeeklyReport({super.key, this.previous = false, this.onPractice});
  final VoidCallback? onPractice;
  final bool previous;
  @override
  State<WeeklyReport> createState() => _WeeklyReportState();
}

class _WeeklyReportState extends State<WeeklyReport> {
  late bool previous = widget.previous;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
        appBar: AppBar(title: const Text('Həftəlik hesabat')),
        body: SafeArea(
            child: _watch(context, (now) {
          final past = previous && now.previous != null;
          final w = past
              ? _Week(now.previous, now.best,
                  BakuClock.monday(now.date).subtract(const Duration(days: 1)))
              : now;
          final last =
              now.previous?.current(WeeklyMetric.correct, now.day - 7) ?? 0;
          final delta = w.value(WeeklyMetric.correct) - last;
          return ListView(
              key: ValueKey(past),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Row(children: [
                  IconButton(
                      tooltip: 'Keçən həftə',
                      onPressed: past || now.previous == null
                          ? null
                          : () => setState(() => previous = true),
                      icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(
                      child: Text(w.range,
                          textAlign: TextAlign.center, style: _bold)),
                  IconButton(
                      tooltip: 'Bu həftə',
                      onPressed:
                          past ? () => setState(() => previous = false) : null,
                      icon: const Icon(Icons.chevron_right_rounded))
                ]),
                Center(child: HazirolMascot(mood: w.mood, size: 94)),
                Text(past ? 'Keçən həftənin nəticələri' : w.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall),
                if (!past && last > 0)
                  Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                          'Keçən həftə $last düzgün cavab vermişdin.${delta > 0 ? " Artıq $delta cavab çoxdur!" : ""}',
                          textAlign: TextAlign.center)),
                if (w.active > 0) ...[
                  const SizedBox(height: 18),
                  TactileButton(
                      label: 'Həftəmin hekayəsi',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (_) => WeeklyStory(w.records!, w.day)))),
                  if (w.answers != null) ...[
                    const SizedBox(height: 26),
                    Text('CAVABLANDIRILAN SUALLAR',
                        style: profileHeading(context)),
                    _Activity(w, chart: true)
                  ],
                  const SizedBox(height: 26),
                  Text('NƏTİCƏLƏRİN', style: profileHeading(context)),
                  for (final (a, b) in const [
                    (WeeklyMetric.correct, WeeklyMetric.stars),
                    (WeeklyMetric.perfect, WeeklyMetric.days),
                    (WeeklyMetric.topics, WeeklyMetric.improved)
                  ])
                    Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              for (final m in [a, b]) ...[
                                if (m == b) const SizedBox(width: 12),
                                Expanded(
                                    child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                            color: p.surface,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: p.border, width: 2)),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text('${w.value(m)}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .headlineSmall),
                                              Text(_names[m.index],
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600)),
                                              const Spacer(),
                                              const SizedBox(height: 10),
                                              Text(
                                                  'Rekord · ${math.max(w.value(m), w.best.best(m).value)}',
                                                  style: TextStyle(
                                                      color: p.muted,
                                                      fontSize: AppFontSize.sm))
                                            ])))
                              ]
                            ]))),
                  const SizedBox(height: 24),
                  Row(children: [
                    const Icon(Icons.lightbulb_outline_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(w.active < 7
                            ? 'Növbəti hədəfin həftədə ${w.active + 1} gün məşq etmək olsun.'
                            : 'Tempini qoru, çətinlik çəkdiyin testləri təkrarla.'))
                  ])
                ],
                const SizedBox(height: 22),
                if (w.records == null)
                  TactileButton(
                      label: 'Yenidən cəhd et',
                      onPressed: () async {
                        final repo = AppScope.of(context).progressRepository;
                        if (repo is ApiProgressRepository) {
                          await repo.syncRemote();
                        }
                      })
                else
                  TactileButton(
                      label: w.active == 0 ? 'Məşqə başla' : 'Məşqə davam et',
                      onPressed: () {
                        returnToSubjects(context);
                        widget.onPractice?.call();
                      }),
              ]);
        })));
  }
}

class WeeklyBanner extends StatefulWidget {
  const WeeklyBanner({super.key});
  @override
  State<WeeklyBanner> createState() => _WeeklyBannerState();
}

class _WeeklyBannerState extends State<WeeklyBanner> {
  int? dismissed;
  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final user = deps.authRepository.currentUser;
    if (user == null) return const SizedBox.shrink();
    final key = 'weeklyBanner.${user.id}';
    return _watch(context, (w) {
      if (dismissed == w.monday ||
          deps.profileStore.read<int>(key) == w.monday ||
          (w.previous?.current(WeeklyMetric.days, w.day - 7) ?? 0) == 0) {
        return const SizedBox.shrink();
      }
      void close() {
        setState(() => dismissed = w.monday);
        deps.profileStore.write(key, w.monday);
      }

      return Material(
          color: context.palette.primaryTint,
          child: ListTile(
              leading: const Icon(Icons.insights_rounded),
              title: const Text('Həftəlik hesabatın hazırdır!',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Keçən həftənin nəticələrinə bax'),
              onTap: () {
                close();
                _open(context, previous: true);
              },
              trailing: IconButton(
                  tooltip: 'Bağla',
                  onPressed: close,
                  icon: const Icon(Icons.close_rounded))));
    });
  }
}
