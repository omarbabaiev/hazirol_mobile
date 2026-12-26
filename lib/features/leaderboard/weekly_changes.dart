import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/core/baku_clock.dart';
import 'dart:async';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';
import 'league_header.dart';

/// Never infer a weekly win from a mid-week ranking. Only celebrate a
/// confirmed improvement relative to another observation of the same week.
class WeeklyChanges extends ChangeNotifier {
  WeeklyChanges(this.store);
  final KeyValueStore store;
  final _pending = <HighlightItem>[];
  String? _scope;
  String? _period;
  bool get hasPending => _pending.isNotEmpty;

  void resetWeek() {
    _period = null;
    _pending.clear();
  }

  void select(String scope) {
    if (_scope == scope) return;
    _scope = scope;
    _period = null;
    _pending.clear();
  }

  void observe(String scope, LeaderboardBoardData board, DateTime now,
      {int? leagueXp}) {
    if (_scope != scope ||
        board.period != LeaderboardPeriod.weekly ||
        !board.eligible) {
      return;
    }
    final monday = BakuClock.monday(now);
    final week = board.isMock ? monday : board.since;
    if (week == null) return;
    final period = '${board.isMock}:${week.millisecondsSinceEpoch}';
    if (_period != period) _pending.clear();
    _period = period;
    final key =
        leagueXp == null ? 'weekly_changes:$scope' : 'league_changes:$scope';
    final previous = store.read<Map>(key);
    final same = previous?['period'] == period;
    final self = board.entries.where((e) => e.isCurrentUser).firstOrNull;
    final xp = leagueXp ?? self?.xp ?? board.myXp;
    final position = board.myPosition ?? self?.position;
    final validPosition = position != null && position > 0 ? position : null;
    final lastXp =
        (leagueXp != null || same) ? (previous?['xp'] as int?) : null;
    final best = same ? (previous?['best'] as int?) : null;
    final improved =
        best != null && validPosition != null && validPosition < best;
    if (lastXp != null && League.forXp(xp).index > League.forXp(lastXp).index) {
      _pending.add(HighlightItem(Highlight.promotion,
          from: lastXp, to: xp, sample: board.isMock));
    }
    if (improved) {
      _pending.add(HighlightItem(Highlight.climb,
          from: best,
          to: validPosition,
          board: board,
          leagueXp: xp,
          sample: board.isMock));
      if (best > 3 && validPosition <= 3) {
        _pending.add(HighlightItem(Highlight.podium,
            from: best, to: validPosition, sample: board.isMock));
      }
    }
    unawaited(store.write(key, {
      'period': period,
      'xp': lastXp != null && lastXp > xp ? lastXp : xp,
      'best': improved || best == null ? validPosition : best,
    }));
    if (hasPending) notifyListeners();
  }

  List<HighlightItem> take() {
    final copy = List.of(_pending);
    _pending.clear();
    return copy;
  }
}

/// Only the visible result or leaderboard may open a celebration, never
/// an offstage tab underneath a question, review, or dismissal dialog.
class WeeklyCelebration extends StatefulWidget {
  const WeeklyCelebration(
      {super.key,
      required this.changes,
      required this.child,
      this.enabled = true});
  final WeeklyChanges changes;
  final Widget child;
  final bool enabled;
  @override
  State<WeeklyCelebration> createState() => _WeeklyCelebrationState();
}

class _WeeklyCelebrationState extends State<WeeklyCelebration> {
  @override
  void initState() {
    super.initState();
    widget.changes.addListener(_schedule);
  }

  @override
  void didUpdateWidget(WeeklyCelebration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changes != widget.changes) {
      oldWidget.changes.removeListener(_schedule);
      widget.changes.addListener(_schedule);
    }
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    _schedule();
  }

  void _schedule() {
    if (!widget.changes.hasPending) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !widget.enabled ||
          !widget.changes.hasPending ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final items = widget.changes.take();
      if (AppScope.maybeOf(context)
              ?.studyPreferences
              .enabled(StudyOption.rankings) ==
          false) {
        return;
      }
      Navigator.of(context).push(HighlightPlayer.route(context, items));
    });
  }

  @override
  void dispose() {
    widget.changes.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
