import 'package:hazirol_mobile/core/design_system/widgets/reward_reveal.dart';
import 'package:hazirol_mobile/features/achievements/achievement_store.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reveal_action.dart';
import 'package:hazirol_mobile/data/repositories/leaderboard_repository.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'dart:async';
import 'package:flutter/scheduler.dart';
import 'package:lottie/lottie.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_icons.dart';
import 'package:hazirol_mobile/core/app_haptics.dart';
import 'package:hazirol_mobile/core/design_system/widgets/hazirol_mascot.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_motion.dart';
import 'package:hazirol_mobile/data/repositories/key_value_store.dart';
import 'package:hazirol_mobile/features/achievements/widgets/achievement_badge_art.dart';
import 'package:hazirol_mobile/features/leaderboard/league_header.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'highlights.dart';
import 'package:hazirol_mobile/core/design_system/widgets/reward_art.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

part 'highlight_art.dart';
part 'animation_lab.dart';

class HighlightGallery extends StatelessWidget {
  const HighlightGallery(this.group, {super.key});
  final Collection group;
  @override
  Widget build(BuildContext context) {
    final items = HighlightItem.samples(group);
    void show(List<HighlightItem> queue) =>
        Navigator.push(context, HighlightPlayer.route(context, queue));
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
                                : group.icon()),
                    title: Text(item.title,
                        style: const TextStyle(fontWeight: FontWeight.w500)),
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
  static PageRoute<void> route(
      BuildContext context, List<HighlightItem> items) {
    if (!items.any((entry) => entry.effect == Highlight.promotion)) {
      return MaterialPageRoute<void>(builder: (_) => HighlightPlayer(items));
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    return PageRouteBuilder<void>(
      transitionDuration:
          reduced ? Duration.zero : const Duration(milliseconds: 320),
      reverseTransitionDuration:
          reduced ? Duration.zero : const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => HighlightPlayer(items),
      transitionsBuilder: (_, progress, __, child) => SlideTransition(
        position: progress
            .drive(CurveTween(curve: Curves.easeInOut))
            .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
        child: child,
      ),
    );
  }

  @override
  State<HighlightPlayer> createState() => _HighlightPlayerState();
}

class _HighlightPlayerState extends State<HighlightPlayer>
    with SingleTickerProviderStateMixin {
  int index = 0;
  late final animation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3000));
  HighlightItem get item => widget.items[index];
  int get _groupEnd {
    if (item.effect != Highlight.badge || item.sample) return index + 1;
    var end = index + 1;
    while (end < widget.items.length &&
        widget.items[end].effect == Highlight.badge &&
        !widget.items[end].sample) {
      end++;
    }
    return end;
  }

  bool? reduced;
  bool _impactPlayed = false;

  void _impact() {
    if (_impactPlayed) return;
    final cue = switch (item.effect) {
      Highlight.promotion => item.unlockAt,
      Highlight.badge => .29,
      Highlight.climb => .68,
      _ => 0.0,
    };
    if (animation.value < cue || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    _impactPlayed = true;
    item.effect.sound.play();
    if (item.effect == Highlight.wrong) {
      AppHaptics.error();
    } else {
      AppHaptics.reward();
    }
  }

  @override
  void initState() {
    super.initState();
    animation.addListener(_impact);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = MediaQuery.disableAnimationsOf(context);
    if (reduced == next) return;
    reduced = next;
    _play();
  }

  void _play() {
    if (reduced!) {
      animation.value = 1;
    } else {
      animation.forward(from: 0);
    }
  }

  void _next() {
    if (_groupEnd == widget.items.length) {
      Navigator.pop(context);
      return;
    }
    _impactPlayed = false;
    final nextIndex = _groupEnd;
    setState(() => index = nextIndex);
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
    final groupedBadges = widget.items.sublist(index, _groupEnd);
    final titleStart = e == Highlight.promotion ? item.unlockAt : .29;
    final color = switch (e) {
      Highlight.badge when item.badgeProgress != null =>
        item.badgeProgress!.spec.shadowColor,
      Highlight.promotion =>
        Color(int.parse('ff${item.league.shadow.substring(1)}', radix: 16)),
      Highlight.wrong || Highlight.sad => const Color(0xff9c384c),
      Highlight.freeze => const Color(0xff1467ab),
      Highlight.warning || Highlight.expired => const Color(0xff6735ae),
      _ => e.group.color,
    };
    final accent = switch (e) {
      Highlight.jump || Highlight.answers => const Color(0xffd49aff),
      Highlight.corrected || Highlight.tasks => const Color(0xff61efbc),
      Highlight.wrong || Highlight.sad => const Color(0xffff9aaa),
      _ => switch (e.group) {
          Collection.leagues || Collection.streaks => const Color(0xffffc969),
          Collection.standings => const Color(0xff62ccff),
          Collection.learning => const Color(0xff65e4ce),
          Collection.izi => const Color(0xffffa9df),
        }
    };
    const base = Color(0xff111925);
    return Scaffold(
        body: DecoratedBox(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [
            0,
            .62,
            1
          ],
              colors: [
            Color.lerp(base, Color.lerp(color, accent, .55), .36)!,
            base,
            base
          ])),
      child: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(children: [
                    Expanded(child: LayoutBuilder(builder: (_, box) {
                      final size = math.min(box.maxWidth, box.maxHeight * .66);
                      return SingleChildScrollView(
                          key: ValueKey(index),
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
                                                key: ValueKey(index)))),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18),
                                      child: AnimatedBuilder(
                                        animation: animation,
                                        builder: (_, child) => RewardSlide(
                                            progress: Interval(titleStart,
                                                    titleStart + .19)
                                                .transform(animation.value),
                                            child: child!),
                                        child: Column(children: [
                                          Text(
                                              groupedBadges.length > 1
                                                  ? '${groupedBadges.length} yeni nişan!'
                                                  : item.title,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: AppFontSize.xxl,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w700)),
                                          if (groupedBadges.length > 1) ...[
                                            const SizedBox(height: 10),
                                            for (final badge in groupedBadges)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 6),
                                                child: Text(
                                                  '${badge.title} · ${badge.detail}',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: AppFontSize.md),
                                                ),
                                              ),
                                          ],
                                          if (groupedBadges.length == 1 &&
                                              item.detail.isNotEmpty &&
                                              (item.badgeProgress != null ||
                                                  e == Highlight.promotion ||
                                                  e == Highlight.climb ||
                                                  e.group ==
                                                      Collection.streaks)) ...[
                                            const SizedBox(height: 10),
                                            Text(item.detail,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: AppFontSize.md)),
                                          ]
                                        ]),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                  ])));
                    })),
                    Padding(
                        padding: const EdgeInsets.all(20),
                        child: AnimatedBuilder(
                            animation: animation,
                            builder: (_, __) => RevealAction(
                                progress: e == Highlight.promotion
                                    ? Interval(
                                            titleStart + .15, titleStart + .43)
                                        .transform(animation.value)
                                    : animation.value,
                                child: TactileButton(
                                    backgroundColor: accent,
                                    foregroundColor: base,
                                    shadowColor: Color.lerp(accent, base, .4),
                                    onPressed: _next,
                                    label: _groupEnd == widget.items.length
                                        ? 'Keç'
                                        : 'Növbəti')))),
                  ])))),
    ));
  }
}

/// Automatically opens [HighlightPlayer] once for each unseen item when the
/// enclosing route is visible, instead of rendering a manual "Watch" button.
class AutoHighlight extends StatefulWidget {
  const AutoHighlight(
    this.items, {
    super.key,
    this.enabled = true,
    this.store,
    this.scopeKey,
  });

  final List<HighlightItem> items;
  final bool enabled;
  final KeyValueStore? store;
  final String? scopeKey;

  @override
  State<AutoHighlight> createState() => _AutoHighlightState();
}

class _AutoHighlightState extends State<AutoHighlight> {
  final Set<String> _shown = {};
  bool _opening = false;
  bool _scheduled = false;

  String _keyFor(HighlightItem item) {
    final badge = item.badgeProgress;
    final base = badge != null
        ? '${item.effect.name}:${badge.spec.id}:${badge.tier}'
        : '${item.effect.name}:${item.from}:${item.to}:${item.customTitle ?? ''}';
    return widget.scopeKey == null
        ? 'auto_highlight:$base'
        : 'auto_highlight:${widget.scopeKey}:$base';
  }

  bool _alreadyShown(String key) =>
      _shown.contains(key) || (widget.store?.read<bool>(key) == true);

  List<HighlightItem> _pendingItems() => [
        for (final item in widget.items)
          if (!_alreadyShown(_keyFor(item))) item,
      ];

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(AutoHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.isCurrentOf(context);
    _schedule();
  }

  void _schedule() {
    if (!widget.enabled || _opening || _scheduled || widget.items.isEmpty) {
      return;
    }
    if (_pendingItems().isEmpty) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scheduled = false;
      if (!mounted ||
          !widget.enabled ||
          _opening ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final pending = _pendingItems();
      if (pending.isEmpty) return;
      _opening = true;
      for (final item in pending) {
        final key = _keyFor(item);
        _shown.add(key);
        if (widget.store != null && widget.scopeKey != null) {
          unawaited(widget.store!.write(key, true));
        }
      }
      try {
        await Navigator.of(context).push(
          HighlightPlayer.route(context, pending),
        );
      } finally {
        _opening = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
