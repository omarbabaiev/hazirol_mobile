import 'package:flutter/material.dart';
import '../../core/baku_clock.dart';
import '../../core/design_system/widgets/hazirol_mascot.dart';
import '../../core/design_system/widgets/reward_reveal.dart';
import '../../data/models/daily_records.dart';
import '../../data/repositories/key_value_store.dart';
import '../../data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class WeeklyStory extends StatefulWidget {
  const WeeklyStory(this.week, this.day, {super.key});
  final WeeklyRecords week;
  final int day;
  @override
  State<WeeklyStory> createState() => _StoryState();
}

class _StoryState extends State<WeeklyStory>
    with SingleTickerProviderStateMixin {
  late final clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 5))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && !reduced && page < 5) {
            go(page + 1);
          }
        });
  int page = 0;
  bool reduced = false, paused = false;
  void go(int n) {
    if (n > 5) {
      Navigator.pop(context);
      return;
    }
    setState(() => page = n);
    clock.reset();
    if (!reduced && !paused) clock.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      clock.stop();
    } else if (!paused && !clock.isAnimating && !clock.isCompleted) {
      clock.forward();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = [
      'düzgün cavab',
      'ulduz',
      'qüsursuz test',
      'məşq günü',
      'mövzu',
      'nəticəsi yaxşılaşan test'
    ];
    const moods = [
      MascotMood.clapping,
      MascotMood.proud,
      MascotMood.perfectQuiz,
      MascotMood.highFive,
      MascotMood.reading,
      MascotMood.graduation
    ];
    const colors = [
      0xff2340ac,
      0xff944022,
      0xff6435b4,
      0xffb12758,
      0xff006968,
      0xff364a9d
    ];
    final value = widget.week.current(WeeklyMetric.values[page], widget.day);
    return Scaffold(
        backgroundColor: Color(colors[page]),
        body: SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(children: [
                  AnimatedBuilder(
                      animation: clock,
                      builder: (_, __) => Row(children: [
                            for (int i = 0; i < labels.length; i++)
                              Expanded(
                                  child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: LinearProgressIndicator(
                                          value:
                                              i < page || i == page && reduced
                                                  ? 1
                                                  : i == page
                                                      ? clock.value
                                                      : 0,
                                          color: Colors.white,
                                          backgroundColor: Colors.white24)))
                          ])),
                  Row(children: [
                    const CloseButton(color: Colors.white),
                    const Expanded(
                        child: Text('Mənim həftəm',
                            style:
                                TextStyle(color: Colors.white, fontSize: AppFontSize.lg))),
                    if (!reduced)
                      IconButton(
                          color: Colors.white,
                          tooltip: paused ? 'Oynat' : 'Dayandır',
                          icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                          onPressed: () => setState(() {
                                paused = !paused;
                                if (paused) {
                                  clock.stop();
                                } else {
                                  clock.forward();
                                }
                              })),
                  ]),
                  Expanded(
                      child: Center(
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RewardEntrance(
                                  key: ValueKey(page),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        HazirolMascot(
                                            size: 184,
                                            mood: value == 0
                                                ? MascotMood.encouraging
                                                : moods[page]),
                                        TweenAnimationBuilder<double>(
                                            duration: reduced
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 800),
                                            tween: Tween(
                                                begin: 0,
                                                end: value.toDouble()),
                                            builder: (_, v, __) => Text(
                                                '${v.round()}',
                                                style: const TextStyle(
                                                    fontSize: AppFontSize.display,
                                                    color: Colors.white,
                                                    fontWeight:
                                                        FontWeight.w900))),
                                        Text(labels[page],
                                            style: const TextStyle(
                                                fontSize: AppFontSize.xl,
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold)),
                                      ]))))),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                            tooltip: 'Əvvəlki',
                            color: Colors.white,
                            onPressed: page == 0 ? null : () => go(page - 1),
                            icon: const Icon(Icons.arrow_back)),
                        FilledButton.tonal(
                            onPressed: () => go(page + 1),
                            child: Text(page == 5 ? 'Bitir' : 'Növbəti'))
                      ])
                ]))));
  }
}

String podiumKey(String scope, DateTime now) =>
    'podium:$scope:${BakuClock.monday(now).millisecondsSinceEpoch}';

Map<String, dynamic>? podiumSnapshot(LeaderboardBoardData board, DateTime now) {
  final since = board.since;
  if (since != null && !board.isMock &&
      BakuClock.monday(BakuClock.calendar(since)) != BakuClock.monday(now)) {
    // A delayed previous-week response cannot seed this week's archive.
    return null;
  }
  if (board.entries.isEmpty ||
      !board.eligible ||
      board.period != LeaderboardPeriod.weekly) {
    return null;
  }
  final top = [
    for (final (i, e) in board.entries.indexed)
      if ((e.position > 0 ? e.position : i + 1) <= 3)
        {
          'name': e.name,
          'id': e.id,
          'initials': e.initials,
          'avatar': e.avatar?.toJson(),
          'photo': e.photoFileId,
          'self': e.isCurrentUser,
          'xp': e.xp,
          'rank': e.position > 0 ? e.position : i + 1
        }
  ];
  if (top.isEmpty) return null;
  final self = board.entries.indexWhere((e) => e.isCurrentUser);
  return {
    'time': now.toIso8601String(),
    'mock': board.isMock,
    'top': top,
    'me': board.myPosition ??
        (self < 0
            ? null
            : board.entries[self].position > 0
                ? board.entries[self].position
                : self + 1),
    'xp': self < 0 ? board.myXp : board.entries[self].xp,
  };
}

Future<void> rememberBoard(KeyValueStore store, String scope,
    Map<String, dynamic> snapshot, DateTime now) async {
  await store.write(podiumKey(scope, now), snapshot);
  await store.remove(podiumKey(scope, now.subtract(const Duration(days: 14))));
}
