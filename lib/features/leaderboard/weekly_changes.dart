import 'package:hazirol_mobile/data/models/study_preferences.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/features/rewards/highlights.dart';
import 'package:hazirol_mobile/features/rewards/highlight_player.dart';

/// Never infer a weekly win from a mid-week ranking. Only celebrate a
/// confirmed improvement relative to another observation of the same week.
class WeeklyChanges extends ChangeNotifier {
  WeeklyChanges(this.store);
  final KeyValueStore store;
  final _pending = <HighlightItem>[];
  String? _scope;
  String? _period;
  final _seen = <String>{};
  bool get hasPending => _pending.isNotEmpty;

  void resetWeek() {
    _period = null;
    _seen.clear();
    _pending.clear();
  }

  void select(String scope) {
    if (_scope == scope) return;
    _scope = scope;
    _period = null;
    _seen.clear();
    _pending.clear();
  }

  void observe(String scope, LeaderboardBoardData board, DateTime now,
      {int? leagueXp}) {
    if (_scope != scope ||
        board.period != LeaderboardPeriod.weekly ||
        board.status != LeagueBoardStatus.active ||
        !board.eligible) {
      return;
    }
    // These values are supplied by the server. Do not persist inferred ranks
    // or infer promotions from XP thresholds on the device.
    final period = board.since?.toUtc().toIso8601String();
    if (period == null || board.isMock) return;
    if (_period != period) {
      _period = period;
      _pending.clear();
      _seen.clear();
    }
    final current = board.myPosition;
    final previous = board.previousPosition;
    if (current != null &&
        current > 0 &&
        previous != null &&
        previous > current) {
      final event = '$period:$previous:$current';
      if (_seen.add(event)) {
        _pending.add(HighlightItem(Highlight.climb,
            from: previous, to: current, board: board, leagueXp: leagueXp));
        if (previous > 3 && current <= 3) {
          _pending.add(
              HighlightItem(Highlight.podium, from: previous, to: current));
        }
      }
    }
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
