import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/features/streak/streak_art.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

/// Converts a calendar date to UTC day ordinal matching `LocalRewardRepository`.
int dateToOrdinal(int year, int month, int day) =>
    DateTime.utc(year, month, day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

const List<String> kAzMonths = [
  'Yanvar',
  'Fevral',
  'Mart',
  'Aprel',
  'May',
  'İyun',
  'İyul',
  'Avqust',
  'Sentyabr',
  'Oktyabr',
  'Noyabr',
  'Dekabr',
];

const List<String> kAzMonthsGenitive = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avqust',
  'sentyabr',
  'oktyabr',
  'noyabr',
  'dekabr',
];

const List<String> kAzWeekdays = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];

/// Normalized day sets consumed by [StreakCalendarSection].
class StreakCalendarData {
  const StreakCalendarData({
    required this.todayOrdinal,
    required this.activeDays,
    required this.frozenDays,
    required this.repairedDays,
    required this.currentStreak,
    required this.nextMilestone,
    this.suppressProjectedMilestone = false,
  });

  final int todayOrdinal;
  final Set<int> activeDays;
  final Set<int> frozenDays;
  final Set<int> repairedDays;
  final int currentStreak;
  final int nextMilestone;
  final bool suppressProjectedMilestone;

  bool isInChain(int ordinal) =>
      activeDays.contains(ordinal) ||
      frozenDays.contains(ordinal) ||
      repairedDays.contains(ordinal);

  /// Projected day ordinal when the user reaches [nextMilestone] if they
  /// practice daily from today (or tomorrow if already studied today).
  int? get projectedMilestoneOrdinal {
    if (suppressProjectedMilestone) return null;
    final remaining = nextMilestone - currentStreak;
    if (remaining <= 0 || remaining > 90) return null;
    return todayOrdinal + remaining - (isInChain(todayOrdinal) ? 0 : 1);
  }

  int activeDaysInMonth(int year, int month) {
    final count = DateUtils.getDaysInMonth(year, month);
    var total = 0;
    for (var d = 1; d <= count; d++) {
      final ord = dateToOrdinal(year, month, d);
      if (activeDays.contains(ord) || repairedDays.contains(ord)) total++;
    }
    return total;
  }

  int frozenDaysInMonth(int year, int month) {
    final count = DateUtils.getDaysInMonth(year, month);
    var total = 0;
    for (var d = 1; d <= count; d++) {
      if (frozenDays.contains(dateToOrdinal(year, month, d))) total++;
    }
    return total;
  }
}

/// Duolingo-style monthly calendar section with month switcher, two stat pills,
/// connecting amber streak bands, ice freeze droplets, and milestone flag.
class StreakCalendarSection extends StatefulWidget {
  const StreakCalendarSection({
    super.key,
    required this.data,
    required this.initialMonth,
  });

  final StreakCalendarData data;
  final DateTime initialMonth;

  @override
  State<StreakCalendarSection> createState() => _StreakCalendarSectionState();
}

class _StreakCalendarSectionState extends State<StreakCalendarSection> {
  static const int _maxBackMonths = 24;
  static const int _maxForwardMonths = 2;

  late final DateTime _baseMonth =
      DateTime(widget.initialMonth.year, widget.initialMonth.month);
  late int _offset = 0;
  int _slideDirection = 1;

  DateTime get _displayMonth =>
      DateTime(_baseMonth.year, _baseMonth.month + _offset);

  bool get _canGoPrev => _offset > -_maxBackMonths;
  bool get _canGoNext => _offset < _maxForwardMonths;

  void _shiftMonth(int delta) {
    final next = _offset + delta;
    if (next < -_maxBackMonths || next > _maxForwardMonths) return;
    AppHaptics.light();
    setState(() {
      _slideDirection = delta.sign;
      _offset = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final month = _displayMonth;
    final monthTitle = '${kAzMonths[month.month - 1]} ${month.year}';
    final activeCount = widget.data.activeDaysInMonth(month.year, month.month);
    final freezeCount = widget.data.frozenDaysInMonth(month.year, month.month);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Month header + chevrons
        Row(
          children: [
            Expanded(
              child: Text(
                monthTitle,
                key: const Key('streak_calendar_month'),
                style: text.headlineSmall?.copyWith(
                  fontSize: AppFontSize.xl,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: p.ink,
                ),
              ),
            ),
            _MonthChevron(
              key: const Key('streak_month_prev'),
              icon: PhosphorIconsBold.caretLeft,
              tooltip: 'Əvvəlki ay',
              enabled: _canGoPrev,
              onTap: () => _shiftMonth(-1),
            ),
            const SizedBox(width: 4),
            _MonthChevron(
              key: const Key('streak_month_next'),
              icon: PhosphorIconsBold.caretRight,
              tooltip: 'Növbəti ay',
              enabled: _canGoNext,
              onTap: () => _shiftMonth(1),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Two side-by-side stat pills
        Row(
          children: [
            Expanded(
              child: _CalendarStatCard(
                key: const Key('streak_month_active_stat'),
                icon: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.streak,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const PhosphorIcon(
                    PhosphorIconsBold.check,
                    size: 14,
                    color: Color(0xFF1A1200),
                  ),
                ),
                count: activeCount,
                label: 'Məşq günü',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CalendarStatCard(
                key: const Key('streak_month_freeze_stat'),
                icon: const StreakFreezeDropIcon(size: 22),
                count: freezeCount,
                label: 'Dondurma işlədildi',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Calendar grid card with swipe + animated slide
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -220 && _canGoNext) {
              _shiftMonth(1);
            } else if (vx > 220 && _canGoPrev) {
              _shiftMonth(-1);
            }
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
            decoration: BoxDecoration(
              color: p.canvas,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Weekday headers
                Row(
                  children: [
                    for (final label in kAzWeekdays)
                      Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: text.labelLarge?.copyWith(
                              fontSize: AppFontSize.sm,
                              fontWeight: FontWeight.w600,
                              color: p.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  transitionBuilder: (child, animation) {
                    final offsetTween = Tween<Offset>(
                      begin: Offset(_slideDirection * 0.28, 0),
                      end: Offset.zero,
                    ).chain(CurveTween(curve: Curves.easeOutCubic));
                    return SlideTransition(
                      position: animation.drive(offsetTween),
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: _MonthGrid(
                    key: ValueKey('${month.year}-${month.month}'),
                    year: month.year,
                    month: month.month,
                    data: widget.data,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthChevron extends StatelessWidget {
  const _MonthChevron({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      onPressed: enabled ? onTap : null,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      icon: PhosphorIcon(
        icon,
        size: 18,
        color: enabled ? p.muted : p.muted.withValues(alpha: 0.28),
      ),
    );
  }
}

class _CalendarStatCard extends StatelessWidget {
  const _CalendarStatCard({
    super.key,
    required this.icon,
    required this.count,
    required this.label,
  });

  final Widget icon;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: icon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  style: text.titleLarge?.copyWith(
                    fontSize: AppFontSize.lg,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    fontSize: AppFontSize.xs,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.year,
    required this.month,
    required this.data,
  });

  final int year;
  final int month;
  final StreakCalendarData data;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(year, month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final leadingBlanks = first.weekday - 1; // Monday = 0
    final totalCells = leadingBlanks + daysInMonth;
    final weekCount = (totalCells / 7).ceil();

    final rows = <List<int?>>[];
    for (var w = 0; w < weekCount; w++) {
      final row = <int?>[];
      for (var c = 0; c < 7; c++) {
        final idx = w * 7 + c - leadingBlanks + 1;
        row.add(idx >= 1 && idx <= daysInMonth ? idx : null);
      }
      rows.add(row);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var w = 0; w < rows.length; w++) ...[
          if (w > 0) const SizedBox(height: 8),
          _WeekRow(
            year: year,
            month: month,
            days: rows[w],
            data: data,
          ),
        ],
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.year,
    required this.month,
    required this.days,
    required this.data,
  });

  final int year;
  final int month;
  final List<int?> days;
  final StreakCalendarData data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final bandColor = AppColors.streak.withValues(alpha: isDark ? 0.22 : 0.20);
    final milestoneOrd = data.projectedMilestoneOrdinal;

    // Precompute chain flags for connecting amber pill bands.
    final inChain = [
      for (final d in days) d != null && data.isInChain(dateToOrdinal(year, month, d)),
    ];

    return SizedBox(
      height: 44,
      child: CustomPaint(
        painter: _WeekBandPainter(
          inChain: inChain,
          bandColor: bandColor,
        ),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _buildCell(context, days[i], milestoneOrd, p, isDark),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(
    BuildContext context,
    int? day,
    int? milestoneOrd,
    AppPalette p,
    bool isDark,
  ) {
    if (day == null) return const SizedBox.shrink();

    final ord = dateToOrdinal(year, month, day);
    final isFrozen = data.frozenDays.contains(ord);
    final isRepaired = data.repairedDays.contains(ord);
    final isActive = data.activeDays.contains(ord);
    final isToday = ord == data.todayOrdinal;
    final isMilestone = milestoneOrd != null && ord == milestoneOrd && !data.isInChain(ord);

    final prevInChain = data.isInChain(ord - 1);
    final nextInChain = data.isInChain(ord + 1);
    final isEndpoint = !prevInChain || !nextInChain;

    final darkInk = const Color(0xFF131F23);
    final activeAmberText =
        isDark ? AppColors.streak : const Color(0xFF9C4900);

    Widget badge;
    String? semanticSuffix;
    String? notice;

    if (isFrozen) {
      semanticSuffix = 'seriya donduruldu';
      notice = '$day ${kAzMonthsGenitive[month - 1]}: Seriya donduruldu';
      badge = StreakFreezeDropIcon(
        size: 36,
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            color: darkInk,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    } else if (isRepaired) {
      semanticSuffix = 'seriya bərpa olundu';
      notice = '$day ${kAzMonthsGenitive[month - 1]}: Seriya bərpa olundu';
      badge = Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.info,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            color: darkInk,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    } else if (isActive && isEndpoint) {
      semanticSuffix = 'məşq günü';
      notice = '$day ${kAzMonthsGenitive[month - 1]}: Məşq günü';
      badge = Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.streak,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            color: darkInk,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    } else if (isActive) {
      semanticSuffix = 'məşq günü';
      notice = '$day ${kAzMonthsGenitive[month - 1]}: Məşq günü';
      badge = Center(
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: FontWeight.w700,
            color: activeAmberText,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    } else if (isMilestone) {
      semanticSuffix = '${data.nextMilestone} günlük hədəf';
      notice =
          '$day ${kAzMonthsGenitive[month - 1]}: ${data.nextMilestone} günlük seriya hədəfi';
      badge = Stack(
        alignment: Alignment.center,
        children: [
          const MilestoneFlagIcon(size: 38),
          Text(
            '$day',
            style: TextStyle(
              fontSize: AppFontSize.md,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.streak : const Color(0xFFB45309),
              height: 1.0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    } else {
      badge = Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: isToday
            ? BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.borderStrong,
                  width: 1.8,
                ),
              )
            : null,
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
            color: isToday ? p.ink : p.muted.withValues(alpha: 0.72),
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    return Semantics(
      label: semanticSuffix == null
          ? '$day ${kAzMonthsGenitive[month - 1]}'
          : '$day ${kAzMonthsGenitive[month - 1]}, $semanticSuffix',
      button: notice != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: notice == null
            ? null
            : () {
                AppHaptics.light();
                showIziNotice(context, notice!, success: isActive);
              },
        child: Center(child: badge),
      ),
    );
  }
}

class _WeekBandPainter extends CustomPainter {
  const _WeekBandPainter({
    required this.inChain,
    required this.bandColor,
  });

  final List<bool> inChain;
  final Color bandColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 7;
    final bandHeight = 36.0;
    final top = (size.height - bandHeight) / 2;
    final paint = Paint()..color = bandColor;

    var i = 0;
    while (i < 7) {
      if (!inChain[i]) {
        i++;
        continue;
      }
      var end = i;
      while (end + 1 < 7 && inChain[end + 1]) {
        end++;
      }
      // Only draw connecting strip when at least 2 adjacent days form a run.
      if (end > i) {
        final left = i * cellW + cellW / 2 - bandHeight / 2;
        final right = end * cellW + cellW / 2 + bandHeight / 2;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTRB(left, top, right, top + bandHeight),
          Radius.circular(math.min(bandHeight / 2, 18)),
        );
        canvas.drawRRect(rect, paint);
      }
      i = end + 1;
    }
  }

  @override
  bool shouldRepaint(covariant _WeekBandPainter old) =>
      old.bandColor != bandColor || !_listEquals(old.inChain, inChain);

  static bool _listEquals(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
