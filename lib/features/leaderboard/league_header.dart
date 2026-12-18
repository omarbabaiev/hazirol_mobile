import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_tab_title.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';

enum League {
  bronze('Bürünc', 0, '#BE591B', '#FF8D22', '#FFD18E'),
  silver('Gümüş', 250, '#69849B', '#AAC6DD', '#E6F7FF'),
  gold('Qızıl', 500, '#D39410', '#FFBE32', '#FFE4A0'),
  emerald('Zümrüd', 750, '#096B6B', '#20B6A5', '#94F2D9'),
  diamond('Almaz', 1000, '#2876CA', '#35C3EE', '#9BFAFF'),
  ruby('Yaqut', 1250, '#AD3046', '#FF6170', '#FFBAC2'),
  sapphire('Safir', 1500, '#354CB3', '#668FFF', '#BCCFFF'),
  amethyst('Ametist', 1750, '#8147AE', '#C48AF8', '#F0CFFF'),
  obsidian('Obsidian', 2000, '#323151', '#69688E', '#BFBDDC'),
  izi('İzi', 2500, '#CC5712', '#FF8D22', '#FFDE78');

  const League(this.name, this.xp, this.shadow, this.face, this.light);
  final String name, shadow, face, light;
  final int xp;

  static League forXp(int xp) =>
      values.lastWhere((l) => xp >= l.xp, orElse: () => bronze);
}

class LeagueHeader extends StatefulWidget {
  const LeagueHeader(
      {super.key, required this.xp, required this.onNewWeek, this.onShowCup});
  final int xp;
  final VoidCallback onNewWeek;
  final VoidCallback? onShowCup;

  @override
  State<LeagueHeader> createState() => _LeagueHeaderState();
}

class _LeagueHeaderState extends State<LeagueHeader>
    with WidgetsBindingObserver {
  static DateTime _nextMonday(DateTime now) =>
      DateTime(now.year, now.month, now.day + 8 - now.weekday);
  DateTime _end = _nextMonday(DateTime.now());
  late final Timer _timer;
  final _activeCup = GlobalKey();

  void _revealActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _activeCup.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .5);
    });
  }

  @override
  void didUpdateWidget(LeagueHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (League.forXp(oldWidget.xp) != League.forXp(widget.xp)) {
      _revealActive();
    }
  }

  @override
  void initState() {
    super.initState();
    _revealActive();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  void _tick() {
    final next = _nextMonday(DateTime.now());
    if (next != _end) widget.onNewWeek();
    setState(() => _end = next);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = League.forXp(widget.xp);
    final next =
        active == League.values.last ? null : League.values[active.index + 1];
    final remaining = _end.difference(DateTime.now());
    final time = remaining.inHours >= 24
        ? '${(remaining.inHours / 24).ceil()} GÜN'
        : remaining.inMinutes >= 60
            ? '${(remaining.inMinutes / 60).ceil()} SAAT'
            : '${remaining.inMinutes.clamp(1, 60)} DƏQ';
    final compact = MediaQuery.sizeOf(context).height < 530;
    final accent = context.palette.brightness == Brightness.dark
        ? AppColors.iziOrange
        : const Color(0xFFA44D00);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IziTabTitle('${active.name} liqası'),
        Row(children: [
          const SizedBox(width: 20),
          Icon(Icons.timelapse_rounded, size: 17, color: accent),
          const SizedBox(width: 5),
          Text(time,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: accent, fontSize: 15, fontWeight: FontWeight.w900)),
        ]),
        if (!compact)
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        next == null
                            ? 'Ən yüksək liqadasan!'
                            : '${next.name} liqasına ${next.xp - widget.xp} XP qalıb',
                        style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      key: ValueKey(active),
                      tween: Tween(
                          begin: 0,
                          end: next == null
                              ? 1.0
                              : ((widget.xp - active.xp) /
                                      (next.xp - active.xp))
                                  .clamp(0.0, 1.0)),
                      curve: Curves.easeOutCubic,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 650),
                      builder: (_, value, __) => LinearProgressIndicator(
                          value: value,
                          minHeight: 7,
                          color: accent,
                          backgroundColor: context.palette.border,
                          borderRadius: BorderRadius.circular(6)),
                    ),
                  ])),
        SizedBox(height: compact ? 4 : 14),
        SizedBox(
          height: compact ? 56 : 100,
          child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final league in League.values)
                  SizedBox(
                      key: league == active ? _activeCup : ValueKey(league),
                      width: compact ? 68 : 88,
                      child: Semantics(
                        button: true,
                        selected: league == active,
                        label:
                            '${league.name} liqası, ${league.xp} XP${league.index > active.index ? ", kilidli" : ""}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _preview(context, league, active),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: league == active ? 1 : .78,
                              child: LeagueCup(league,
                                  locked: league.index > active.index),
                            ),
                          ),
                        ),
                      )),
              ])),
        ),
      ]),
    );
  }

  void _preview(BuildContext context, League league, League active) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
        child: Column(children: [
          SizedBox(height: 144, child: LeagueCup(league)),
          const SizedBox(height: 16),
          Text('${league.name} liqası',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
              league.index > active.index
                  ? 'Bu həftə ${league.xp} XP topla. Daha ${league.xp - widget.xp} XP lazımdır.'
                  : '${league == active ? "Hazırkı liqan" : "Açılıb"} • Bu həftə ${widget.xp} XP',
              textAlign: TextAlign.center),
          if (league == active && widget.onShowCup != null)
            TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onShowCup!();
                },
                icon: const Icon(Icons.play_circle_rounded),
                label: const Text('Kuboku göstər')),
        ]),
      )),
    );
  }
}

// A shared pedestal with a different silhouette and metal finish for each cup.
class LeagueCup extends StatelessWidget {
  const LeagueCup(this.league, {super.key, this.locked = false});
  final League league;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final dark = context.palette.brightness == Brightness.dark;
    final (rim, face, light) = locked
        ? dark
            ? ('#244A4E', '#39696B', '#508386')
            : ('#83ACAC', '#BBDAD7', '#D1F2EF')
        : (league.shadow, league.face, league.light);
    final shape = switch (league) {
      League.bronze =>
        'M14 19 Q14 2 29 8 Q40 14 51 8 Q66 2 66 19 V40 Q66 61 40 70 Q14 61 14 40Z',
      League.silver =>
        'M17 18 Q17 4 30 9 Q40 14 50 9 Q63 4 63 18 V26 Q77 24 73 38 Q68 58 40 70 Q12 58 7 38 Q3 24 17 26Z',
      League.gold =>
        'M8 16 Q7 8 15 11 L29 18 L36 7 Q40 1 44 7 L51 18 L65 11 Q73 8 72 16 L67 42 Q64 60 40 70 Q16 60 13 42Z',
      League.emerald => 'M25 5 H55 L70 21 V50 L51 68 H29 L10 50 V21Z',
      League.ruby =>
        'M40 15 C18 -9 -5 18 13 42 L36 68 Q40 73 44 68 L67 42 C85 18 62 -9 40 15Z',
      League.sapphire => 'M40 2 L69 21 L65 52 L40 71 L15 52 L11 21Z',
      League.amethyst =>
        'M40 2 L54 18 L70 10 L64 52 L40 71 L16 52 L10 10 L26 18Z',
      League.obsidian =>
        'M40 3 L68 13 L75 34 L57 60 L40 72 L23 60 L5 34 L12 13Z',
      League.izi =>
        'M40 1 L52 21 L76 25 L59 43 L63 69 L40 58 L17 69 L21 43 L4 25 L28 21Z',
      League.diamond =>
        'M6 26 L21 9 Q23 6 28 6 H52 Q57 6 59 9 L74 26 Q78 30 74 35 L45 68 Q40 73 35 68 L6 35 Q2 30 6 26Z',
    };
    return SvgPicture.string('''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 104">
  <rect x="16" y="84" width="48" height="18" rx="12" fill="${locked ? rim : '#096B6B'}"/>
  <ellipse cx="40" cy="89" rx="24" ry="11" fill="${locked ? face : '#138C8C'}"/>
  <ellipse cx="40" cy="86" rx="23" ry="10" fill="${locked ? light : '#76DAD0'}"/>
  <ellipse cx="40" cy="84" rx="16" ry="7" fill="$rim"/>
  <path fill="$rim" d="M26 62 H54 Q36 76 52 83 Q40 91 28 83 Q44 76 26 62Z"/>
  <path fill="$light" d="$shape"/>
  <path fill="$rim" transform="translate(0 4)" d="$shape"/>
  <path fill="$face" transform="translate(6 8) scale(.85)" d="$shape"/>
  ${locked ? '''
  <path fill="$rim" d="M36 43 A7 7 0 1 1 44 43 L46 49 Q47 52 44 52 H36 Q33 52 34 49Z"/>
  ''' : '''
  <path fill="$light" d="M40 18 L55 30 L40 62 L25 30Z"/>
  <path fill="#FFFFFF" opacity=".85" d="M40 18 L40 32 L25 30Z"/>
  <path fill="$rim" opacity=".45" d="M40 32 L55 30 L40 62Z"/>
  <path fill="#FFFFFF" d="M22 16 Q23 24 29 25 Q23 26 22 34 Q21 26 15 25 Q21 24 22 16Z"/>
  <path fill="$light" d="M32 81 Q40 85 48 81 Q40 90 32 81"/>
  '''}
</svg>''', excludeFromSemantics: true);
  }
}
