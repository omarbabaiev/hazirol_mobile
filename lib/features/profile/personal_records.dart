import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/chunky_progress_bar.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/data/models/daily_records.dart';
import 'package:hazirol_mobile/data/repositories/reward_repository.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:share_plus/share_plus.dart';

import 'profile_typography.dart';

int? _streakDay(RewardState? wallet, int best) {
  if (wallet == null || best <= 0) return null;
  final days = {...wallet.practiceDays, ...wallet.repairs, ...wallet.frozenDays}
      .toList()
    ..sort();
  int? previous;
  var length = 0;
  for (final day in days) {
    length = previous == day - 1 ? length + 1 : 1;
    if (length == best) return day;
    previous = day;
  }
  return null;
}

class _Record {
  const _Record(
    this.asset,
    this.title,
    this.best,
    this.bg,
    this.color,
    this.description, {
    this.hint,
    this.weekRange = false,
  });

  final String? hint;
  final bool weekRange;
  final String asset;
  final String title;
  final PersonalBest best;
  final Color bg;
  final Color color;
  final String Function(int) description;

  bool get isSet => best.value > 0;

  String get message => best.value == 0
      ? hint ?? 'İlk rekordunu qoymaq üçün test həll et!'
      : description(best.value);

  String get date {
    final day = best.day;
    if (day == null) {
      return best.value == 0 ? 'Hələ rekord yoxdur' : 'Bütün dövr';
    }
    final d = DateTime.fromMillisecondsSinceEpoch(
      day * Duration.millisecondsPerDay,
      isUtc: true,
    );
    const months = [
      'yan',
      'fev',
      'mar',
      'apr',
      'may',
      'iyn',
      'iyl',
      'avq',
      'sen',
      'okt',
      'noy',
      'dek',
    ];
    if (weekRange) {
      final start = d.subtract(Duration(days: d.weekday - 1));
      final end = start.add(const Duration(days: 6));
      return '${start.day} ${months[start.month - 1]} – ${end.day} ${months[end.month - 1]} ${end.year}';
    }
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

List<_Record> _buildAllRecords(BuildContext context, AchievementReport report) {
  final deps = AppScope.maybeOf(context);
  final progress = deps?.progressRepository;
  final daily = switch (progress) {
    DailyRecordSource p => p.dailyRecords,
    _ => DailyRecords(),
  };
  final local = progress is LocalProgressRepository;
  return [
    _Record(
      'streak',
      'Ən uzun seriya',
      (
        value: report.bestStreak,
        day: _streakDay(deps?.rewards.state, report.bestStreak),
      ),
      const Color(0xff3d1516),
      const Color(0xffffa52e),
      (n) => '$n gün ardıcıl məşq etmisən!',
    ),
    _Record(
      'xp',
      local ? 'Gündəlik XP' : 'Ümumi XP',
      local ? daily.best(DailyMetric.xp) : (value: report.xp, day: null),
      const Color(0xff382004),
      const Color(0xffffd32e),
      (n) => local
          ? 'Bir gündə $n XP qazanmısan!'
          : 'Ümumilikdə $n XP qazanmısan!',
    ),
    _Record(
      'perfect',
      'Qüsursuz testlər',
      daily.best(DailyMetric.perfect),
      const Color(0xff07372e),
      const Color(0xff88f862),
      (n) => 'Bir gündə $n testi səhvsiz həll etmisən!',
    ),
    _Record(
      'passed',
      'Keçilən testlər',
      daily.best(DailyMetric.passed),
      const Color(0xff102b4b),
      const Color(0xff6ceaff),
      (n) => 'Bir gündə $n testdən keçmisən!',
    ),
    _Record(
      'stars',
      'Gündəlik ulduzlar',
      daily.best(DailyMetric.stars),
      const Color(0xff301746),
      const Color(0xffeab5ff),
      (n) => 'Bir gündə $n ulduz qazanmısan!',
    ),
    _Record(
      'answered',
      'Günün sualları',
      daily.best(DailyMetric.answered),
      const Color(0xff08336A),
      const Color(0xff81EAFF),
      (n) => 'Bir gündə $n suala cavab vermisən!',
    ),
    _Record(
      'correct',
      'Düzgün cavablar',
      daily.best(DailyMetric.correct),
      const Color(0xff064842),
      const Color(0xff76FFCF),
      (n) => 'Bir gündə $n düzgün cavab vermisən!',
    ),
    _Record(
      'single',
      'Bir testdə ən çox doğru',
      daily.best(DailyMetric.single),
      const Color(0xff551B50),
      const Color(0xffFFB3E5),
      (n) => 'Bir testdə $n suala düzgün cavab vermisən!',
    ),
    _Record(
      'topics',
      'Fərqli mövzular',
      daily.best(DailyMetric.topics),
      const Color(0xff073F57),
      const Color(0xff8EFFF7),
      (n) => 'Bir gündə $n fərqli mövzu üzrə məşq etmisən!',
    ),
    _Record(
      'variety',
      'Fərqli testlər',
      daily.best(DailyMetric.variety),
      const Color(0xff32247D),
      const Color(0xffC3BCFF),
      (n) => 'Bir gündə $n fərqli testdən keçmisən!',
    ),
    _Record(
      'triple',
      'Üçulduzlu testlər',
      daily.best(DailyMetric.triple),
      const Color(0xff673109),
      const Color(0xffFFE586),
      (n) => 'Bir gündə $n dəfə üç ulduz qazanmısan!',
    ),
    _Record(
      'flawless',
      'Səhvsiz test seriyası',
      daily.best(DailyMetric.flawless),
      const Color(0xff691D36),
      const Color(0xffFFAFB6),
      (n) => 'Bir gündə ardıcıl $n testi səhvsiz bitirmisən!',
    ),
    _Record(
      'weekCorrect',
      'Həftənin cavabları',
      daily.weekly.best(WeeklyMetric.correct),
      const Color(0xff064268),
      const Color(0xff86F6FF),
      (n) => 'Bir həftədə $n suala düzgün cavab vermisən!',
      hint: 'İlk düzgün cavabınla rekordu aç.',
      weekRange: true,
    ),
    _Record(
      'weekStars',
      'Həftənin ulduzları',
      daily.weekly.best(WeeklyMetric.stars),
      const Color(0xff351D79),
      const Color(0xffE1BCFF),
      (n) => 'Bir həftədə $n ulduz qazanmısan!',
      hint: 'Testdə ən azı 50% nəticə göstər və ilk ulduzunu qazan.',
      weekRange: true,
    ),
    _Record(
      'weekPerfect',
      'Həftənin tam balları',
      daily.weekly.best(WeeklyMetric.perfect),
      const Color(0xff722F16),
      const Color(0xffFFD574),
      (n) => 'Bir həftədə $n testi səhvsiz bitirmisən!',
      hint: 'Bir testi səhvsiz bitir.',
      weekRange: true,
    ),
    _Record(
      'weekDays',
      'Aktiv günlər',
      daily.weekly.best(WeeklyMetric.days),
      const Color(0xff06503D),
      const Color(0xff8DFFD6),
      (n) => 'Bir həftənin $n günündə məşq etmisən!',
      hint: 'Bu gün ən azı bir suala cavab ver.',
      weekRange: true,
    ),
    _Record(
      'weekTopics',
      'Mövzu müxtəlifliyi',
      daily.weekly.best(WeeklyMetric.topics),
      const Color(0xff113675),
      const Color(0xffA2DFFF),
      (n) => 'Bir həftədə $n fərqli mövzuda sual cavablandırmısan!',
      hint: 'İstənilən mövzuda bir suala cavab ver.',
      weekRange: true,
    ),
    _Record(
      'weekImproved',
      'Yaxşılaşan nəticələr',
      daily.weekly.best(WeeklyMetric.improved),
      const Color(0xff681542),
      const Color(0xffFFADD9),
      (n) => 'Bir həftədə $n fərqli testin ulduz sayını artırmısan!',
      hint: 'Bir testi yenidən həll edib ulduz sayını artır.',
      weekRange: true,
    ),
  ];
}

class PersonalRecords extends StatelessWidget {
  const PersonalRecords({super.key, required this.report});

  final AchievementReport report;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final all = _buildAllRecords(context, report);
    final achievedCount = all.where((r) => r.isSet).length;
    final previewOrder = [
      ...all.where((r) => r.isSet),
      ...all.where((r) => !r.isSet),
    ].take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            AppHaptics.light();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _PersonalRecordsScreen(records: all),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: [
              Expanded(
                child: Text('Şəxsi rekordlar', style: profileHeading(context)),
              ),
              Text(
                '$achievedCount / ${all.length}',
                style: profileHeading(context),
              ),
              Icon(Icons.chevron_right_rounded, color: p.muted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final record in previewOrder)
              Expanded(child: _RecordPreview(record: record)),
          ],
        ),
      ],
    );
  }
}

class _PersonalRecordsScreen extends StatelessWidget {
  const _PersonalRecordsScreen({required this.records});

  final List<_Record> records;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final achieved = records.where((r) => r.isSet).length;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        title: Text(
          'Şəxsi rekordlar',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Divider(height: 2, thickness: 2, color: p.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                Row(
                  children: [
                    const AppSvgIcon(AppIconAssets.crown, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Kolleksiyam',
                                  style: text.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                '$achieved / ${records.length}',
                                style: text.labelLarge?.copyWith(
                                  color: p.muted,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          ChunkyProgressBar(
                            value:
                                records.isEmpty ? 0 : achieved / records.length,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = MediaQuery.textScalerOf(context).scale(14);
                    final columns = scale > 24 || constraints.maxWidth < 260
                        ? 1
                        : constraints.maxWidth >= 500
                            ? 3
                            : 2;
                    final width =
                        (constraints.maxWidth - 10 * (columns - 1)) / columns;
                    final badgeSize = (width - 36).clamp(64.0, 104.0);
                    return Wrap(
                      spacing: 10,
                      runSpacing: 14,
                      children: [
                        for (final record in records)
                          _RecordCard(
                            record: record,
                            width: width,
                            badgeSize: badgeSize,
                            heroScope: 'grid-record',
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordPreview extends StatelessWidget {
  const _RecordPreview({required this.record});

  final _Record record;

  @override
  Widget build(BuildContext context) {
    final heroTag = 'profile-record-${record.asset}';
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          '${record.title}, ${record.isSet ? record.best.value : record.date}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          AppHaptics.light();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => _RecordDetail(record, heroTag: heroTag),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _Badge(record, 96, heroTag: heroTag),
          ),
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.width,
    required this.badgeSize,
    required this.heroScope,
  });

  final _Record record;
  final double width;
  final double badgeSize;
  final String heroScope;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final heroTag = '$heroScope-${record.asset}';
    return Semantics(
      button: true,
      label: [record.title, if (record.isSet) record.best.value, record.date]
          .join(', '),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: p.border, offset: const Offset(0, 3))],
        ),
        child: Material(
          color: Color.alphaBlend(
            record.color.withValues(alpha: record.isSet ? .115 : .035),
            p.surface,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: p.border, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              AppHaptics.light();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => _RecordDetail(record, heroTag: heroTag),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
              child: Column(
                children: [
                  _Badge(record, badgeSize, heroTag: heroTag),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      record.title,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      record.date,
                      style: text.bodySmall?.copyWith(
                        color: p.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.r, this.size, {required this.heroTag});

  final _Record r;
  final double size;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final digits = r.best.value.toString();
    final style = TextStyle(
      fontSize: size * .25,
      height: 1.12,
      fontWeight: FontWeight.w700,
    );
    return Hero(
      tag: heroTag,
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              SvgPicture.asset(
                'assets/icons/achievements/record_${r.asset}.svg',
                height: size * .86,
                colorFilter: r.isSet
                    ? null
                    : ColorFilter.mode(
                        Color.lerp(palette.borderStrong, palette.muted, .32)!,
                        BlendMode.srcIn,
                      ),
              ),
              if (r.isSet)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.all(size * .023),
                      child: Stack(
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              digits,
                              textScaler: TextScaler.noScaling,
                              style: style.copyWith(
                                foreground: Paint()
                                  ..style = PaintingStyle.stroke
                                  ..strokeJoin = StrokeJoin.round
                                  ..strokeWidth = size * .045
                                  ..color = r.bg,
                              ),
                            ),
                          ),
                          Text(
                            digits,
                            textScaler: TextScaler.noScaling,
                            style: style.copyWith(color: r.color),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordDetail extends StatelessWidget {
  const _RecordDetail(this.r, {required this.heroTag});

  final _Record r;
  final String heroTag;

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox;
    try {
      await Share.share(
        'İzi • ${r.title} · ${r.date}\n${r.message}',
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paylaşmaq mümkün olmadı.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: r.bg,
      appBar: AppBar(
        backgroundColor: r.bg,
        foregroundColor: Colors.white,
        title: Text(r.title),
        centerTitle: true,
        leading: const IziCloseButton(),
        actions: [
          if (r.best.value > 0)
            Builder(
              builder: (ctx) => IconButton(
                tooltip: 'Paylaş',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => _share(ctx),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, limits) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: limits.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Badge(
                        r,
                        (limits.maxWidth * .72).clamp(120.0, 320.0),
                        heroTag: heroTag,
                      ),
                      const SizedBox(height: 32),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          r.date.toUpperCase(),
                          style: text.titleSmall?.copyWith(
                            color: r.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        r.message,
                        textAlign: TextAlign.center,
                        style: text.headlineSmall?.copyWith(
                          color: r.color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
