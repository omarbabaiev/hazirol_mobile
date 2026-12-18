import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'demo_session.dart';
import 'highlights.dart';
import 'reward_art.dart';

part 'highlight_art.dart';

class HighlightGallery extends StatelessWidget {
  const HighlightGallery(this.group, {super.key});
  final Collection group;
  @override
  Widget build(BuildContext context) {
    final items = HighlightItem.samples(group);
    void show(List<HighlightItem> queue) => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => HighlightPlayer(queue)));
    return Scaffold(
        appBar: AppBar(title: Text(group.label)),
        body: SafeArea(
            child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: group.color,
                    minimumSize: const Size.fromHeight(54)),
                onPressed: () => show(items),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text('Hamısını izlə (${items.length})')),
            const SizedBox(height: 12),
            for (final item in items)
              Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    minVerticalPadding: 12,
                    leading: SizedBox.square(
                        dimension: 48,
                        child: group == Collection.leagues
                            ? LeagueCup(item.league)
                            : item.effect.motion != null
                                ? RewardAnimation(item.effect.motion!,
                                    controller: const AlwaysStoppedAnimation(1))
                                : Icon(group.icon, color: group.color)),
                    title: Text(item.title,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(group == Collection.leagues
                        ? '${item.league.xp} XP'
                        : item.detail),
                    trailing: const Icon(Icons.play_circle_outline_rounded),
                    onTap: () => show([item]),
                  )),
          ],
        )));
  }
}

class HighlightPlayer extends StatefulWidget {
  const HighlightPlayer(this.items, {super.key}) : assert(items.length > 0);
  final List<HighlightItem> items;
  @override
  State<HighlightPlayer> createState() => _HighlightPlayerState();
}

class _HighlightPlayerState extends State<HighlightPlayer>
    with SingleTickerProviderStateMixin {
  int index = 0;
  int replay = 0;
  late final animation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000));
  HighlightItem get item => widget.items[index];
  bool? reduced;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = MediaQuery.disableAnimationsOf(context);
    if (reduced == next) return;
    reduced = next;
    _play();
  }

  void _play() {
    item.effect.sound.play();
    if (item.effect == Highlight.wrong) {
      AppHaptics.error();
    } else {
      AppHaptics.reward();
    }
    if (reduced!) {
      animation.value = 1;
    } else {
      animation.forward(from: 0);
    }
  }

  void _next() {
    if (index + 1 == widget.items.length) {
      Navigator.pop(context);
      return;
    }
    setState(() => index++);
    _play();
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = item.effect;
    final color = switch (e) {
      Highlight.promotion =>
        Color(int.parse('ff${item.league.shadow.substring(1)}', radix: 16)),
      Highlight.wrong || Highlight.sad => const Color(0xff9c384c),
      Highlight.freeze => const Color(0xff1467ab),
      Highlight.warning || Highlight.expired => const Color(0xff6735ae),
      _ => e.group.color,
    };
    return Scaffold(
        body: DecoratedBox(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, Color.lerp(color, Colors.black, .45)!])),
      child: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(children: [
                    Row(children: [
                      IconButton(
                          tooltip: 'Bağla',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white)),
                      Expanded(
                          child: Text(
                              '${item.sample ? "Nümunə · " : ""}${e.group.label}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700))),
                      IconButton(
                          tooltip: 'Yenidən izlə',
                          onPressed: () {
                            setState(() => replay++);
                            _play();
                          },
                          icon: const Icon(Icons.replay_rounded,
                              color: Colors.white)),
                    ]),
                    if (widget.items.length > 1)
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: LinearProgressIndicator(
                              value: (index + 1) / widget.items.length,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                              borderRadius: BorderRadius.circular(6))),
                    Expanded(child: LayoutBuilder(builder: (_, box) {
                      final size = math.min(box.maxWidth, box.maxHeight * .66);
                      return SingleChildScrollView(
                          child: ConstrainedBox(
                              constraints:
                                  BoxConstraints(minHeight: box.maxHeight),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox.square(
                                        dimension: size,
                                        child: AnimatedBuilder(
                                            animation: animation,
                                            builder: (_, __) => _HighlightArt(
                                                item, animation.value,
                                                key: ValueKey(
                                                    (index, replay))))),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 18),
                                        child: Text(item.title,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 28,
                                                height: 1.15,
                                                fontWeight: FontWeight.w900))),
                                    const SizedBox(height: 12),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 24),
                                        child: Text(item.detail,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w600))),
                                    const SizedBox(height: 18),
                                  ])));
                    })),
                    Padding(
                        padding: const EdgeInsets.all(20),
                        child: FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: color,
                                minimumSize: const Size.fromHeight(54)),
                            onPressed: _next,
                            child: Text(
                                index + 1 == widget.items.length
                                    ? 'Bitir'
                                    : 'Davam et',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17)))),
                  ])))),
    ));
  }
}

class AchievementButton extends StatelessWidget {
  const AchievementButton(this.items, {super.key});
  final List<HighlightItem> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.play_circle_fill_rounded),
      label: Text(items.length == 1
          ? items.first.title
          : 'Nailiyyətlərim (${items.length})'),
      onPressed: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => HighlightPlayer(items))),
    );
  }
}
